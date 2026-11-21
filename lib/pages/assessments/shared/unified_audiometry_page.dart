import 'dart:async';
import 'dart:math';

import 'package:mobile_hearing_app/services/audio/device_audio.dart';
import 'package:mobile_hearing_app/services/assessment_session.dart';

import 'package:flutter/material.dart';
import 'package:mobile_hearing_app/widgets/assessments/standard_practice.dart';
import 'package:mobile_hearing_app/app/theme/app_theme.dart';
import 'package:mobile_hearing_app/services/audio/assessment/assessment_audio.dart';
import 'package:mobile_hearing_app/services/audio/assessment/assessment_assets.dart';
import 'package:mobile_hearing_app/services/utils/app_translations.dart';
import 'package:mobile_hearing_app/services/storage/storage_manager.dart';

import 'package:mobile_hearing_app/logic/assessment_shared/test_mode.dart';
import 'package:mobile_hearing_app/logic/assessment_shared/gaussian_process.dart';
import 'package:mobile_hearing_app/pages/results/assessment_score_page.dart';
import 'package:mobile_hearing_app/logic/participants/participant_profile.dart';
import 'package:mobile_hearing_app/widgets/shared/clinical_ui_components.dart';

class UnifiedAudiometryScreen extends StatefulWidget {
  final TestMode mode;
  final bool simulation;
  final bool enablePracticeTour;
  final ParticipantProfile? participant;
  final AssessmentAudio? audio;
  final Future<List<String>> Function(TestMode)? checkAssets;
  const UnifiedAudiometryScreen({
    super.key,
    required this.mode,
    this.participant,
    this.audio,
    this.checkAssets,
    this.simulation = false,
    this.enablePracticeTour = true,
  });
  @override
  State<UnifiedAudiometryScreen> createState() =>
      _UnifiedAudiometryScreenState();
}

