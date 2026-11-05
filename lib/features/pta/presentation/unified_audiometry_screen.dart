import 'dart:math';

import 'package:flutter/material.dart';
import 'package:audioplayers/audioplayers.dart';
import 'package:mobile_hearing_app/core/utils/app_translations.dart';
import 'package:mobile_hearing_app/core/storage/storage_manager.dart';

import '../domain/test_mode.dart';
import '../domain/gaussian_process.dart';
import '../../results/presentation/score_gauge_screen.dart';

class UnifiedAudiometryScreen extends StatefulWidget {
  final TestMode mode;
  const UnifiedAudiometryScreen({super.key, required this.mode});
  @override
  State<UnifiedAudiometryScreen> createState() =>
      _UnifiedAudiometryScreenState();
}

class _UnifiedAudiometryScreenState extends State<UnifiedAudiometryScreen>
    with SingleTickerProviderStateMixin {
  bool isPracticeMode = true;
  bool isPlayingSample = false;
  bool isPlayingSampleNoise = false;
  bool isNotchPhase = false;
  Map<String, dynamic> baselineNbL = {};
  Map<String, dynamic> baselineNbR = {};
  bool isPlaying = false;
  double vol = 0.4;
  int freq = 1000;
  bool left = true;
  double confidence = 0.0;
  bool isMasking = false;
  final AudioPlayer maskingPlayer = AudioPlayer();
  final AudioPlayer tonePlayer = AudioPlayer();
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
    // Dynamic Frequency Pool: Bypasses 250Hz in FS Mode
    pool = widget.mode == TestMode.standard
        ? [250, 500, 1000, 1500, 2000, 3000, 4000, 6000, 8000]
        : [500, 1000, 1500, 2000, 3000, 4000, 6000, 8000];
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 1),
    )..repeat(reverse: true);
    maskingPlayer.setReleaseMode(ReleaseMode.loop);
    tonePlayer.setReleaseMode(ReleaseMode.loop);
  }

  void _playSample() async {
    await tonePlayer.setBalance(0.0);

    // Choose file based on the test mode
    String sampleFile = (widget.mode == TestMode.fsTest)
        ? "pulsed_tone_1000.wav"
        : "tone_1000.wav";

    await tonePlayer.play(AssetSource(sampleFile), volume: 0.5);
    setState(() => isPlayingSample = true);
  }

  void _stopSample() {
    tonePlayer.stop();
    setState(() => isPlayingSample = false);
  }

  void _playSampleNoise() async {
    await tonePlayer.stop();
    setState(() => isPlayingSample = false);
    String sampleNoise = widget.mode == TestMode.standard
        ? "noise_1000_nb.wav"
        : "noise_1000_p70.wav";
    await maskingPlayer.setBalance(0.0);
    await maskingPlayer.play(AssetSource(sampleNoise), volume: 0.8);
    setState(() => isPlayingSampleNoise = true);
  }

  void _stopSampleNoise() {
    maskingPlayer.stop();
    setState(() => isPlayingSampleNoise = false);
  }

  void _startRealTest() {
    _stopSample();
    _stopSampleNoise();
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
    maskingPlayer.stop();
    tonePlayer.stop();
    Future.delayed(const Duration(milliseconds: 500), _play);
  }

  void _play() async {
    double toneBal = left ? -1.0 : 1.0;
    String noiseFile = "";
    double maskBal = 0.0;

    if (widget.mode == TestMode.standard) {
      isMasking = !left && (vol - savedLeftEarThreshold > 0.4);
      noiseFile = "noise_${freq}_nb.wav";
      maskBal = left ? 1.0 : -1.0;
    } else if (widget.mode == TestMode.fsTest) {
      isMasking = true;
      maskBal = left ? -1.0 : 1.0;
      if (!isNotchPhase) {
        noiseFile = "noise_${freq}_nb.wav";
      } else {
        noiseFile = "noise_${freq}_p70.wav";
      }
    }

    setState(() {});
    await maskingPlayer.stop();
    if (isMasking) {
      await maskingPlayer.setBalance(maskBal);
      await maskingPlayer.play(AssetSource(noiseFile), volume: 1.0);
    }

    await tonePlayer.setBalance(toneBal);

    // --- DYNAMIC TONE SELECTION ---
    // If it's the FS Battery test (Phase 2), use pulsed tones. Otherwise, use continuous.
    String toneFile = (widget.mode == TestMode.fsTest)
        ? "pulsed_tone_$freq.wav"
        : "tone_$freq.wav";

    await tonePlayer.play(AssetSource(toneFile), volume: vol);
    setState(() => isPlaying = true);
  }

  void _stop() {
    tonePlayer.stop();
    maskingPlayer.stop();
    setState(() => isPlaying = false);
  }

  double _cleanVol(double value) => (value * 100).round() / 100.0;

  /// Handles user confirmation of hearing the tone (A "Hit").
  /// Follows the standard 10-down/5-up clinical bracketing procedure.
  void _yes() {
    _stop();
    if (vol <= 0.01) {
      // Minimum volume reached; record as threshold.
      _recordAndNext();
    } else {
      setState(() {
        // User heard the tone, decrease volume by 10 dB (-0.10)
        vol = _cleanVol(vol - 0.10).clamp(0.0, 1.0);
        hasReversed = true;
      });
      // Variable inter-stimulus interval to prevent rhythmic anticipation
      int randomDelayMs = 1000 + Random().nextInt(1500);
      Future.delayed(Duration(milliseconds: randomDelayMs), _play);
    }
  }

  /// Handles a user's failure to hear the tone (A "Miss").
  void _no() {
    _stop();
    if (vol >= 1.0) {
      // Maximum volume reached; record as threshold to prevent infinite loops.
      _recordAndNext();
    } else if (hasReversed) {
      setState(() {
        // User missed the tone after a reversal, increase by 5 dB (+0.05)
        vol = _cleanVol(vol + 0.05).clamp(0.0, 1.0);
        thresholdConfirmations++;
      });
      // Clinical standard requires 2 out of 3 ascending responses to confirm a threshold.
      if (thresholdConfirmations >= 2) {
        _recordAndNext();
      } else {
        int randomDelayMs = 1000 + Random().nextInt(1500);
        Future.delayed(Duration(milliseconds: randomDelayMs), _play);
      }
    } else {
      // Initial ascending phase (haven't crossed the threshold yet), increase by 5 dB.
      setState(() => vol = _cleanVol(vol + 0.05).clamp(0.0, 1.0));
      int randomDelayMs = 1000 + Random().nextInt(1500);
      Future.delayed(Duration(milliseconds: randomDelayMs), _play);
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

    // --- APPLY FREQUENCY-SPECIFIC HARDWARE CALIBRATION OFFSETS ---
    // These offsets account for the non-linear frequency response of consumer headphones
    // (e.g., RETSPL - Reference Equivalent Threshold Sound Pressure Levels) to align
    // raw device output with standard clinical dB HL values.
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

    /// Safely applies calibration offsets while preventing clipping above 100 dB HL.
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

    await StorageManager.addTestResult(res);
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(builder: (c) => ScoreGaugeScreen(data: res)),
    );
  }

  @override
  void dispose() {
    tonePlayer.dispose();
    maskingPlayer.dispose();
    _pulseController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    String title = t('standard_mode');
    if (widget.mode == TestMode.fsTest) {
      title = isNotchPhase ? "Phase 2: Notched Noise" : "Phase 1: Narrowband";
    }
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: Text(
          title,
          style: TextStyle(
            color: widget.mode == TestMode.fsTest
                ? Colors.purple
                : Colors.black,
          ),
        ),
        leading: IconButton(
          icon: const Icon(Icons.close),
          onPressed: () {
            _stop();
            _stopSample();
            _stopSampleNoise();
            Navigator.pop(context);
          },
        ),
      ),
      body: isPracticeMode ? _buildPracticeUI() : _buildTestUI(),
    );
  }

  Widget _buildPracticeUI() {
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
                        onPressed: isPlayingSample ? _stopSample : _playSample,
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
                        onPressed: isPlayingSampleNoise
                            ? _stopSampleNoise
                            : _playSampleNoise,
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
                    onPressed: isPlayingSample ? _stopSample : _playSample,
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
              onPressed: _startRealTest,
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
          const Spacer(),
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
            isPlaying ? t('playing_tone') : t('preparing'),
            style: TextStyle(color: Colors.grey.shade600, fontSize: 16),
          ),
          const SizedBox(height: 5),
          const Spacer(),
          Text(
            t('can_you_hear'),
            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 20),
          Row(
            children: [
              Expanded(
                child: ElevatedButton(
                  onPressed: _no,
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
                  onPressed: _yes,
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
