import 'dart:async';
import 'dart:math';

import 'package:mobile_hearing_app/widgets/assessments/channel_check.dart';
import 'package:mobile_hearing_app/logic/assessment_shared/assessment_score.dart';

import 'package:mobile_hearing_app/core/errors/user_message.dart';
import 'package:mobile_hearing_app/core/audio/assessment/participant_audio.dart';
import 'package:mobile_hearing_app/widgets/assessments/listening_layout.dart';

import 'package:mobile_hearing_app/core/audio/device_audio.dart';
import 'package:mobile_hearing_app/core/assessment_session.dart';
import 'package:mobile_hearing_app/core/developer_settings.dart';

import 'package:flutter/material.dart';
import 'package:mobile_hearing_app/widgets/assessments/audiometry_test_view.dart';
import 'package:mobile_hearing_app/widgets/assessments/standard_practice.dart';
import 'package:mobile_hearing_app/app/theme/app_theme.dart';
import 'package:mobile_hearing_app/core/audio/assessment/assessment_audio.dart';
import 'package:mobile_hearing_app/core/audio/assessment/assessment_assets.dart';
import 'package:mobile_hearing_app/core/utils/app_translations.dart';
import 'package:mobile_hearing_app/pages/results/assessment_save_page.dart';

import 'package:mobile_hearing_app/logic/assessment_shared/frequencies.dart';
import 'package:mobile_hearing_app/logic/assessment_shared/test_mode.dart';
import 'package:mobile_hearing_app/logic/assessment_shared/gaussian_process.dart';
import 'package:mobile_hearing_app/pages/results/assessment_score_page.dart';
import 'package:mobile_hearing_app/logic/participants/participant_profile.dart';
import 'package:mobile_hearing_app/widgets/shared/clinical_dialog.dart';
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
    with WidgetsBindingObserver {
  bool isPracticeMode = true;
  bool _finished = false;
  bool _practiceCanAnswer = false;
  String? _practiceFeedback;
  bool isPlayingSample = false;
  bool isPlayingSampleNoise = false;
  bool isNotchPhase = false;
  Map<String, dynamic> baselineNbL = {};
  Map<String, dynamic> baselineNbR = {};
  bool isPlaying = false;
  bool _pendingTone = false;
  bool _manuallyStopped = false;
  bool _awaitingResponse = false;
  StreamSubscription<void>? _toneCompletion;
  double vol = 0.4;
  int freq = 1000;
  bool left = true;
  double confidence = 0.0;
  late final bool _standardMaskingEnabled;
  late final AssessmentAudioSession _audioSession;
  Timer? _playbackTimer;
  Timer? _connectionTimer;
  bool _headphonesConnected = true;
  bool _checkingChannels = false;
  bool _checkingRight = false;
  bool _sampleStarted = false;
  bool _channelsVerified = false;
  ParticipantOutput? _observedOutput;
  bool get _participant => AssessmentSession.ready && !widget.simulation;

  void _invalidateChannels() {
    _sampleStarted = false;
    _checkingRight = false;
    _channelsVerified = false;
  }

  Future<void>? _connectionCheck;
  bool _checkingAnswer = false;
  bool _resumeAnswer = false;
  DateTime? _startedAt;
  bool _busy = false,
      _assetsReady = false,
      _checkingAssets = true,
      _suspended = false;
  int _audioRequest = 0;
  String? _audioError;
  bool _volumeChanged = false;
  bool _restoringVolume = false;
  double? _currentVolume;
  String? _volumeRestoreError;
  final ValueNotifier<int> _interruptionRevision = ValueNotifier<int>(0);
  bool _interruptionDialogOpen = false;
  BuildContext? _interruptionDialogContext;
  bool hasReversed = false;
  int thresholdConfirmations = 0;
  GaussianProcess gp = GaussianProcess();
  static final pool = assessmentFrequencies
      .map((hz) => hz.toDouble())
      .toList(growable: false);
  List<double> testedL = [];
  List<double> testedR = [];
  Map<String, dynamic> resL = {};
  Map<String, dynamic> resR = {};
  double savedLeftEarThreshold = 0.0;

  @override
  void initState() {
    super.initState();
    // Keep preflight, every presentation and the result on the same setting.
    _standardMaskingEnabled = DeveloperSettings.standardMaskingEnabled.value;
    WidgetsBinding.instance.addObserver(this);
    _audioSession = AssessmentAudioSession(
      widget.audio ?? ParticipantAudio(AssessmentSession.resolveOutput),
    );
    _toneCompletion = _audioSession.audio.toneCompleted.listen(
      (_) {
        if (!mounted) return;
        if (_finished) return;
        final awaitingResponse = _awaitingResponse;
        final practiceCanAnswer = _practiceCanAnswer;
        _stop();
        setState(() {
          _awaitingResponse = awaitingResponse;
          _practiceCanAnswer = practiceCanAnswer;
        });
      },
      onError: (Object error) {
        if (!mounted || _finished) return;
        _invalidateChannels();
        _stop();
        setState(
          () => _audioError = errorMessage(
            error,
            fallback: 'Audio stopped. Check the headphones and try again.',
          ),
        );
        _syncInterruptionDialog();
      },
    );
    _checkAssets();
    if (AssessmentSession.ready && !widget.simulation) {
      _headphonesConnected = false;
      _checkConnection();
      _connectionTimer = Timer.periodic(
        const Duration(milliseconds: 250),
        (_) => _checkConnection(),
      );
    }
  }

  Future<void> _checkAssets() async {
    if (mounted) setState(() => _checkingAssets = true);
    try {
      final missing =
          await (widget.checkAssets?.call(widget.mode) ??
              AssessmentAssets.missingFor(
                widget.mode,
                standardMaskingEnabled: _standardMaskingEnabled,
              ));
      if (!mounted) return;
      setState(() {
        _assetsReady = missing.isEmpty;
        _audioError = missing.isEmpty ? null : 'Assessment audio files are unavailable. Contact the project maintainer.';
      });
      _syncInterruptionDialog();
    } catch (_) {
      if (mounted) {
        setState(
          () => _audioError =
              'Unable to check assessment audio files. Please retry.',
        );
        _syncInterruptionDialog();
      }
    } finally {
      if (mounted) {
        setState(() => _checkingAssets = false);
        _syncInterruptionDialog();
      }
    }
  }

  bool get _shouldShowInterruptionDialog =>
      ((!isPracticeMode && !_checkingChannels) || _volumeChanged) &&
      (_audioError != null || !_headphonesConnected || _volumeChanged) &&
      !(widget.simulation && !_assetsReady);

  void _syncInterruptionDialog() {
    if (!mounted || _finished) return;
    if (_shouldShowInterruptionDialog) {
      if (_interruptionDialogOpen) {
        _interruptionRevision.value++;
        return;
      }
      _interruptionDialogOpen = true;
      unawaited(
        showDialog<void>(
          context: context,
          barrierDismissible: false,
          builder: (dialogContext) {
            _interruptionDialogContext = dialogContext;
            return PopScope(
              canPop: false,
              child: ValueListenableBuilder<int>(
                valueListenable: _interruptionRevision,
                builder: (_, _, _) {
                  return Dialog(
                    backgroundColor: Colors.transparent,
                    elevation: 0,
                    insetPadding: const EdgeInsets.symmetric(
                      horizontal: 24,
                      vertical: 24,
                    ),
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 400),
                      child: SingleChildScrollView(
                        child: _AssessmentStatusCard(
                          headphonesConnected: _headphonesConnected,
                          suspended: _suspended,
                          assetsReady: _assetsReady,
                          checkingAssets: _checkingAssets,
                          isPracticeMode: false,
                          canResumeTone: !isPlaying && !_busy && _assetsReady,
                          resumeAnswer: _resumeAnswer,
                          volumeChanged: _volumeChanged && _headphonesConnected,
                          restoringVolume: _restoringVolume,
                          currentVolume: _currentVolume,
                          targetVolume: AssessmentSession.mediaVolume,
                          volumeRestoreError: _volumeRestoreError,
                          message: !_headphonesConnected
                              ? 'Assessment paused. Reconnect your headphones to continue.'
                              : _volumeChanged
                              ? 'Volume changed. Restore the level from Sound Check to continue.'
                              : (_audioError ?? ''),
                          onRetryAssets: _checkAssets,
                          onResumeTone: _volumeChanged && _headphonesConnected
                              ? _restoreVolumeAndResume
                              : _resumeFromInterruption,
                          onExit: _exitFromInterruption,
                        ),
                      ),
                    ),
                  );
                },
              ),
            );
          },
        ).whenComplete(() {
          _interruptionDialogOpen = false;
          _interruptionDialogContext = null;
        }),
      );
    } else if (_interruptionDialogOpen) {
      _closeInterruptionDialog();
    }
  }

  Future<void> _restoreVolumeAndResume() async {
    if (_restoringVolume ||
        _suspended ||
        !_headphonesConnected ||
        AssessmentSession.returnCheckRequired) {
      return;
    }
    final request = _audioRequest;
    final target = AssessmentSession.mediaVolume;
    if (target == null) {
      _resumeFromInterruption();
      return;
    }
    setState(() {
      _restoringVolume = true;
      _volumeRestoreError = null;
    });
    _interruptionRevision.value++;
    try {
      await AssessmentSession.resolveOutput();
      if (!mounted ||
          _suspended ||
          request != _audioRequest ||
          AssessmentSession.returnCheckRequired) {
        return;
      }
      await DeviceAudio.setVolume(target);
      final actual = await DeviceAudio.volume();
      if (!mounted) return;
      if (_suspended ||
          request != _audioRequest ||
          AssessmentSession.returnCheckRequired) {
        return;
      }
      if ((actual - target).abs() <= .001) {
        setState(() {
          _restoringVolume = false;
          _volumeChanged = false;
          _currentVolume = actual;
          _volumeRestoreError = null;
          _audioError = null;
        });
        _closeInterruptionDialog();
        if (!isPracticeMode && !_checkingChannels) _continueTrial();
      } else {
        setState(() {
          _restoringVolume = false;
          _currentVolume = actual;
          _volumeRestoreError = 'Unable to restore the original media volume. Check the device and try again.';
        });
        _interruptionRevision.value++;
      }
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _restoringVolume = false;
        _volumeRestoreError = 'Unable to restore the original media volume. Check the device and try again.';
      });
      _interruptionRevision.value++;
    } finally {
      if (mounted && _restoringVolume) {
        setState(() => _restoringVolume = false);
        _interruptionRevision.value++;
      }
    }
  }

  void _closeInterruptionDialog() {
    final dialogContext = _interruptionDialogContext;
    if (dialogContext != null && dialogContext.mounted) {
      Navigator.of(dialogContext).pop();
    }
    _interruptionDialogOpen = false;
    _interruptionDialogContext = null;
  }

  void _resumeFromInterruption() {
    if (_suspended ||
        !_headphonesConnected ||
        AssessmentSession.returnCheckRequired) {
      return;
    }
    _closeInterruptionDialog();
    if (mounted) setState(() => _audioError = null);
    _continueTrial();
  }

  void _continueTrial() {
    if (_participant && !_channelsVerified) {
      _beginChannelCheck();
      return;
    }
    if (_resumeAnswer) {
      setState(() {
        _awaitingResponse = true;
        _resumeAnswer = false;
      });
    } else {
      _play();
    }
  }

  void _interrupt() {
    // A tone which ended before the interruption must not be played twice.
    if (!isPracticeMode &&
        widget.mode == TestMode.standard &&
        _awaitingResponse &&
        !isPlaying) {
      _resumeAnswer = true;
    }
    _stop();
  }

  void _exitFromInterruption() {
    _stop();
    _closeInterruptionDialog();
    if (mounted && Navigator.canPop(context)) {
      Navigator.pop(context);
    }
  }

  Future<void> _checkConnection() => _connectionCheck ??= _readConnection()
      .whenComplete(() => _connectionCheck = null);

  Future<void> _readConnection() async {
    if (_finished || _suspended || AssessmentSession.returnCheckRequired) {
      return;
    }
    bool connected;
    ParticipantOutput? output;
    try {
      connected = await DeviceAudio.connected(participant: true);
      if (AssessmentSession.headphones != null) {
        final outputs = await DeviceAudio.participantOutputs();
        output = AssessmentSession.matchOutput(outputs);
        connected =
            connected && output != null && output.canRoute && output.id != null;
      }
    } catch (_) {
      connected = false;
    }
    if (!mounted ||
        _finished ||
        _suspended ||
        AssessmentSession.returnCheckRequired) {
      return;
    }

    // A reconnect can replace the Android ID between two polls.
    final previous = _observedOutput;
    final changedOutput =
        connected &&
        previous != null &&
        (previous.id != output?.id ||
            previous.identity != output?.identity ||
            previous.label != output?.label);
    if (connected && output != null) {
      _observedOutput = output;
      if (AssessmentSession.outputId != output.id) {
        AssessmentSession.selectOutput(output);
      }
    }
    if (connected != _headphonesConnected || changedOutput) {
      if (!connected || changedOutput) {
        _invalidateChannels();
        _interrupt();
      }
      setState(() {
        _headphonesConnected = connected;
        _audioError = connected
            ? (isPracticeMode || _checkingChannels
                  ? null
                  : 'Headphones reconnected. Check both ears before continuing.')
            : 'Assessment paused. Reconnect your headphones to continue.';
      });
      _syncInterruptionDialog();
      return;
    }

    // Monitor fixed media volume during active test
    final targetVolume = AssessmentSession.mediaVolume;
    if (connected &&
        !_suspended &&
        !AssessmentSession.returnCheckRequired &&
        !_restoringVolume &&
        targetVolume != null) {
      try {
        final actual = await DeviceAudio.volume();
        if (!mounted ||
            _suspended ||
            AssessmentSession.returnCheckRequired ||
            _restoringVolume) {
          return;
        }
        final changed = (actual - targetVolume).abs() > .001;
        if (changed) {
          final volumeMoved =
              !_volumeChanged ||
              _currentVolume == null ||
              (actual - _currentVolume!).abs() > .001;
          if (volumeMoved) {
            if (!_volumeChanged) {
              if (_checkingChannels) _invalidateChannels();
              _interrupt();
            }
            setState(() {
              _volumeChanged = true;
              _currentVolume = actual;
              _volumeRestoreError = null;
            });
            _syncInterruptionDialog();
          }
        } else if (_volumeChanged &&
            (_currentVolume == null ||
                (actual - _currentVolume!).abs() > .001)) {
          setState(() => _currentVolume = actual);
          _syncInterruptionDialog();
        }
      } catch (_) {
        if (!mounted ||
            _suspended ||
            _finished ||
            _restoringVolume ||
            _volumeChanged) {
          return;
        }
        if (_checkingChannels) _invalidateChannels();
        _interrupt();
        setState(() {
          _volumeChanged = true;
          _currentVolume = null;
          _volumeRestoreError =
              'Could not verify media volume. Restore it to continue.';
        });
        _syncInterruptionDialog();
      }
    }
  }

  Future<void> _answer(bool heard) async {
    if (_checkingAnswer ||
        !_awaitingResponse ||
        _busy ||
        _finished ||
        _suspended) {
      return;
    }
    _checkingAnswer = true;
    try {
      if (AssessmentSession.ready && !widget.simulation) {
        await _checkConnection();
      }
      if (!mounted ||
          !_awaitingResponse ||
          _volumeChanged ||
          !_headphonesConnected ||
          _suspended ||
          AssessmentSession.returnCheckRequired) {
        return;
      }
      heard ? _yes() : _no();
    } finally {
      _checkingAnswer = false;
    }
  }

  void _schedulePlay(Duration delay) {
    _playbackTimer?.cancel();
    if (mounted) {
      setState(() {
        _pendingTone = true;
        _manuallyStopped = false;
      });
    } else {
      _pendingTone = true;
      _manuallyStopped = false;
    }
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
        AssessmentSession.returnCheckRequired ||
        !_assetsReady ||
        _suspended ||
        !_headphonesConnected ||
        _volumeChanged) {
      return;
    }
    if (AssessmentSession.ready && !widget.simulation) {
      final beforeCheck = _audioRequest;
      await _checkConnection();
      if (!mounted ||
          beforeCheck != _audioRequest ||
          AssessmentSession.returnCheckRequired ||
          !_headphonesConnected ||
          _suspended ||
          _busy ||
          _volumeChanged) {
        return;
      }
    }
    final request = ++_audioRequest;
    setState(() {
      _busy = true;
      _pendingTone = false;
      _manuallyStopped = false;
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
    } catch (error) {
      if (mounted && request == _audioRequest) {
        setState(() {
          isPlaying = false;
          _invalidateChannels();
          _audioError = errorMessage(
            error,
            fallback: 'Audio playback failed. Check the assessment audio and try again.',
          );
        });
        _syncInterruptionDialog();
      }
    } finally {
      if (mounted && request == _audioRequest) {
        setState(() => _busy = false);
        if (_interruptionDialogOpen) _interruptionRevision.value++;
      }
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
    if (widget.mode == TestMode.standard && !_standardMaskingEnabled) return;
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

  void _beginChannelCheck() {
    _stop();
    setState(() {
      _invalidateChannels();
      _checkingChannels = true;
      _audioError = null;
    });
  }

  void _playChannel() {
    setState(() => _sampleStarted = false);
    final right = _checkingRight;
    _runAudio(
      (current) async {
        await _audioSession.audio.stop();
        if (!current()) return;
        await _audioSession.audio.playTone(
          'tone_1000.wav',
          0.4,
          right ? 1.0 : -1.0,
          isCurrent: current,
        );
      },
      () {
        isPlayingSample = true;
        _sampleStarted = true;
      },
    );
  }

  Future<void> _confirmChannel() async {
    if (!_sampleStarted || _busy || _checkingAnswer) return;
    _checkingAnswer = true;
    try {
      final right = _checkingRight;
      await _checkConnection();
      if (!mounted ||
          !_sampleStarted ||
          _busy ||
          _suspended ||
          _volumeChanged ||
          !_headphonesConnected ||
          AssessmentSession.returnCheckRequired ||
          right != _checkingRight ||
          _audioError != null) {
        return;
      }
      _stop();
      setState(() {
        _sampleStarted = false;
        _checkingRight = true;
        _channelsVerified = right;
        _checkingChannels = !right;
      });
      if (!right) return;
      if (isPracticeMode) {
        _startRealTest();
      } else {
        _continueTrial();
      }
    } finally {
      _checkingAnswer = false;
    }
  }

  void _startRealTest() {
    if (!_assetsReady ||
        _busy ||
        _suspended ||
        !_headphonesConnected ||
        _volumeChanged) {
      return;
    }
    if (_participant && !_channelsVerified) {
      _beginChannelCheck();
      return;
    }
    _startedAt ??= DateTime.now().toUtc();
    _stop();
    setState(() {
      isPracticeMode = false;
      _audioError = null;
    });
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
    if (_participant && !_channelsVerified) return;
    if (_finished ||
        _busy ||
        !_assetsReady ||
        _suspended ||
        _awaitingResponse) {
      return;
    }
    double toneBal = left ? -1.0 : 1.0;
    String noiseFile = '';
    double maskBal = 0.0;
    bool isMasking = false;
    if (widget.mode == TestMode.standard) {
      // Preserve the existing right-ear trigger in normalized app levels.
      isMasking =
          _standardMaskingEnabled &&
          !left &&
          (vol - savedLeftEarThreshold > 0.4);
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

  void _stop({bool manual = false}) {
    _practiceCanAnswer = false;
    // Stop silences an already started Standard tone. The participant can
    // still answer exactly once, with no way to replay this presentation.
    _awaitingResponse =
        manual && widget.mode == TestMode.standard && _awaitingResponse;
    _pendingTone = false;
    _manuallyStopped = manual;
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
    if (_finished || !_awaitingResponse || _busy || _suspended) return;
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
    if (_finished || !_awaitingResponse || _busy || _suspended) return;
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
    showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (c) {
        final tone = widget.mode == TestMode.fsTest
            ? ClinicalDialogTone.secondary
            : ClinicalDialogTone.primary;
        return ClinicalDialog(
          centered: true,
          tone: tone,
          icon: Icons.check_circle_rounded,
          title: '${t('left_ear')} Done',
          subtitle: 'Left ear screening is complete. Keep your headphones in place and continue when you are ready to test your right ear.',
          actions: [
            ClinicalDialogButton.primary(
              context: c,
              label: 'Start Right Ear',
              tone: tone,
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
            ),
          ],
        );
      },
    );
  }

  void _finish() {
    if (_finished) return;
    if (widget.mode == TestMode.fsTest && !isNotchPhase) {
      baselineNbL = Map.from(resL);
      baselineNbR = Map.from(resR);
      showDialog<void>(
        context: context,
        barrierDismissible: false,
        builder: (c) => ClinicalDialog(
          centered: true,
          tone: ClinicalDialogTone.secondary,
          icon: Icons.analytics_rounded,
          title: 'Phase 1 Complete',
          subtitle: 'Baseline Narrowband data acquired.\n\nPlease keep the headphones on. We are now starting the Notched-Noise Phase 2.',
          actions: [
            ClinicalDialogButton.primary(
              context: c,
              label: 'Start Phase 2',
              tone: ClinicalDialogTone.secondary,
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
            ),
          ],
        ),
      );
      return;
    }

    _finished = true;
    _connectionTimer?.cancel();
    _stop();

    /// Applies legacy offsets and bounds the software value to [0, 1].
    double applyCalibration(String freqKey, double rawVol) {
      double offset = relativeLevelOffsets[freqKey] ?? 0.15;
      return (rawVol + offset).clamp(0.0, 1.0);
    }

    // Adjust copies once. Retries retain this exact snapshot.
    Map<String, double> adjusted(Map<String, dynamic> source) =>
        Map.unmodifiable(
          source.map(
            (key, value) =>
                MapEntry(key, applyCalibration(key, (value as num).toDouble())),
          ),
        );
    final leftLevels = adjusted(resL);
    final rightLevels = adjusted(resR);
    int average(Map<String, double> levels) =>
        (levels.values.fold<double>(0, (sum, value) => sum + value * 100) /
                levels.length)
            .toInt();
    final ptaL = average(leftLevels);
    final ptaR = average(rightLevels);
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

    final random = Random.secure();
    final res = Map<String, dynamic>.unmodifiable({
      if (!widget.simulation) ...{
        'assessmentId': List.generate(
          16,
          (_) => random.nextInt(256).toRadixString(16).padLeft(2, '0'),
        ).join(),
        'savedAt': n.toUtc().toIso8601String(),
      },
      if (_startedAt != null) 'startedAt': _startedAt!.toIso8601String(),
      'completedAt': n.toUtc().toIso8601String(),
      if (widget.simulation) 'simulation': true,
      if (widget.participant != null)
        'participant': Map<String, dynamic>.unmodifiable(
          widget.participant!.toJson(),
        ),
      'type': typeStr,
      if (widget.mode == TestMode.standard)
        'standardMaskingEnabled': _standardMaskingEnabled,
      'date': "${m[n.month - 1]} ${n.day}, ${n.year}",
      'score': score,
      'status': widget.mode == TestMode.standard
          ? 'Completed'
          : (worse <= 25 ? 'Good Hearing' : 'Hearing Loss'),
      'ptaLeft': ptaL,
      'ptaRight': ptaR,
      'left': leftLevels,
      'right': rightLevels,
      'nb_left': adjusted(baselineNbL),
      'nb_right': adjusted(baselineNbR),
    });

    final destination = widget.simulation
        ? ScoreGaugeScreen(data: res)
        : AssessmentSavePage(result: res);
    Navigator.pushReplacement(
      context,
      MaterialPageRoute<void>(builder: (_) => destination),
    );
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (_finished) return;
    if (state != AppLifecycleState.resumed && !_suspended) {
      _suspended = true;
      if (_checkingChannels) _invalidateChannels();
      _interrupt();
      setState(
        () => _audioError = isPracticeMode
            ? 'Playback paused while away.'
            : 'Playback paused while you left the app.',
      );
      _syncInterruptionDialog();
    } else if (state == AppLifecycleState.resumed) {
      setState(() {
        _suspended = false;
        if (_audioError == 'Playback paused while away.') {
          _audioError =
              'Playback paused while away. Play the sample again when ready.';
        } else if (_audioError == 'Playback paused while you left the app.') {
          _audioError = _resumeAnswer
              ? 'Playback paused. Continue with your answer.'
              : 'Playback paused. Tap Resume tone to restart.';
        }
      });
      _syncInterruptionDialog();
    }
  }

  @override
  void dispose() {
    _interruptionRevision.dispose();
    unawaited(_toneCompletion?.cancel());
    _connectionTimer?.cancel();
    ++_audioRequest;
    WidgetsBinding.instance.removeObserver(this);
    _playbackTimer?.cancel();
    unawaited(_audioSession.close().catchError((Object _) {}));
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
      backgroundColor: scheme.surface,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        actions: [
          if (widget.simulation)
            Padding(
              padding: const EdgeInsets.only(right: 12),
              child: TextButton.icon(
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
                icon: const Icon(Icons.skip_next_rounded, size: 20),
                label: const Text('Skip'),
              ),
            ),
        ],
        title: Text(
          title,
          style: TextStyle(
            fontSize: ListeningLayout.of(context).titleSize,
            color: scheme.onSurface,
            fontWeight: FontWeight.w700,
          ),
        ),
        leadingWidth: 64,
        leading: CircleBackButton(
          tooltip: isPracticeMode ? 'Close practice' : 'Close assessment',
          onTap: () {
            _stop();
            Navigator.pop(context);
          },
        ),
      ),
      body: SafeArea(
        child: _checkingChannels
            ? ChannelCheck(
                right: _checkingRight,
                playing: isPlayingSample,
                busy: _busy,
                error: _audioError,
                device: AssessmentSession.headphones ?? '',
                genericUsb: _observedOutput?.genericUsb ?? false,
                enabled: !_suspended && _headphonesConnected && !_volumeChanged,
                started: _sampleStarted,
                resume: !isPracticeMode,
                onPlay: _playChannel,
                onStop: _stop,
                onConfirm: _confirmChannel,
              )
            : isPracticeMode
            ? Column(
                children: [
                  if (widget.simulation)
                    Padding(
                      padding: const EdgeInsets.fromLTRB(20, 4, 20, 8),
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 480),
                        child: const SimulationBanner(
                          message: 'Simulation — Skip fills example values. Results are not saved to history.',
                        ),
                      ),
                    ),
                  if (_checkingAssets) const LinearProgressIndicator(),
                  if ((_audioError != null || !_headphonesConnected) &&
                      !isStandardPractice)
                    Padding(
                      padding: const EdgeInsets.fromLTRB(20, 4, 20, 8),
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 480),
                        child: _AssessmentStatusCard(
                          headphonesConnected: _headphonesConnected,
                          suspended: _suspended,
                          assetsReady: _assetsReady,
                          checkingAssets: _checkingAssets,
                          isPracticeMode: true,
                          canResumeTone: false,
                          message: !_headphonesConnected
                              ? 'Practice paused. Reconnect your headphones to continue.'
                              : (_audioError ?? ''),
                          onRetryAssets: _checkAssets,
                          onResumeTone: _playSample,
                        ),
                      ),
                    ),
                  Expanded(
                    child: SingleChildScrollView(child: _buildPracticeUI()),
                  ),
                ],
              )
            : SingleChildScrollView(child: _buildTestUI()),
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
                ? 'You selected Yes.'
                : 'You selected No.',
          );
        },
        onStart: _startRealTest,
      );
    }
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final clinical =
        theme.extension<ClinicalPalette>() ?? ClinicalPalette.light;
    final canPlaySample =
        _assetsReady && !_busy && !_suspended && _headphonesConnected;
    final anySamplePlaying = isPlayingSample || isPlayingSampleNoise;

    return Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 480),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Align(
                alignment: Alignment.centerLeft,
                child: StatusTag(
                  label: t('practice_mode'),
                  icon: Icons.headphones_rounded,
                  bg: clinical.fsModeContainer,
                  fg: clinical.onFsModeContainer,
                ),
              ),
              const SizedBox(height: 16),
              AccentCard(
                accentGradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    clinical.fsMode,
                    Color.lerp(clinical.fsMode, const Color(0xFF9D6FF3), 0.5)!,
                  ],
                ),
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            'Audio samples',
                            style: theme.textTheme.titleSmall?.copyWith(
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        StatusTag(
                          label: anySamplePlaying ? 'Playing' : '1000 Hz',
                          bg: anySamplePlaying
                              ? scheme.secondaryContainer
                              : scheme.surfaceContainerLow,
                          fg: anySamplePlaying
                              ? scheme.onSecondaryContainer
                              : scheme.onSurfaceVariant,
                        ),
                      ],
                    ),
                    const SizedBox(height: 18),
                    Center(
                      child: TonePlaybackEmblem(
                        playing: anySamplePlaying,
                        accentColor: clinical.fsMode,
                        accentContainer: clinical.fsModeContainer,
                      ),
                    ),
                    const SizedBox(height: 14),
                    Text(
                      isPlayingSample
                          ? t('playing_tone')
                          : isPlayingSampleNoise
                          ? 'Playing masking noise...'
                          : canPlaySample
                          ? 'Ready'
                          : 'Waiting',
                      textAlign: TextAlign.center,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: anySamplePlaying
                            ? scheme.onSurface
                            : scheme.onSurfaceVariant,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 16),
                    TonePlaybackButton(
                      playing: isPlayingSample,
                      enabled: canPlaySample,
                      playLabel: t('play_sample'),
                      stopLabel: t('stop_sample'),
                      idleBackgroundColor: clinical.fsModeContainer,
                      idleForegroundColor: clinical.onFsModeContainer,
                      onPlay: _playSample,
                      onStop: _stopSample,
                    ),
                    const SizedBox(height: 10),
                    TonePlaybackButton(
                      playing: isPlayingSampleNoise,
                      enabled: canPlaySample,
                      playLabel: 'Play Sample Noise',
                      stopLabel: 'Stop Sample Noise',
                      playIcon: Icons.blur_on_rounded,
                      idleBackgroundColor: clinical.fsModeContainer,
                      idleForegroundColor: clinical.onFsModeContainer,
                      onPlay: _playSampleNoise,
                      onStop: _stopSampleNoise,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 18),
              GradientActionButton(
                enabled: canPlaySample,
                label: t('start_actual_test'),
                icon: Icons.arrow_forward_rounded,
                onPressed: _startRealTest,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTestUI() {
    return AudiometryTestView(
      mode: widget.mode,
      left: left,
      isNotchPhase: isNotchPhase,
      isPlaying: isPlaying,
      pendingTone: _pendingTone,
      manuallyStopped: _manuallyStopped,
      awaitingResponse: _awaitingResponse,
      busy: _busy,
      suspended: _suspended,
      assetsReady: _assetsReady,
      checkingAssets: _checkingAssets,
      headphonesConnected: _headphonesConnected,
      interruptionActive: _shouldShowInterruptionDialog,
      simulation: widget.simulation,
      onStop: () => _stop(manual: true),
      onResumeTone: _play,
      onRetryAssets: _checkAssets,
      onYes: () => _answer(true),
      onNo: () => _answer(false),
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
    this.volumeChanged = false,
    this.resumeAnswer = false,
    this.restoringVolume = false,
    this.currentVolume,
    this.targetVolume,
    this.volumeRestoreError,
    this.onExit,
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
  final bool volumeChanged;
  final bool resumeAnswer;
  final bool restoringVolume;
  final double? currentVolume;
  final double? targetVolume;
  final String? volumeRestoreError;
  final VoidCallback? onExit;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final palette = theme.extension<ClinicalPalette>() ?? ClinicalPalette.light;

    final isDisconnected = !headphonesConnected;
    final isVolumeAlert = !isDisconnected && volumeChanged;
    final isReconnected =
        headphonesConnected &&
        !isVolumeAlert &&
        message.startsWith('Headphones reconnected');
    final isLifecyclePause =
        headphonesConnected &&
        !isVolumeAlert &&
        !isReconnected &&
        (message.contains('paused') ||
            message.contains('replay from the start'));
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
        : isVolumeAlert
        ? Icons.volume_up_rounded
        : isReconnected
        ? Icons.headset_rounded
        : isLifecyclePause
        ? Icons.pause_circle_outline_rounded
        : Icons.error_outline_rounded;

    final tagLabel = isDisconnected
        ? 'HEADPHONES DISCONNECTED'
        : isVolumeAlert
        ? 'VOLUME CHANGED'
        : isReconnected
        ? 'CHECK BOTH EARS'
        : isLifecyclePause
        ? 'PAUSED'
        : 'AUDIO CHECK';

    final title = isDisconnected
        ? 'Reconnect your headphones'
        : isVolumeAlert
        ? 'Keep media volume fixed'
        : isReconnected
        ? 'Headphones connected'
        : isLifecyclePause
        ? (isPracticeMode ? 'Practice paused' : 'Assessment paused')
        : 'Audio issue';

    return Container(
      decoration: BoxDecoration(
        color: scheme.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(
          color: scheme.outlineVariant.withValues(alpha: 0.65),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.14),
            blurRadius: 28,
            offset: const Offset(0, 12),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(23),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(
              height: 3.5,
              decoration: BoxDecoration(gradient: accentGradient),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(22, 22, 22, 18),
              child: Column(
                mainAxisSize: MainAxisSize.min,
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
                          border: Border.all(
                            color: iconColor.withValues(alpha: 0.18),
                          ),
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
                  if (isVolumeAlert && targetVolume != null) ...[
                    const SizedBox(height: 14),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 10,
                      ),
                      decoration: BoxDecoration(
                        color: scheme.surfaceContainerLow,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: scheme.outlineVariant.withValues(alpha: 0.65),
                        ),
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Current',
                                  style: theme.textTheme.labelSmall?.copyWith(
                                    color: scheme.onSurfaceVariant,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  currentVolume == null
                                      ? '--%'
                                      : '${(currentVolume! * 100).round()}%',
                                  style: theme.textTheme.titleSmall?.copyWith(
                                    color: scheme.error,
                                    fontWeight: FontWeight.w800,
                                    fontFeatures: const [
                                      FontFeature.tabularFigures(),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Icon(
                            Icons.arrow_forward_rounded,
                            size: 18,
                            color: scheme.onSurfaceVariant,
                          ),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.end,
                              children: [
                                Text(
                                  'Sound Check',
                                  style: theme.textTheme.labelSmall?.copyWith(
                                    color: scheme.onSurfaceVariant,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  '${(targetVolume! * 100).round()}%',
                                  style: theme.textTheme.titleSmall?.copyWith(
                                    color: palette.standardMode,
                                    fontWeight: FontWeight.w800,
                                    fontFeatures: const [
                                      FontFeature.tabularFigures(),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                  if (isVolumeAlert && volumeRestoreError != null) ...[
                    const SizedBox(height: 10),
                    Text(
                      volumeRestoreError!,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: scheme.error,
                        fontWeight: FontWeight.w600,
                        height: 1.35,
                      ),
                    ),
                  ],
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
                  if (!isPracticeMode && (isVolumeAlert || canResumeTone)) ...[
                    const SizedBox(height: 14),
                    GradientActionButton(
                      enabled:
                          !suspended && headphonesConnected && !restoringVolume,
                      loading: restoringVolume,
                      label: isVolumeAlert
                          ? 'Restore volume and resume'
                          : isReconnected
                          ? 'Check both ears'
                          : resumeAnswer
                          ? 'Continue to answer'
                          : 'Resume tone',
                      icon: isVolumeAlert
                          ? Icons.restore_rounded
                          : Icons.play_arrow_rounded,
                      onPressed: onResumeTone,
                    ),
                  ],
                  if (onExit != null) ...[
                    const SizedBox(height: 6),
                    TextButton(
                      onPressed: onExit,
                      style: TextButton.styleFrom(
                        foregroundColor: scheme.onSurfaceVariant,
                        minimumSize: const Size.fromHeight(40),
                      ),
                      child: const Text(
                        'Exit assessment',
                        style: TextStyle(fontWeight: FontWeight.w600),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
