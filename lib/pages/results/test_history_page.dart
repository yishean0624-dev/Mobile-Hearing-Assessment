import 'package:flutter/material.dart';
import 'package:mobile_hearing_app/services/storage/storage_manager.dart';
import 'package:mobile_hearing_app/services/utils/record_time.dart';
import 'package:mobile_hearing_app/logic/participants/participant_profile.dart';
import 'package:mobile_hearing_app/data/participants/participant_repository.dart';
import 'package:mobile_hearing_app/pages/results/assessment_score_page.dart';

class HistoryTab extends StatefulWidget {
  const HistoryTab({
    super.key,
    this.grouped = false,
    this.participantId,
    this.title,
  });
  final bool grouped;
  final String? participantId;
  final String? title;
  @override
  State<HistoryTab> createState() => _HistoryTabState();
}

class _HistoryTabState extends State<HistoryTab> {
  Map<String, ParticipantProfile> _profiles = {};
  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final profiles = await ParticipantRepository(StorageManager.prefs).load();
      if (mounted) {
        setState(() => _profiles = {for (final p in profiles) p.id: p});
      }
    } catch (_) {
      /* Saved result snapshots remain available. */
    }
  }

  @override
  Widget build(BuildContext context) {
    final groups = <String, List<Map<String, dynamic>>>{};
    for (final result in globalTestHistory) {
      final id = ParticipantProfile.fromResult(result)?.id ?? '';
      groups.putIfAbsent(id, () => []).add(result);
    }
    final entries = groups.entries.toList();
    final results = List<Map<String, dynamic>>.of(
      groups[widget.participantId ?? ''] ?? [],
    );
    DateTime? time(Map<String, dynamic> r) =>
        DateTime.tryParse(r['completedAt']?.toString() ?? '');
    results.sort(
      (a, b) => (time(b)?.millisecondsSinceEpoch ?? 0).compareTo(
        time(a)?.millisecondsSinceEpoch ?? 0,
      ),
    );
    return Scaffold(
      appBar: AppBar(
        title: Text(
          widget.title ?? (widget.grouped ? 'All test history' : 'History'),
        ),
      ),
      body: (widget.grouped ? entries.isEmpty : results.isEmpty)
          ? const Center(child: Text('No tests yet'))
          : ListView.separated(
              padding: const EdgeInsets.all(24),
              itemCount: widget.grouped ? entries.length : results.length,
              separatorBuilder: (_, _) => const SizedBox(height: 12),
              itemBuilder: (context, index) {
                if (widget.grouped) {
                  final group = entries[index];
                  final p =
                      _profiles[group.key] ??
                      ParticipantProfile.fromResult(group.value.first);
                  final name = p?.name ?? 'Unassigned records';
                  return Card(
                    child: ListTile(
                      leading: const Icon(Icons.person_outline),
                      title: Text(name),
                      subtitle: Text(
                        '${group.value.length} tests${p == null ? '' : ' · ${p.gender.label} · Age ${p.age}'}',
                      ),
                      trailing: const Icon(Icons.chevron_right),
                      onTap: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) =>
                              HistoryTab(participantId: group.key, title: name),
                        ),
                      ),
                    ),
                  );
                }
                final r = results[index];
                return Card(
                  child: ListTile(
                    leading: const Icon(Icons.assessment_outlined),
                    title: Text(
                      r['type'] == 'fs_test'
                          ? 'FS Test Battery'
                          : 'Standard Audiometry',
                    ),
                    subtitle: Text(
                      '${recordTime(r['completedAt'])}\n${r['completedAt'] == null ? '${r['date'] ?? ''}\n' : ''}Score: ${r['score'] ?? 0}',
                    ),
                    isThreeLine: true,
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => ScoreGaugeScreen(data: r),
                      ),
                    ),
                  ),
                );
              },
            ),
    );
  }
}
