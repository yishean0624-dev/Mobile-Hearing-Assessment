import 'package:mobile_hearing_app/logic/assessment_shared/assessment_score.dart';
import 'package:flutter/material.dart';
import 'package:mobile_hearing_app/app/theme/app_theme.dart';
import 'package:mobile_hearing_app/data/participants/participant_repository.dart';
import 'package:mobile_hearing_app/logic/participants/participant_profile.dart';
import 'package:mobile_hearing_app/pages/results/assessment_score_page.dart';
import 'package:mobile_hearing_app/data/storage/storage_manager.dart';
import 'package:mobile_hearing_app/core/utils/record_time.dart';
import 'package:mobile_hearing_app/widgets/shared/clinical_ui_components.dart';

class HistoryTab extends StatefulWidget {
  const HistoryTab({
    super.key,
    this.grouped = false,
    this.participantId,
    this.title,
    this.initialType,
    this.initialDay,
  });

  final bool grouped;
  final String? participantId;
  final String? title;
  final String? initialType;
  final DateTime? initialDay;

  @override
  State<HistoryTab> createState() => _HistoryTabState();
}

class _HistoryTabState extends State<HistoryTab> {
  Map<String, ParticipantProfile> _profiles = {};
  String _query = '';
  String? _type;
  DateTime? _day;
  final _search = TextEditingController();

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  Future<void> _selectDate() async {
    final today = DateTime.now();
    final selected = await showDatePicker(
      context: context,
      initialDate: _day ?? today,
      firstDate: DateTime(1970),
      lastDate: today,
    );
    if (mounted && selected != null) setState(() => _day = selected);
  }

  bool _matches(Map<String, dynamic> result) {
    if (_type != null && result['type'] != _type) return false;
    if (_day == null) return true;
    final time = _resultTime(result)?.toLocal();
    return time != null && DateUtils.isSameDay(_day, time);
  }

