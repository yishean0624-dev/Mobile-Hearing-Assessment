import 'package:flutter/material.dart';
import 'package:mobile_hearing_app/core/utils/app_translations.dart';

import 'package:mobile_hearing_app/widgets/review_results/audiogram_painter.dart';
import 'package:mobile_hearing_app/widgets/review_results/participant_summary.dart';

class ClinicalAudiogramScreen extends StatelessWidget {
  final Map<String, dynamic> data;
  const ClinicalAudiogramScreen({super.key, required this.data});

  String _formatDb(double value) {
    int rawDb = (value * 100).round();
    int rounded = (rawDb / 5).round() * 5;
    return "$rounded";
  }

  @override
  Widget build(BuildContext context) {
    Map<String, dynamic> leftEarData = data['left'] ?? {};
    Map<String, dynamic> rightEarData = data['right'] ?? {};
    Map<String, dynamic> nbLeftData = data['nb_left'] ?? {};
    Map<String, dynamic> nbRightData = data['nb_right'] ?? {};

    List<int> testedFreqs = [];
    leftEarData.keys.forEach((k) {
      if (!testedFreqs.contains(int.parse(k))) testedFreqs.add(int.parse(k));
    });
    rightEarData.keys.forEach((k) {
      if (!testedFreqs.contains(int.parse(k))) testedFreqs.add(int.parse(k));
    });
    testedFreqs.sort();
    bool isFsTest = data['type'] == 'fs_test';

    return Scaffold(
      appBar: AppBar(
        title: Text(
          data['type'] == 'standard'
              ? t('audiometry_report')
              : "FS BATTERY REPORT",
        ),
      ),
      backgroundColor: Colors.white,
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            if (data['simulation'] == true)
              const Text('Simulation — example data. Not saved to history.'),
            ParticipantSummary(result: data),
            const Padding(
              padding: EdgeInsets.all(12),
              child: Text(
                'Research prototype. Values are relative software levels, not calibrated dB HL. Results are not clinically validated.',
                textAlign: TextAlign.center,
              ),
            ),
            const SizedBox(height: 20),
            Container(
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: Colors.grey.shade200),
              ),
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  Text(
                    isFsTest
                        ? "Frequency Selectivity Audiogram"
                        : "Audiogram Chart",
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 20),
                  Padding(
                    padding: const EdgeInsets.only(
                      left: 24,
                      bottom: 24,
                      right: 10,
                      top: 10,
                    ),
                    child: SizedBox(
                      height: 300,
                      width: double.infinity,
                      child: CustomPaint(
                        painter: AudiogramPainter(
                          leftEarData,
                          rightEarData,
                          nbLeftData,
                          nbRightData,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(Icons.close, color: Colors.indigo, size: 16),
                      const SizedBox(width: 4),
                      Text(t('left_ear')),
                      const SizedBox(width: 20),
                      const Icon(
                        Icons.circle_outlined,
                        color: Colors.red,
                        size: 16,
                      ),
                      const SizedBox(width: 4),
                      Text(t('right_ear')),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),
            if (isFsTest)
              _buildFSCard(
                nbLeftData,
                nbRightData,
                leftEarData,
                rightEarData,
                testedFreqs,
              )
            else
              _buildStandardTableCard(leftEarData, rightEarData, testedFreqs),
            const SizedBox(height: 30),
          ],
        ),
      ),
    );
  }

  Widget _buildFSCard(
    Map<String, dynamic> nbL,
    Map<String, dynamic> nbR,
    Map<String, dynamic> notchL,
    Map<String, dynamic> notchR,
    List<int> testedFreqs,
  ) {
    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(colors: [Colors.purple.shade50, Colors.white]),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.purple.shade200),
      ),
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.analytics, color: Colors.purple),
              SizedBox(width: 8),
              Text(
                "Frequency Selectivity (FS) Score",
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: Colors.purple,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.symmetric(vertical: 8),
            decoration: BoxDecoration(
              color: Colors.purple.shade100,
              borderRadius: BorderRadius.circular(8),
            ),
            child: const Row(
              children: [
                Expanded(
                  child: Text(
                    "Freq (Hz)",
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      color: Colors.purple,
                    ),
                  ),
                ),
                Expanded(
                  child: Text(
                    "Left FS",
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      color: Colors.indigo,
                    ),
                  ),
                ),
                Expanded(
                  child: Text(
                    "Right FS",
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      color: Colors.red,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          ...testedFreqs.map((freq) {
            String fStr = freq.toString();
            String leftFsStr = "-";
            if (notchL.containsKey(fStr) && nbL.containsKey(fStr)) {
              int nDb = (nbL[fStr] * 100).round();
              int notchDb = (notchL[fStr] * 100).round();
              int diff = (nDb - notchDb);
              // Round diff to nearest 5
              int roundedDiff = (diff / 5).round() * 5;
              leftFsStr = "$roundedDiff";
            }
            String rightFsStr = "-";
            if (notchR.containsKey(fStr) && nbR.containsKey(fStr)) {
              int nDb = (nbR[fStr] * 100).round();
              int notchDb = (notchR[fStr] * 100).round();
              int diff = (nDb - notchDb);
              int roundedDiff = (diff / 5).round() * 5;
              rightFsStr = "$roundedDiff";
            }
            return Padding(
              padding: const EdgeInsets.symmetric(vertical: 8.0),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      "$freq",
                      textAlign: TextAlign.center,
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                  ),
                  Expanded(
                    child: Text(
                      leftFsStr,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 16,
                        color: Colors.indigo,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  Expanded(
                    child: Text(
                      rightFsStr,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 16,
                        color: Colors.red,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ],
              ),
            );
          }),
        ],
      ),
    );
  }

  Widget _buildStandardTableCard(
    Map<String, dynamic> left,
    Map<String, dynamic> right,
    List<int> testedFreqs,
  ) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.blue.shade200),
      ),
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.list_alt, color: Colors.blue),
              SizedBox(width: 8),
              Text(
                "Frequency Breakdown",
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: Colors.blue,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.symmetric(vertical: 8),
            decoration: BoxDecoration(
              color: Colors.blue.shade50,
              borderRadius: BorderRadius.circular(8),
            ),
            child: const Row(
              children: [
                Expanded(
                  child: Text(
                    "Freq (Hz)",
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      color: Colors.blue,
                    ),
                  ),
                ),
                Expanded(
                  child: Text(
                    "Left (relative)",
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      color: Colors.indigo,
                    ),
                  ),
                ),
                Expanded(
                  child: Text(
                    "Right (relative)",
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      color: Colors.red,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          ...testedFreqs.map((freq) {
            String fStr = freq.toString();
            // Legacy relative software scale; no calibrated dB HL conversion.
            String lStr = left.containsKey(fStr)
                ? "${(left[fStr] * 100).toInt()} rel."
                : "-";
            String rStr = right.containsKey(fStr)
                ? "${(right[fStr] * 100).toInt()} rel."
                : "-";

            return Padding(
              padding: const EdgeInsets.symmetric(vertical: 8.0),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      "$freq",
                      textAlign: TextAlign.center,
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                  ),
                  Expanded(
                    child: Text(
                      lStr,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 16,
                        color: Colors.indigo,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  Expanded(
                    child: Text(
                      rStr,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 16,
                        color: Colors.red,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ],
              ),
            );
          }),
        ],
      ),
    );
  }
}