class _UnifiedAudiometryScreenState extends State<UnifiedAudiometryScreen>
    with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  bool isPracticeMode = true;
  bool _practiceCanAnswer = false;
  String? _practiceFeedback;
  bool isPlayingSample = false;
  bool isPlayingSampleNoise = false;
  bool isNotchPhase = false;
  Map<String, dynamic> baselineNbL = {};
  Map<String, dynamic> baselineNbR = {};
  bool isPlaying = false;
  bool _awaitingResponse = false;
  StreamSubscription<void>? _toneCompletion;
  double vol = 0.4;
  int freq = 1000;
  bool left = true;
  double confidence = 0.0;
  bool isMasking = false;
  late final AssessmentAudioSession _audioSession;
  Timer? _playbackTimer;
  Timer? _connectionTimer;
  bool _headphonesConnected = true, _checkingConnection = false;
  DateTime? _startedAt;
  bool _busy = false,
      _assetsReady = false,
      _checkingAssets = true,
      _suspended = false;
  int _audioRequest = 0;
  String? _audioError;
  bool hasReversed = false;
  int thresholdConfirmations = 0;
  GaussianProcess gp = GaussianProcess();
  late List<double> pool;
  List<double> testedL = [];
  List<double> testedR = [];
  Map<String, dynamic> resL = {};
  Map<String, dynamic> resR = {};
  double savedLeftEarThreshold = 0.0;
  late AnimationController _pulseController;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _audioSession = AssessmentAudioSession(
      widget.audio ?? AudioPlayersAssessmentAudio(),
    );
    _toneCompletion = _audioSession.audio.toneCompleted.listen((_) {
      if (!mounted) return;
      final awaitingResponse = _awaitingResponse;
      final practiceCanAnswer = _practiceCanAnswer;
      _stop();
      setState(() {
        _awaitingResponse = awaitingResponse;
        _practiceCanAnswer = practiceCanAnswer;
      });
    });
    _checkAssets();
    if (AssessmentSession.ready && !widget.simulation) {
      _headphonesConnected = false;
      _checkConnection();
      _connectionTimer = Timer.periodic(
        const Duration(milliseconds: 250),
        (_) => _checkConnection(),
      );
    }
    // Dynamic Frequency Pool: Bypasses 250Hz in FS Mode
    pool = widget.mode == TestMode.standard
        ? [250, 500, 1000, 1500, 2000, 3000, 4000, 6000, 8000]
        : [500, 1000, 1500, 2000, 3000, 4000, 6000, 8000];
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 1),
    )..repeat(reverse: true);
  }

  Future<void> _checkAssets() async {
    if (mounted) setState(() => _checkingAssets = true);
    try {
      final missing = await (widget.checkAssets ?? AssessmentAssets.missingFor)(
        widget.mode,
      );
      if (!mounted) return;
      setState(() {
        _assetsReady = missing.isEmpty;
        _audioError = missing.isEmpty ? null : 'Assessment audio files are unavailable. Contact the project maintainer.';
      });
    } catch (_) {
      if (mounted) {
        setState(
          () => _audioError =
              'Unable to check assessment audio files. Please retry.',
        );
      }
    } finally {
      if (mounted) setState(() => _checkingAssets = false);
    }
  }

  Future<void> _checkConnection() async {
    if (_checkingConnection) return;
    _checkingConnection = true;
    bool connected;
    try {
      connected = await DeviceAudio.connected();
    } catch (_) {
      connected = false;
    }
    _checkingConnection = false;
    if (!mounted || connected == _headphonesConnected) {
      return;
    }
    if (!connected) _stop();
    setState(() {
      _headphonesConnected = connected;
      _audioError = connected
          ? 'Headphones connected. Play the sample or tap Resume tone to continue.'
          : 'Assessment paused. Reconnect your headphones to continue.';
    });
  }

  void _schedulePlay(Duration delay) {
    _playbackTimer?.cancel();
    _playbackTimer = Timer(delay, () {
      if (mounted && !_suspended && _assetsReady) _play();
    });
  }

  Future<void> _runAudio(
    Future<void> Function(bool Function() isCurrent) action,
    VoidCallback onPlayed,
  ) async {
    if (!mounted ||
        _busy ||
        !_assetsReady ||
        _suspended ||
        !_headphonesConnected) {
      return;
    }
    if (AssessmentSession.ready && !widget.simulation) {
      await _checkConnection();
      if (!mounted || !_headphonesConnected || _suspended || _busy) return;
    }
    final request = ++_audioRequest;
    setState(() {
      _busy = true;
      _audioError = null;
      _awaitingResponse = false;
      isPlaying = false;
      isPlayingSample = false;
      isPlayingSampleNoise = false;
    });
    try {
      final completed = await _audioSession.run(action);
      if (completed && mounted && !_suspended && request == _audioRequest) {
        setState(onPlayed);
      }
    } catch (_) {
      if (mounted && request == _audioRequest) {
        setState(() {
          isPlaying = false;
          _audioError = 'Audio playback failed. Check the assessment audio and try again.';
        });
      }
    } finally {
      if (mounted && request == _audioRequest) setState(() => _busy = false);
    }
  }

  void _playSample() {
    setState(() {
      _practiceCanAnswer = false;
      _practiceFeedback = null;
    });
    final file = widget.mode == TestMode.fsTest
        ? 'pulsed_tone_1000.wav'
        : 'tone_1000.wav';
    _runAudio(
      (isCurrent) async {
        await _audioSession.audio.stop();
        if (!isCurrent()) return;
        await _audioSession.audio.playTone(
          file,
          0.5,
          0.0,
          isCurrent: isCurrent,
        );
      },
      () {
        isPlayingSample = true;
        isPlayingSampleNoise = false;
        _practiceCanAnswer = true;
      },
    );
  }

  void _stopSample() => _stop();

  void _playSampleNoise() {
    final file = widget.mode == TestMode.standard
        ? 'noise_1000_nb.wav'
        : 'noise_1000_p70.wav';
    _runAudio(
      (isCurrent) async {
        await _audioSession.audio.stop();
        if (!isCurrent()) return;
        await _audioSession.audio.playMask(
          file,
          0.8,
          0.0,
          isCurrent: isCurrent,
        );
      },
      () {
        isPlayingSample = false;
        isPlayingSampleNoise = true;
      },
    );
  }

  void _stopSampleNoise() => _stop();

  void _startRealTest() {
    if (!_assetsReady || _busy || _suspended || !_headphonesConnected) return;
    _startedAt ??= DateTime.now().toUtc();
    _stop();
    setState(() => isPracticeMode = false);
    _startNewFreq(1000);
  }

  void _startNewFreq(int newFreq) {
    double predictedVol = 0.4;
    if (widget.mode == TestMode.fsTest) {
      if (!isNotchPhase) {
        predictedVol = 0.8;
      } else {
        predictedVol = 0.65;
      }
    }

    // --- SMART DB TRACKING ---
    Map<String, dynamic> currentResults = left ? resL : resR;
    List<double> curTested = left ? testedL : testedR;

    // Check if we have tested a frequency already
    if (currentResults.isNotEmpty && curTested.isNotEmpty) {
      // Grab the threshold of the most recently tested frequency
      String lastFreqKey = curTested.last.toInt().toString();
      if (currentResults.containsKey(lastFreqKey)) {
        double lastThreshold = currentResults[lastFreqKey];
        // Start the new frequency test EXACTLY at the previous threshold
        predictedVol = lastThreshold;
      }
    }
    // --------------------------------------

    setState(() {
      freq = newFreq;
      vol = predictedVol.clamp(0.0, 1.0);
      hasReversed = false;
      thresholdConfirmations = 0;
      isPlaying = false;
    });
    _stop();
    _schedulePlay(const Duration(milliseconds: 500));
  }

  void _play() {
    if (_busy || !_assetsReady || _suspended) return;
    double toneBal = left ? -1.0 : 1.0;
    String noiseFile = '';
    double maskBal = 0.0;
    if (widget.mode == TestMode.standard) {
      isMasking = !left && (vol - savedLeftEarThreshold > 0.4);
      noiseFile = 'noise_${freq}_nb.wav';
      maskBal = left ? 1.0 : -1.0;
    } else if (widget.mode == TestMode.fsTest) {
      isMasking = true;
      maskBal = left ? -1.0 : 1.0;
      noiseFile = !isNotchPhase
          ? 'noise_${freq}_nb.wav'
          : 'noise_${freq}_p70.wav';
    }
    final toneFile = widget.mode == TestMode.fsTest
        ? 'pulsed_tone_$freq.wav'
        : 'tone_$freq.wav';
    _runAudio(
      (isCurrent) async {
        await _audioSession.audio.stop();
        if (!isCurrent()) return;
        if (isMasking) {
          await _audioSession.audio.playMask(
            noiseFile,
            1.0,
            maskBal,
            isCurrent: isCurrent,
          );
          if (!isCurrent()) return;
        }
        await _audioSession.audio.playTone(
          toneFile,
          vol,
          toneBal,
          isCurrent: isCurrent,
        );
      },
      () {
        isPlaying = true;
        _awaitingResponse = true;
      },
    );
  }

  void _stop() {
    _practiceCanAnswer = false;
    _awaitingResponse = false;
    ++_audioRequest;
    _playbackTimer?.cancel();
    unawaited(
      _audioSession.stop().catchError((Object _) {
        if (mounted) {
          setState(
            () => _audioError = 'Unable to stop audio. Exit the assessment and check the device.',
          );
        }
      }),
    );
    if (mounted) {
      setState(() {
        isPlaying = false;
        isPlayingSample = false;
        isPlayingSampleNoise = false;
        _busy = false;
      });
    }
  }

  double _cleanVol(double value) => (value * 100).round() / 100.0;

  /// Handles user confirmation of hearing the tone (A "Hit").
  /// Preserves the legacy normalized-volume staircase (not calibrated dB).
  void _yes() {
    if (!_awaitingResponse || _busy || _suspended) return;
    _stop();
    if (vol <= 0.01) {
      // Minimum volume reached; record as threshold.
      _recordAndNext();
    } else {
      setState(() {
        // User heard the tone, decrease the normalized volume by 0.10 (not a measured dB step)
        vol = _cleanVol(vol - 0.10).clamp(0.0, 1.0);
        hasReversed = true;
      });
      // Variable inter-stimulus interval to prevent rhythmic anticipation
      int randomDelayMs = 1000 + Random().nextInt(1500);
      _schedulePlay(Duration(milliseconds: randomDelayMs));
    }
  }

  /// Handles a user's failure to hear the tone (A "Miss").
  void _no() {
    if (!_awaitingResponse || _busy || _suspended) return;
    _stop();
    if (vol >= 1.0) {
      // Maximum volume reached; record as threshold to prevent infinite loops.
      _recordAndNext();
    } else if (hasReversed) {
      setState(() {
        // User missed the tone after a reversal, increase normalized volume by 0.05 (not a measured dB step)
        vol = _cleanVol(vol + 0.05).clamp(0.0, 1.0);
        thresholdConfirmations++;
      });
      // Legacy behavior counts misses after reversal; this is not validated threshold confirmation.
      if (thresholdConfirmations >= 2) {
        _recordAndNext();
      } else {
        int randomDelayMs = 1000 + Random().nextInt(1500);
        _schedulePlay(Duration(milliseconds: randomDelayMs));
      }
    } else {
      // Initial ascending phase (haven't crossed the threshold yet), increase by 5 dB.
      setState(() => vol = _cleanVol(vol + 0.05).clamp(0.0, 1.0));
      int randomDelayMs = 1000 + Random().nextInt(1500);
      _schedulePlay(Duration(milliseconds: randomDelayMs));
    }
  }

  /// Records the confirmed threshold and queries the Gaussian Process
  /// to determine the next optimal frequency to test.
  void _recordAndNext() {
    // 1. Save threshold data for the current ear
    if (left) {
      resL[freq.toString()] = vol;
      if (!testedL.contains(freq.toDouble())) testedL.add(freq.toDouble());
    } else {
      resR[freq.toString()] = vol;
      if (!testedR.contains(freq.toDouble())) testedR.add(freq.toDouble());
    }

    // 2. Filter out already tested frequencies
    List<double> cur = left ? testedL : testedR;
    List<double> avail = pool.where((c) => !cur.contains(c)).toList();
    double maxU = -1, best = -1;

    // 3. Active Learning Loop: Calculate uncertainty for all remaining frequencies
    if (avail.isNotEmpty) {
      for (double c in avail) {
        double u = gp.calculateUncertainty(c, cur);
        if (u > maxU) {
          maxU = u;
          best = c; // Select the frequency with the highest predictive variance
        }
      }
    }

    // Update overall AI confidence metric for the UI
    setState(() => confidence = 1.0 - (maxU == -1 ? 0 : maxU));

    // 4. Termination Condition: End if pool is empty or confidence >= 95% (min 4 points)
    if (avail.isEmpty || (confidence >= 0.95 && cur.length >= 4)) {
      left ? _switch() : _finish();
      return;
    }
    _startNewFreq(best.toInt());
  }

  void _switch() {
    double sum = 0;
    resL.forEach((k, v) => sum += v);
    savedLeftEarThreshold = resL.isNotEmpty ? sum / resL.length : 0.0;
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (c) => AlertDialog(
        title: Text(t('left_ear') + " Done"),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.pop(c);
              setState(() {
                left = false;
                freq = 1000;
                testedL.clear();
                testedR.clear();
                confidence = 0;
              });
              _startNewFreq(1000);
            },
            child: const Text("Start Right Ear"),
          ),
        ],
      ),
    );
  }

  void _finish() async {
    if (widget.mode == TestMode.fsTest && !isNotchPhase) {
      baselineNbL = Map.from(resL);
      baselineNbR = Map.from(resR);
      showDialog(
        context: context,
        barrierDismissible: false,
        builder: (c) => AlertDialog(
          title: const Text(
            "Phase 1 Complete",
            style: TextStyle(color: Colors.purple, fontWeight: FontWeight.bold),
          ),
          content: const Text(
            "Baseline Narrowband data acquired.\n\nPlease keep the headphones on. We are now starting the Notched-Noise Phase 2.",
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(c);
                setState(() {
                  isNotchPhase = true;
                  left = true;
                  freq = 1000;
                  resL.clear();
                  resR.clear();
                  testedL.clear();
                  testedR.clear();
                  confidence = 0;
                });
                _startNewFreq(1000);
              },
              child: const Text("Start Phase 2"),
            ),
          ],
        ),
      );
      return;
    }

    // Legacy offsets are preserved for compatibility. No measurement evidence
    // establishes these constants as hardware calibration or dB HL conversion.
    final Map<String, double> calibrationOffsets = {
      "250": 0.10, // Low freq roll-off compensation (+10 dB)
      "500": 0.12,
      "1000": 0.15, // Mid-range acoustic coupling baseline (+15 dB)
      "1500": 0.15,
      "2000": 0.12, // Ear canal resonance compensation (+12 dB)
      "3000": 0.14,
      "4000": 0.16,
      "6000": 0.18, // High-frequency transducer limitations (+18 dB)
      "8000": 0.20, // Extreme high-frequency roll-off (+20 dB)
    };

    /// Applies legacy offsets and bounds the software value to [0, 1].
    double applyCalibration(String freqKey, double rawVol) {
      double offset = calibrationOffsets[freqKey] ?? 0.15;
      return (rawVol + offset).clamp(0.0, 1.0);
    }

    // Apply the specific offsets to the raw threshold data
    resL.updateAll((key, value) => applyCalibration(key, value));
    resR.updateAll((key, value) => applyCalibration(key, value));

    if (widget.mode == TestMode.fsTest) {
      baselineNbL.updateAll((key, value) => applyCalibration(key, value));
      baselineNbR.updateAll((key, value) => applyCalibration(key, value));
    }

    // FINAL SAVE
    double sumL = 0, sumR = 0;
    resL.forEach((k, v) => sumL += v * 100);
    resR.forEach((k, v) => sumR += v * 100);

    int ptaL = (sumL / resL.length).toInt();
    int ptaR = (sumR / resR.length).toInt();
    int worse = max(ptaL, ptaR);
    int score = max(0, 100 - worse);

    const m = [
      "Jan",
      "Feb",
      "Mar",
      "Apr",
      "May",
      "Jun",
      "Jul",
      "Aug",
      "Sep",
      "Oct",
      "Nov",
      "Dec",
    ];
    DateTime n = DateTime.now();
    String typeStr = widget.mode == TestMode.standard ? 'standard' : 'fs_test';

    final res = {
      if (_startedAt != null) 'startedAt': _startedAt!.toIso8601String(),
      'completedAt': DateTime.now().toUtc().toIso8601String(),
      if (widget.simulation) 'simulation': true,
      if (widget.participant != null)
        'participant': widget.participant!.toJson(),
      'type': typeStr,
      'date': "${m[n.month - 1]} ${n.day}, ${n.year}",
      'score': score,
      'status': worse <= 25 ? "Good Hearing" : "Hearing Loss",
      'ptaLeft': ptaL,
      'ptaRight': ptaR,
      'left': resL,
      'right': resR,
      'nb_left': baselineNbL,
      'nb_right': baselineNbR,
    };

    if (!widget.simulation) await StorageManager.addTestResult(res);
    if (!mounted) return;
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(builder: (c) => ScoreGaugeScreen(data: res)),
    );
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed && !_suspended) {
      _suspended = true;
      _stop();
      setState(
        () => _audioError = isPracticeMode
            ? 'Audio paused. Return to the app and play the sample again.'
            : 'Assessment paused. Return to the app and tap Resume tone.',
      );
    } else if (state == AppLifecycleState.resumed) {
      setState(() => _suspended = false);
    }
  }

  @override
  void dispose() {
    unawaited(_toneCompletion?.cancel());
    _connectionTimer?.cancel();
    ++_audioRequest;
    WidgetsBinding.instance.removeObserver(this);
    _playbackTimer?.cancel();
    unawaited(_audioSession.close().catchError((Object _) {}));
    _pulseController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    String title = t('standard_mode');
    if (widget.mode == TestMode.fsTest) {
      title = isNotchPhase ? "Phase 2: Notched Noise" : "Phase 1: Narrowband";
    }
    final isStandardPractice =
        widget.mode == TestMode.standard && isPracticeMode;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return Scaffold(
      backgroundColor: isStandardPractice ? scheme.surface : Colors.white,
      appBar: AppBar(
        backgroundColor: isStandardPractice ? Colors.transparent : null,
        elevation: isStandardPractice ? 0 : null,
        actions: [
          if (widget.simulation)
            TextButton(
              onPressed: () {
                _stop();
                if (isPracticeMode) {
                  setState(() => isPracticeMode = false);
                  return;
                }
                final target = left ? resL : resR;
                for (final frequency in pool) {
                  target[frequency.toInt().toString()] = left ? 0.3 : 0.4;
                }
                left ? _switch() : _finish();
              },
              child: const Text('Skip'),
            ),
        ],
        title: Text(
          title,
          style: isStandardPractice
              ? TextStyle(
                  color: scheme.onSurface,
                  fontWeight: FontWeight.w700,
                )
              : TextStyle(
                  color: widget.mode == TestMode.fsTest
                      ? Colors.purple
                      : Colors.black,
                ),
        ),
        leadingWidth: isStandardPractice ? 64 : null,
        leading: isStandardPractice
            ? CircleBackButton(
                tooltip: 'Close practice',
                onTap: () {
                  _stop();
                  Navigator.pop(context);
                },
              )
            : IconButton(
                icon: const Icon(Icons.close),
                onPressed: () {
                  _stop();
                  Navigator.pop(context);
                },
              ),
      ),
      body: Column(
        children: [
          if (!isStandardPractice)
            TextButton.icon(
              onPressed: _stop,
              icon: const Icon(Icons.stop_circle_outlined),
              label: const Text('Stop audio'),
            ),
          if (widget.simulation)
            isStandardPractice
                ? Padding(
                    padding: const EdgeInsets.fromLTRB(20, 4, 20, 8),
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 480),
                      child: const SimulationBanner(
                        message:
                            'Simulation — Skip fills example values. Results are not saved to history.',
                      ),
                    ),
                  )
                : const Text(
                    'Simulation — Skip fills example values. Results are not saved to history.',
                  ),
          if (!isStandardPractice)
            const Padding(
              padding: EdgeInsets.all(12),
              child: Text(
                'Research prototype: levels are uncalibrated and results are not clinically validated.',
                textAlign: TextAlign.center,
              ),
            ),
          if (_checkingAssets) const LinearProgressIndicator(),
          if ((_audioError != null || !_headphonesConnected) &&
              !(isPracticeMode && widget.mode == TestMode.standard))
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 480),
                child: _AssessmentStatusCard(
                  headphonesConnected: _headphonesConnected,
                  suspended: _suspended,
                  assetsReady: _assetsReady,
                  checkingAssets: _checkingAssets,
                  isPracticeMode: isPracticeMode,
                  canResumeTone:
                      !isPracticeMode && !isPlaying && !_busy && _assetsReady,
                  message: !_headphonesConnected
                      ? 'Assessment paused. Reconnect your headphones to continue.'
                      : (_audioError ?? ''),
                  onRetryAssets: _checkAssets,
                  onResumeTone: _play,
                ),
              ),
            )
          else ...[
            if (!_assetsReady && !_checkingAssets)
              TextButton(
                onPressed: _checkAssets,
                child: const Text('Retry audio check'),
              ),
            if (!isPracticeMode && !isPlaying && !_busy && _assetsReady)
              TextButton(
                onPressed: _suspended || !_headphonesConnected ? null : _play,
                child: const Text('Resume tone'),
              ),
          ],
          Expanded(
            child: isPracticeMode
                ? SingleChildScrollView(child: _buildPracticeUI())
                : SingleChildScrollView(child: _buildTestUI()),
          ),
        ],
      ),
    );
  }

  Widget _buildPracticeUI() {
    if (widget.mode == TestMode.standard) {
      return StandardPractice(
        enableAutoTour: widget.enablePracticeTour && !widget.simulation,
        playing: isPlayingSample || _busy,
        ready: _assetsReady && !_busy && !_suspended && _headphonesConnected,
        canAnswer: _practiceCanAnswer,
        feedback: _practiceFeedback,
        status: _audioError != null || !_headphonesConnected
            ? _AssessmentStatusCard(
                headphonesConnected: _headphonesConnected,
                suspended: _suspended,
                assetsReady: _assetsReady,
                checkingAssets: _checkingAssets,
                isPracticeMode: true,
                canResumeTone: false,
                message: !_headphonesConnected
                    ? 'Practice paused. Reconnect your headphones to continue.'
                    : _audioError!,
                onRetryAssets: _checkAssets,
                onResumeTone: _playSample,
              )
            : null,
        onPlay: _playSample,
        onStop: _stopSample,
        onAnswer: (heard) {
          if (!_practiceCanAnswer) return;
          _stop();
          setState(
            () => _practiceFeedback = heard
                ? 'You selected Yes. Use this response whenever you hear a tone, even if it is faint. Try again or start the test when you are ready.'
                : 'You selected No. Use this response when you do not hear a tone. Check that your headphones are fitted and connected, then try the sample again.',
          );
        },
        onStart: _startRealTest,
      );
    }
    bool isFs = widget.mode == TestMode.fsTest;
    Color pCol = isFs ? Colors.purple : Colors.blue;

    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.school, size: 80, color: pCol),
          const SizedBox(height: 20),
          Text(
            t('practice_mode'),
            style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 10),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 32),
            child: Text(
              isFs
                  ? "Listen to a sample test tone and the specialized background masking noise so you know what to expect."
                  : t('listen_sample'),
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 16, color: Colors.grey),
            ),
          ),
          const SizedBox(height: 40),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24),
            child: isFs
                ? Column(
                    children: [
                      ElevatedButton.icon(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: isPlayingSample
                              ? Colors.red.shade50
                              : Colors.purple.shade50,
                          foregroundColor: isPlayingSample
                              ? Colors.red
                              : Colors.purple,
                          minimumSize: const Size(double.infinity, 50),
                        ),
                        icon: Icon(
                          isPlayingSample ? Icons.stop : Icons.volume_up,
                        ),
                        label: Text(
                          isPlayingSample ? t('stop_sample') : t('play_sample'),
                        ),
                        onPressed:
                            !_assetsReady ||
                                _busy ||
                                _suspended ||
                                !_headphonesConnected
                            ? null
                            : (isPlayingSample ? _stopSample : _playSample),
                      ),
                      const SizedBox(height: 12),
                      ElevatedButton.icon(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: isPlayingSampleNoise
                              ? Colors.red.shade50
                              : Colors.purple.shade50,
                          foregroundColor: isPlayingSampleNoise
                              ? Colors.red
                              : Colors.purple,
                          minimumSize: const Size(double.infinity, 50),
                        ),
                        icon: Icon(
                          isPlayingSampleNoise ? Icons.stop : Icons.blur_on,
                        ),
                        label: Text(
                          isPlayingSampleNoise
                              ? "Stop Sample Noise"
                              : "Play Sample Noise",
                        ),
                        onPressed:
                            !_assetsReady ||
                                _busy ||
                                _suspended ||
                                !_headphonesConnected
                            ? null
                            : (isPlayingSampleNoise
                                  ? _stopSampleNoise
                                  : _playSampleNoise),
                      ),
                    ],
                  )
                : ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: isPlayingSample
                          ? Colors.red.shade50
                          : Colors.blue.shade50,
                      foregroundColor: isPlayingSample
                          ? Colors.red
                          : Colors.blue,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 30,
                        vertical: 15,
                      ),
                    ),
                    icon: Icon(isPlayingSample ? Icons.stop : Icons.play_arrow),
                    label: Text(
                      isPlayingSample ? t('stop_sample') : t('play_sample'),
                      style: const TextStyle(fontSize: 18),
                    ),
                    onPressed:
                        !_assetsReady ||
                            _busy ||
                            _suspended ||
                            !_headphonesConnected
                        ? null
                        : (isPlayingSample ? _stopSample : _playSample),
                  ),
          ),
          const SizedBox(height: 40),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 32),
            child: ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.green,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 20),
                minimumSize: const Size(double.infinity, 60),
              ),
              onPressed:
                  !_assetsReady || _busy || _suspended || !_headphonesConnected
                  ? null
                  : _startRealTest,
              child: Text(
                t('start_actual_test'),
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTestUI() {
    Color tCol = widget.mode == TestMode.standard ? Colors.blue : Colors.purple;
    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: tCol.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  left ? t('left_ear') : t('right_ear'),
                  style: TextStyle(color: tCol, fontWeight: FontWeight.bold),
                ),
              ),
              Text(
                "${t('ai_confidence')}: ${(confidence * 100).toInt()}%",
                style: const TextStyle(color: Colors.grey),
              ),
            ],
          ),
          const SizedBox(height: 10),
          LinearProgressIndicator(
            value: confidence,
            backgroundColor: Colors.grey.shade100,
            color: tCol,
          ),
          const SizedBox(height: 24),
          if (widget.mode == TestMode.fsTest)
            Container(
              margin: const EdgeInsets.only(bottom: 20),
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.purple.shade50,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: Colors.purple.shade200),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.analytics, color: Colors.purple),
                  const SizedBox(width: 8),
                  Flexible(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          isNotchPhase
                              ? "NOTCHED-NOISE ACTIVE"
                              : "NARROWBAND ACTIVE",
                          style: const TextStyle(
                            color: Colors.purple,
                            fontWeight: FontWeight.bold,
                            fontSize: 12,
                          ),
                        ),
                        const Text(
                          "Masking same ear",
                          style: TextStyle(color: Colors.purple, fontSize: 10),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          AnimatedBuilder(
            animation: _pulseController,
            builder: (context, child) => Container(
              height: 200,
              width: 200,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: isPlaying
                    ? tCol.withOpacity(0.1 + (_pulseController.value * 0.1))
                    : Colors.grey.shade50,
                border: Border.all(
                  color: isPlaying
                      ? tCol.withOpacity(0.5)
                      : Colors.grey.shade200,
                  width: 2,
                ),
              ),
              child: Center(
                child: Icon(
                  Icons.headphones,
                  size: 80,
                  color: isPlaying ? tCol : Colors.grey.shade300,
                ),
              ),
            ),
          ),
          const SizedBox(height: 20),
          Text(
            isPlaying
                ? t('playing_tone')
                : (_awaitingResponse
                      ? 'Tone finished. Did you hear it?'
                      : t('preparing')),
            style: TextStyle(color: Colors.grey.shade600, fontSize: 16),
          ),
          const SizedBox(height: 5),
          const SizedBox(height: 24),
          Text(
            t('can_you_hear'),
            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 20),
          Row(
            children: [
              Expanded(
                child: ElevatedButton(
                  onPressed: _awaitingResponse && !_busy && !_suspended
                      ? _no
                      : null,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.red.shade50,
                    foregroundColor: Colors.red,
                    padding: const EdgeInsets.symmetric(vertical: 18),
                  ),
                  child: Text(t('no')),
                ),
              ),
              const SizedBox(width: 20),
              Expanded(
                child: ElevatedButton(
                  onPressed: _awaitingResponse && !_busy && !_suspended
                      ? _yes
                      : null,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: tCol,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 18),
                  ),
                  child: Text(t('yes')),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _AssessmentStatusCard extends StatelessWidget {
  const _AssessmentStatusCard({
    required this.headphonesConnected,
    required this.suspended,
    required this.assetsReady,
    required this.checkingAssets,
    required this.isPracticeMode,
    required this.canResumeTone,
    required this.message,
    required this.onRetryAssets,
    required this.onResumeTone,
  });

  final bool headphonesConnected;
  final bool suspended;
  final bool assetsReady;
  final bool checkingAssets;
  final bool isPracticeMode;
  final bool canResumeTone;
  final String message;
  final VoidCallback onRetryAssets;
  final VoidCallback onResumeTone;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final palette = theme.extension<ClinicalPalette>() ?? ClinicalPalette.light;

    final isDisconnected = !headphonesConnected;
    final isReconnected =
        headphonesConnected &&
        message ==
            'Headphones connected. Play the sample or tap Resume tone to continue.';
    final isLifecyclePause =
        headphonesConnected && !isReconnected && message.contains('paused');
    final isReadyNotice = isReconnected || isLifecyclePause;

    final accentGradient = isReadyNotice
        ? palette.brandGradient
        : LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [scheme.error, scheme.error.withValues(alpha: 0.7)],
          );

    final iconBg = isReadyNotice
        ? palette.standardModeContainer
        : scheme.errorContainer;
    final iconColor = isReadyNotice ? palette.standardMode : scheme.error;
    final tagFg = isReadyNotice
        ? palette.onStandardModeContainer
        : scheme.onErrorContainer;

    final icon = isDisconnected
        ? Icons.headset_off_rounded
        : isReconnected
        ? Icons.headset_rounded
        : isLifecyclePause
        ? Icons.pause_circle_outline_rounded
        : Icons.error_outline_rounded;

    final tagLabel = isDisconnected
        ? 'HEADPHONES DISCONNECTED'
        : isReconnected
        ? 'READY TO RESUME'
        : isLifecyclePause
        ? 'PAUSED'
        : 'AUDIO CHECK';

    final title = isDisconnected
        ? 'Reconnect your headphones'
        : isReconnected
        ? 'Headphones connected'
        : isLifecyclePause
        ? 'Assessment paused'
        : 'Audio issue';

    return AccentCard(
      accentGradient: accentGradient,
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: iconBg,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: iconColor.withValues(alpha: 0.18)),
                ),
                child: Icon(icon, color: iconColor, size: 24),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    StatusTag(
                      label: tagLabel,
                      bg: iconBg,
                      fg: tagFg,
                      icon: icon,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      title,
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w800,
                        color: scheme.onSurface,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      message,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: scheme.onSurfaceVariant,
                        height: 1.4,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          if (!assetsReady && !checkingAssets) ...[
            const SizedBox(height: 14),
            OutlinedButton.icon(
              onPressed: onRetryAssets,
              icon: const Icon(Icons.refresh_rounded, size: 18),
              label: const Text('Retry audio check'),
              style: OutlinedButton.styleFrom(
                minimumSize: const Size.fromHeight(46),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
          ],
          if (!isPracticeMode && canResumeTone) ...[
            const SizedBox(height: 14),
            GradientActionButton(
              enabled: !suspended && headphonesConnected,
              label: 'Resume tone',
              icon: Icons.play_arrow_rounded,
              onPressed: onResumeTone,
            ),
          ],
        ],
      ),
    );
  }
}
