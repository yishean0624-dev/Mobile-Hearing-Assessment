import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:mobile_hearing_app/app/theme/app_theme.dart';
import 'package:mobile_hearing_app/core/utils/record_time.dart';
import 'package:mobile_hearing_app/data/participants/participant_repository.dart';
import 'package:mobile_hearing_app/data/storage/storage_manager.dart';
import 'package:mobile_hearing_app/logic/participants/participant_profile.dart';
import 'package:mobile_hearing_app/pages/results/assessment_score_page.dart';
import 'package:mobile_hearing_app/widgets/developer/calibration/calibration_widgets.dart';
import 'package:mobile_hearing_app/widgets/shared/clinical_dialog.dart';
import 'package:mobile_hearing_app/widgets/shared/clinical_ui_components.dart';

class DeveloperAssessmentHistoryPage extends StatefulWidget {
  const DeveloperAssessmentHistoryPage({super.key});

  @override
  State<DeveloperAssessmentHistoryPage> createState() =>
      _DeveloperAssessmentHistoryPageState();
}

class _DeveloperAssessmentHistoryPageState
    extends State<DeveloperAssessmentHistoryPage> {
  final _searchController = TextEditingController();
  Map<String, ParticipantProfile> _profiles = {};
  bool _busy = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadProfiles();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadProfiles() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final profiles = await ParticipantRepository(prefs).load();
      if (mounted) {
        setState(() => _profiles = {for (final p in profiles) p.id: p});
      }
    } catch (_) {
      /* Saved result snapshots remain available. */
    }
  }

  ParticipantProfile? _profileFor(Map<String, dynamic> result) {
    final snapshot = ParticipantProfile.fromResult(result);
    if (snapshot == null) return null;
    return _profiles[snapshot.id] ?? snapshot;
  }

  String _nameFor(Map<String, dynamic> result) =>
      _profileFor(result)?.name ?? 'Unassigned participant';

  String _typeLabel(Map<String, dynamic> result) =>
      result['type'] == 'fs_test' ? 'FS Test Battery' : 'Standard Audiometry';

  DateTime? _resultTime(Map<String, dynamic> r) =>
      DateTime.tryParse(r['completedAt']?.toString() ?? '') ??
      DateTime.tryParse(r['savedAt']?.toString() ?? '');

  String _formattedTime(Map<String, dynamic> r) {
    if (r['completedAt'] != null) {
      return recordTime(r['completedAt']);
    }
    final legacyDate = r['date']?.toString().trim();
    if (legacyDate != null && legacyDate.isNotEmpty) {
      return legacyDate;
    }
    if (r['savedAt'] != null) {
      return recordTime(r['savedAt']);
    }
    return 'Time not recorded';
  }

  List<Map<String, dynamic>> _sortedFilteredRecords() {
    final records = List<Map<String, dynamic>>.of(globalTestHistory)
      ..sort(
        (a, b) => (_resultTime(b)?.millisecondsSinceEpoch ?? 0).compareTo(
          _resultTime(a)?.millisecondsSinceEpoch ?? 0,
        ),
      );
    final query = _searchController.text.trim().toLowerCase();
    if (query.isEmpty) return records;
    return records.where((r) {
      final name = _nameFor(r).toLowerCase();
      final type = _typeLabel(r).toLowerCase();
      final time = _formattedTime(r).toLowerCase();
      return name.contains(query) ||
          type.contains(query) ||
          time.contains(query);
    }).toList();
  }

  Future<void> _confirmDelete(Map<String, dynamic> record) async {
    if (_busy) return;
    final name = _nameFor(record);
    final typeLabel = _typeLabel(record);
    final timeLabel = _formattedTime(record);

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => ClinicalDialog(
        centered: true,
        icon: Icons.delete_outline_rounded,
        tone: ClinicalDialogTone.danger,
        title: 'Delete assessment record?',
        subtitle:
            'Remove this $typeLabel record for $name ($timeLabel)? This cannot be undone. Saved participant profiles are not affected.',
        actions: [
          ClinicalDialogButton.secondary(
            context: dialogContext,
            label: 'Cancel',
            onPressed: () => Navigator.pop(dialogContext, false),
          ),
          ClinicalDialogButton.primary(
            context: dialogContext,
            label: 'Delete',
            tone: ClinicalDialogTone.danger,
            onPressed: () => Navigator.pop(dialogContext, true),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await StorageManager.deleteTestResult(record);
      if (mounted) {
        setState(() {});
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(
            const SnackBar(
              content: Text('Assessment record deleted.'),
              behavior: SnackBarBehavior.floating,
            ),
          );
      }
    } catch (_) {
      if (mounted) {
        setState(
          () => _error =
              'Unable to delete this assessment record. Please retry.',
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Widget _buildEmptyState(
    ThemeData theme,
    ColorScheme scheme,
    ClinicalPalette clinical,
    bool hasQuery,
  ) {
    return AccentCard(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 30),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 58,
            height: 58,
            decoration: BoxDecoration(
              color: clinical.standardModeContainer,
              borderRadius: BorderRadius.circular(18),
            ),
            child: Icon(
              hasQuery ? Icons.search_off_rounded : Icons.history_rounded,
              color: clinical.standardMode,
              size: 28,
            ),
          ),
          const SizedBox(height: 16),
          Text(
            hasQuery ? 'No matching assessments' : 'No saved assessments yet',
            textAlign: TextAlign.center,
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w800,
              color: scheme.onSurface,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            hasQuery
                ? 'Try searching by a different participant name, test type, or date.'
                : 'Completed Standard Audiometry and FS Test Battery records will appear here for developer inspection and deletion.',
            textAlign: TextAlign.center,
            style: theme.textTheme.bodySmall?.copyWith(
              color: scheme.onSurfaceVariant,
              height: 1.4,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRecordCard(
    ThemeData theme,
    ColorScheme scheme,
    ClinicalPalette clinical,
    Map<String, dynamic> record,
  ) {
    final isFs = record['type'] == 'fs_test';
    final profile = _profileFor(record);
    final name = _nameFor(record);
    final timeLabel = _formattedTime(record);
    final statusText = record['status']?.toString().trim();

    final accentGradient = isFs
        ? LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              clinical.fsMode,
              Color.lerp(clinical.fsMode, const Color(0xFF9D6FF3), 0.5)!,
            ],
          )
        : clinical.brandGradient;
    final iconBg = isFs
        ? clinical.fsModeContainer
        : clinical.standardModeContainer;
    final badgeFg = isFs
        ? clinical.onFsModeContainer
        : clinical.onStandardModeContainer;

    return AccentCard(
      accentGradient: accentGradient,
      padding: EdgeInsets.zero,
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          onTap: () => Navigator.push(
            context,
            MaterialPageRoute<void>(
              builder: (_) => ScoreGaugeScreen(data: record),
            ),
          ),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    InitialsAvatar(
                      name: profile?.name,
                      size: 42,
                      borderRadius: 13,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.titleSmall?.copyWith(
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            timeLabel,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: scheme.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 6),
                    Icon(
                      Icons.chevron_right_rounded,
                      color: scheme.onSurfaceVariant,
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Expanded(
                      child: Wrap(
                        spacing: 6,
                        runSpacing: 6,
                        children: [
                          StatusTag(
                            label: _typeLabel(record),
                            icon: isFs
                                ? Icons.analytics_outlined
                                : Icons.graphic_eq_rounded,
                            bg: iconBg,
                            fg: badgeFg,
                          ),
                          MetaTag(
                            icon: Icons.speed_rounded,
                            label: 'Score: ${record['score'] ?? 0}',
                          ),
                          if (statusText != null && statusText.isNotEmpty)
                            MetaTag(
                              icon: Icons.info_outline_rounded,
                              label: statusText,
                            ),
                        ],
                      ),
                    ),
                    IconButton(
                      tooltip: 'Delete record',
                      visualDensity: VisualDensity.compact,
                      onPressed: _busy ? null : () => _confirmDelete(record),
                      icon: Icon(
                        Icons.delete_outline_rounded,
                        size: 20,
                        color: scheme.error,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final clinical =
        theme.extension<ClinicalPalette>() ?? ClinicalPalette.light;
    final records = _sortedFilteredRecords();
    final hasQuery = _searchController.text.trim().isNotEmpty;

    return Scaffold(
      backgroundColor: scheme.surface,
      appBar: AppBar(
        leadingWidth: 64,
        leading: const CircleBackButton(),
        backgroundColor: Colors.transparent,
        elevation: 0,
        title: const Text(
          'Assessment History',
          style: TextStyle(fontWeight: FontWeight.w700),
        ),
      ),
      body: SafeArea(
        child: Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 520),
            child: ListView(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 36),
              children: [
                if (_error != null) ...[
                  CalibrationErrorBanner(message: _error!),
                  const SizedBox(height: 12),
                ],
                if (globalTestHistory.isNotEmpty) ...[
                  TextField(
                    controller: _searchController,
                    onChanged: (_) => setState(() {}),
                    decoration: InputDecoration(
                      hintText: 'Search participant, test type, or date',
                      prefixIcon: const Icon(Icons.search_rounded),
                      suffixIcon: hasQuery
                          ? IconButton(
                              tooltip: 'Clear search',
                              onPressed: () {
                                _searchController.clear();
                                setState(() {});
                              },
                              icon: const Icon(Icons.close_rounded),
                            )
                          : null,
                    ),
                  ),
                  const SizedBox(height: 16),
                ],
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    SectionHeader(
                      title: 'SAVED ASSESSMENTS',
                      accentColor: clinical.standardMode,
                    ),
                    StatusTag(
                      label:
                          '${records.length} ${records.length == 1 ? 'record' : 'records'}',
                      bg: clinical.standardModeContainer,
                      fg: clinical.onStandardModeContainer,
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                if (records.isEmpty)
                  _buildEmptyState(theme, scheme, clinical, hasQuery)
                else
                  for (final record in records) ...[
                    _buildRecordCard(theme, scheme, clinical, record),
                    const SizedBox(height: 10),
                  ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
