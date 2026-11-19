import 'package:flutter/material.dart';
import 'package:mobile_hearing_app/services/utils/app_translations.dart';
import 'package:mobile_hearing_app/services/utils/record_time.dart';

import 'package:mobile_hearing_app/pages/results/assessment_report_page.dart';
import 'package:mobile_hearing_app/widgets/results/participant_summary.dart';
import 'package:mobile_hearing_app/widgets/results/gauge_painter.dart';

class ScoreGaugeScreen extends StatelessWidget {
  final Map<String, dynamic> data;
  const ScoreGaugeScreen({super.key, required this.data});

  @override
  Widget build(BuildContext context) {
    int score = data['score'] ?? 0;
    bool isFsTest = data['type'] == 'fs_test';
    String status = data['status'] ?? "Completed";

    if (status == "Completed" && !isFsTest) {
      status = "Good Hearing";
    }

    return Scaffold(
      appBar: AppBar(
        title: Text(
          isFsTest ? "FS ASSESSMENT" : t('score').toUpperCase(),
          style: TextStyle(
            fontSize: 16,
            color: isFsTest ? Colors.purple : Colors.blue,
            fontWeight: FontWeight.bold,
          ),
        ),
        automaticallyImplyLeading: false,
        actions: [
          TextButton(
            onPressed: () => Navigator.popUntil(
              context,
              (route) => route.isFirst || route.settings.name == '/home',
            ),
            child: Text(t('exit'), style: const TextStyle(color: Colors.grey)),
          ),
        ],
      ),
      backgroundColor: Colors.white,
      body: SingleChildScrollView(
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              if (data['simulation'] == true)
                const Text('Simulation — example data. Not saved to history.'),
              const SizedBox(height: 20),
              const Text(
                'Research prototype. Uncalibrated output; this score is not a diagnosis.',
                textAlign: TextAlign.center,
              ),
              ParticipantSummary(result: data),
              Text('Completed: ${recordTime(data['completedAt'])}'),
              // Dynamic UI: Gauge for Standard, Icon for FS
              if (!isFsTest) ...[
                SizedBox(
                  height: 180,
                  width: 300,
                  child: CustomPaint(
                    painter: GaugePainter(score, small: false),
                  ),
                ),
                Text(
                  "$score",
                  style: const TextStyle(
                    fontSize: 80,
                    fontWeight: FontWeight.bold,
                    color: Colors.black,
                  ),
                ),
                Text(
                  "Prototype category: $status.",
                  style: const TextStyle(fontSize: 20, color: Colors.blue),
                  textAlign: TextAlign.center,
                ),
              ] else ...[
                const Icon(Icons.analytics, size: 120, color: Colors.purple),
                const SizedBox(height: 20),
                const Text(
                  "FS Battery Complete",
                  style: TextStyle(
                    fontSize: 26,
                    fontWeight: FontWeight.bold,
                    color: Colors.purple,
                  ),
                ),
                const SizedBox(height: 10),
                const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 20),
                  child: Text(
                    "The two-phase research test is complete. View the assessment report to compare recorded levels.",
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 16, color: Colors.grey),
                  ),
                ),
              ],
              const SizedBox(height: 40),
              OutlinedButton.icon(
                onPressed: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => ClinicalAudiogramScreen(data: data),
                  ),
                ),
                icon: const Icon(Icons.show_chart),
                label: const Text('View Assessment Report'),
                style: OutlinedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 20,
                    vertical: 12,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(20),
                  ),
                ),
              ),
              if (!isFsTest) ...[
                const SizedBox(height: 30),
                const Divider(),
                const SizedBox(height: 20),
                Text(
                  t('what_score_mean'),
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 15),
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.grey.shade50,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Column(
                    children: [
                      _buildLegendItem(
                        Colors.blue,
                        t('good_hearing'),
                        "80 - 100",
                      ),
                      _buildLegendItem(Colors.green, t('mild'), "65 - 79"),
                      _buildLegendItem(Colors.orange, t('moderate'), "50 - 64"),
                      _buildLegendItem(Colors.red, t('severe'), "< 50"),
                    ],
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildLegendItem(Color c, String t, String r) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            children: [
              Container(
                width: 12,
                height: 12,
                decoration: BoxDecoration(color: c, shape: BoxShape.circle),
              ),
              const SizedBox(width: 12),
              Text(t, style: const TextStyle(fontWeight: FontWeight.w500)),
            ],
          ),
          Text(
            r,
            style: TextStyle(
              color: Colors.grey.shade600,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }
}