  @override
  void initState() {
    super.initState();
    _type = widget.initialType;
    _day = widget.initialDay;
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

  DateTime? _resultTime(Map<String, dynamic> r) =>
      DateTime.tryParse(r['completedAt']?.toString() ?? '') ??
      DateTime.tryParse(r['savedAt']?.toString() ?? '');

  int _compareResultsDesc(Map<String, dynamic> a, Map<String, dynamic> b) =>
      (_resultTime(b)?.millisecondsSinceEpoch ?? 0).compareTo(
        _resultTime(a)?.millisecondsSinceEpoch ?? 0,
      );

  String _formattedResultTime(Map<String, dynamic> r) {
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

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final palette = theme.extension<ClinicalPalette>() ?? ClinicalPalette.light;
    final canPop = Navigator.canPop(context);

    final activeId = widget.participantId;
    ParticipantProfile? participant = _profiles[activeId];
    final groups = <String, List<Map<String, dynamic>>>{};
    for (final result in globalTestHistory) {
      final snapshot = ParticipantProfile.fromResult(result);
      final id = snapshot?.id ?? '';
      if (!widget.grouped && id != activeId) continue;
      if (!widget.grouped) participant ??= snapshot;
      if (!_matches(result)) continue;
      groups.putIfAbsent(id, () => []).add(result);
    }

    if (_query.isNotEmpty && widget.grouped) {
      groups.removeWhere((id, records) {
        final profile =
            _profiles[id] ?? ParticipantProfile.fromResult(records.first);
        final name = profile?.name ?? 'Unassigned records';
        return !'$name $id'.toLowerCase().contains(_query);
      });
    }
    for (final records in groups.values) {
      records.sort(_compareResultsDesc);
    }
    final entries = groups.entries.toList()
      ..sort((a, b) => _compareResultsDesc(a.value.first, b.value.first));
    final results = groups[activeId ?? ''] ?? const <Map<String, dynamic>>[];

    final isEmpty = widget.grouped ? entries.isEmpty : results.isEmpty;
    final pageTitle =
        widget.title ?? (widget.grouped ? 'All test history' : 'History');
    final filtered = _type != null || _day != null || _query.isNotEmpty;

    return Scaffold(
      backgroundColor: scheme.surface,
      appBar: AppBar(
        automaticallyImplyLeading: false,
        leadingWidth: canPop ? 64 : null,
        leading: canPop
            ? CircleBackButton(
                tooltip: MaterialLocalizations.of(context).backButtonTooltip,
              )
            : null,
        title: Text(
          pageTitle,
          style: const TextStyle(fontWeight: FontWeight.w700),
        ),
        actions: [
          PopupMenuButton<String>(
            tooltip: 'Filter assessments',
            icon: Icon(filtered ? Icons.filter_alt : Icons.filter_alt_outlined),
            onSelected: (value) {
              if (value == 'date') {
                _selectDate();
              } else {
                setState(() => _type = value == 'all' ? null : value);
              }
            },
            itemBuilder: (_) => const [
              PopupMenuItem(value: 'all', child: Text('All assessments')),
              PopupMenuItem(
                value: 'standard',
                child: Text('Standard Audiometry'),
              ),
              PopupMenuItem(value: 'fs_test', child: Text('FS Test Battery')),
              PopupMenuDivider(),
              PopupMenuItem(value: 'date', child: Text('Choose date')),
            ],
          ),
        ],
        backgroundColor: Colors.transparent,
        elevation: 0,
      ),
      body: SafeArea(
        child: Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 480),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 6, 20, 8),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (widget.grouped)
                        TextField(
                          controller: _search,
                          onChanged: (value) => setState(
                            () => _query = value.trim().toLowerCase(),
                          ),
                          decoration: InputDecoration(
                            labelText: 'Search participants',
                            prefixIcon: const Icon(Icons.search_rounded),
                            suffixIcon: _search.text.isEmpty
                                ? null
                                : IconButton(
                                    icon: const Icon(Icons.close_rounded),
                                    tooltip: 'Clear search',
                                    onPressed: () => setState(() {
                                      _search.clear();
                                      _query = '';
                                    }),
                                  ),
                          ),
                        )
                      else if (participant != null)
                        Text(
                          widget.title == null
                              ? '${participant.name} · ${participant.shortId}'
                              : participant.shortId,
                          style: theme.textTheme.titleSmall?.copyWith(
                            color: scheme.onSurfaceVariant,
                          ),
                        ),
                      if (_day != null || _type != null)
                        Wrap(
                          spacing: 8,
                          children: [
                            if (_type != null)
                              InputChip(
                                label: Text(
                                  _type == 'standard'
                                      ? 'Standard Audiometry'
                                      : 'FS Test Battery',
                                ),
                                onDeleted: () => setState(() => _type = null),
                              ),
                            if (_day != null)
                              InputChip(
                                label: Text(
                                  MaterialLocalizations.of(context)
                                      .formatMediumDate(_day!),
                                ),
                                onDeleted: () => setState(() => _day = null),
                              ),
                          ],
                        ),
                    ],
                  ),
                ),
                Expanded(
                  child: isEmpty
                      ? Center(
                          child: SingleChildScrollView(
                            child: _EmptyHistoryView(
                              filtered
                                  ? 'No matching assessments'
                                  : widget.grouped
                                  ? 'No assessments yet'
                                  : 'No assessments for this participant yet',
                            ),
                          ),
                        )
                      : ListView.separated(
                          padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
                          itemCount:
                              (widget.grouped
                                  ? entries.length
                                  : results.length) +
                              1,
                          separatorBuilder: (_, index) =>
                              SizedBox(height: index == 0 ? 12 : 14),
                          itemBuilder: (context, index) {
                            if (index == 0) {
                              final count = widget.grouped
                                  ? entries.length
                                  : results.length;
                              final unit = widget.grouped
                                  ? (count == 1
                                        ? 'participant'
                                        : 'participants')
                                  : (count == 1 ? 'test' : 'tests');
                              return SectionHeader(
                                title: widget.grouped
                                    ? 'PARTICIPANTS'
                                    : 'TEST RECORDS',
                                accentColor: palette.standardMode,
                                trailing: StatusTag(
                                  label: '$count $unit',
                                  bg: palette.standardModeContainer,
                                  fg: palette.onStandardModeContainer,
                                ),
                              );
                            }

                            if (widget.grouped) {
                              final group = entries[index - 1];
                              final p =
                                  _profiles[group.key] ??
                                  ParticipantProfile.fromResult(
                                    group.value.first,
                                  );
                              final name = p?.name ?? 'Unassigned records';
                              final latest = _formattedResultTime(
                                group.value.first,
                              );

                              return _ParticipantHistoryCard(
                                name: name,
                                participant: p,
                                testCount: group.value.length,
                                latestLabel: latest,
                                onTap: () => Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (_) => HistoryTab(
                                      participantId: group.key,
                                      title: name,
                                      initialType: _type,
                                      initialDay: _day,
                                    ),
                                  ),
                                ),
                              );
                            }

                            final r = results[index - 1];
                            return _TestRecordCard(
                              result: r,
                              timeLabel: _formattedResultTime(r),
                              onTap: () => Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) => ScoreGaugeScreen(data: r),
                                ),
                              ),
                            );
                          },
                        ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _EmptyHistoryView extends StatelessWidget {
  const _EmptyHistoryView(this.message);
  final String message;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final palette = theme.extension<ClinicalPalette>() ?? ClinicalPalette.light;

    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 24, 20, 28),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          AccentCard(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 64,
                  height: 64,
                  decoration: BoxDecoration(
                    color: palette.standardModeContainer,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(
                      color: palette.standardMode.withValues(alpha: 0.18),
                    ),
                  ),
                  child: Icon(
                    Icons.history_rounded,
                    size: 30,
                    color: palette.standardMode,
                  ),
                ),
                const SizedBox(height: 18),
                Text(
                  message,
                  textAlign: TextAlign.center,
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w800,
                    color: scheme.onSurface,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ParticipantHistoryCard extends StatelessWidget {
  const _ParticipantHistoryCard({
    required this.name,
    required this.participant,
    required this.testCount,
    required this.latestLabel,
    required this.onTap,
  });

  final String name;
  final ParticipantProfile? participant;
  final int testCount;
  final String? latestLabel;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final palette = theme.extension<ClinicalPalette>() ?? ClinicalPalette.light;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(22),
        onTap: onTap,
        child: AccentCard(
          accentGradient: participant != null ? palette.brandGradient : null,
          padding: const EdgeInsets.all(18),
          child: Row(
            children: [
              InitialsAvatar(
                name: participant?.name,
                size: 50,
                borderRadius: 15,
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      name,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.titleMedium?.copyWith(
                        color: scheme.onSurface,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.2,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: [
                        MetaTag(
                          icon: Icons.assessment_outlined,
                          label:
                              '$testCount ${testCount == 1 ? 'test' : 'tests'}',
                        ),
                        if (participant != null) ...[
                          MetaTag(
                            icon: Icons.badge_outlined,
                            label: participant!.shortId,
                          ),
                          MetaTag(
                            icon: Icons.person_outline_rounded,
                            label: participant!.gender.label,
                          ),
                          MetaTag(
                            icon: Icons.cake_outlined,
                            label: 'Age ${participant!.age}',
                          ),
                        ],
                      ],
                    ),
                    if (latestLabel != null) ...[
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          Icon(
                            Icons.schedule_rounded,
                            size: 13,
                            color: scheme.onSurfaceVariant,
                          ),
                          const SizedBox(width: 5),
                          Expanded(
                            child: Text(
                              'Latest: $latestLabel',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: scheme.onSurfaceVariant,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(width: 10),
              _TrailingArrow(color: scheme.onSurface),
            ],
          ),
        ),
      ),
    );
  }
}

class _TestRecordCard extends StatelessWidget {
  const _TestRecordCard({
    required this.result,
    required this.timeLabel,
    required this.onTap,
  });

  final Map<String, dynamic> result;
  final String timeLabel;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final palette = theme.extension<ClinicalPalette>() ?? ClinicalPalette.light;
    final isFs = result['type'] == 'fs_test';
    final statusText = isFs ? result['status']?.toString().trim() : null;

    final accentGradient = isFs
        ? LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              palette.fsMode,
              Color.lerp(palette.fsMode, const Color(0xFF9D6FF3), 0.5)!,
            ],
          )
        : palette.brandGradient;

    final iconBg = isFs
        ? palette.fsModeContainer
        : palette.standardModeContainer;
    final iconColor = isFs ? palette.fsMode : palette.standardMode;
    final badgeFg = isFs
        ? palette.onFsModeContainer
        : palette.onStandardModeContainer;

    return LayoutBuilder(
      builder: (context, constraints) {
        // Drop the duplicate icon before it crowds the score and assessment name.
        const chromeWidth = 43 + 64 + 44; // Card insets, leading icon, arrow.
        final showIcon =
            constraints.maxWidth - chromeWidth >=
            MediaQuery.textScalerOf(context).scale(160);
        return Material(
          color: Colors.transparent,
          child: InkWell(
            borderRadius: BorderRadius.circular(22),
            onTap: onTap,
            child: AccentCard(
              accentGradient: accentGradient,
              padding: const EdgeInsets.all(18),
              child: Row(
                children: [
                  if (showIcon) ...[
                    Container(
                      width: 50,
                      height: 50,
                      decoration: BoxDecoration(
                        color: iconBg,
                        borderRadius: BorderRadius.circular(15),
                        border: Border.all(
                          color: iconColor.withValues(alpha: 0.16),
                        ),
                      ),
                      child: Icon(
                        isFs
                            ? Icons.analytics_outlined
                            : Icons.graphic_eq_rounded,
                        color: iconColor,
                        size: 24,
                      ),
                    ),
                    const SizedBox(width: 14),
                  ],
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        StatusTag(
                          allowWrap: true,
                          label: isFs
                              ? 'FS Test Battery'
                              : 'Standard Audiometry',
                          bg: iconBg,
                          fg: badgeFg,
                          icon: isFs
                              ? Icons.analytics_outlined
                              : Icons.graphic_eq_rounded,
                        ),
                        const SizedBox(height: 8),
                        Text(
                          timeLabel,
                          style: theme.textTheme.titleSmall?.copyWith(
                            color: scheme.onSurface,
                            fontWeight: FontWeight.w800,
                            letterSpacing: -0.1,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Wrap(
                          spacing: 6,
                          runSpacing: 6,
                          children: [
                            MetaTag(
                              icon: Icons.speed_rounded,
                              label: assessmentScoreLabel(result),
                              allowWrap: true,
                            ),
                            if (statusText != null && statusText.isNotEmpty)
                              MetaTag(
                                icon: Icons.info_outline_rounded,
                                label: statusText,
                              ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 10),
                  _TrailingArrow(color: scheme.onSurface),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class _TrailingArrow extends StatelessWidget {
  const _TrailingArrow({required this.color});

  final Color color;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return Container(
      width: 34,
      height: 34,
      decoration: BoxDecoration(
        color: scheme.surfaceContainerLow,
        shape: BoxShape.circle,
        border: Border.all(color: scheme.outlineVariant.withValues(alpha: 0.6)),
      ),
      child: Icon(Icons.arrow_forward_rounded, color: color, size: 17),
    );
  }
}
