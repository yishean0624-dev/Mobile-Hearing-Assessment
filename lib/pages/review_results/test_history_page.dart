import 'package:flutter/material.dart';
import 'package:mobile_hearing_app/core/utils/app_translations.dart';
import 'package:mobile_hearing_app/core/storage/storage_manager.dart';

import 'package:mobile_hearing_app/pages/review_results/assessment_score_page.dart';
import 'package:mobile_hearing_app/widgets/review_results/gauge_painter.dart';

class HistoryTab extends StatelessWidget {
  const HistoryTab({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(t('history')),
        automaticallyImplyLeading: false,
      ),
      body: globalTestHistory.isEmpty
          ? const Center(child: Text("No tests yet"))
          : ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: globalTestHistory.length,
              itemBuilder: (ctx, i) {
                final item = globalTestHistory[i];
                String type = item['type'] ?? 'standard';
                int safeScore = (item['score'] as num?)?.toInt() ?? 0;
                String safeDate = item['date'] ?? 'Unknown Date';
                return GestureDetector(
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => ScoreGaugeScreen(data: item),
                    ),
                  ),
                  child: Card(
                    margin: const EdgeInsets.only(bottom: 10),
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                      side: BorderSide(color: Colors.grey.shade200),
                    ),
                    color: Colors.white,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        vertical: 12.0,
                        horizontal: 16.0,
                      ),
                      child: Row(
                        children: [
                          SizedBox(
                            height: 40,
                            width: 40,
                            child: CustomPaint(
                              painter: GaugePainter(safeScore, small: true),
                            ),
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  safeDate,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 16,
                                  ),
                                ),
                                Text(
                                  "${type.toUpperCase()} - Score: $safeScore",
                                  style: TextStyle(color: Colors.grey[600]),
                                ),
                              ],
                            ),
                          ),
                          const Icon(
                            Icons.arrow_forward_ios,
                            size: 16,
                            color: Colors.grey,
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
    );
  }
}
