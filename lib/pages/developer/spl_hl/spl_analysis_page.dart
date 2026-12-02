import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:mobile_hearing_app/app/theme/app_theme.dart';
import 'package:mobile_hearing_app/core/utils/record_time.dart';
import 'package:mobile_hearing_app/data/calibration/calibration_history_storage.dart';
import 'package:mobile_hearing_app/data/spl_hl/spl_participant_repository.dart';
import 'package:mobile_hearing_app/data/spl_hl/spl_test_storage.dart';
import 'package:mobile_hearing_app/logic/calibration/calibration_run.dart';
import 'package:mobile_hearing_app/logic/spl_hl/spl_test.dart';
import 'package:mobile_hearing_app/logic/spl_hl/spl_threshold.dart';
import 'package:mobile_hearing_app/logic/participants/participant_profile.dart';
import 'package:mobile_hearing_app/pages/developer/spl_hl/spl_test_setup_page.dart';
import 'package:mobile_hearing_app/widgets/developer/calibration/calibration_widgets.dart';
import 'package:mobile_hearing_app/widgets/developer/spl_hl/spl_test_widgets.dart';
import 'package:mobile_hearing_app/widgets/shared/clinical_dialog.dart';
import 'package:mobile_hearing_app/widgets/shared/clinical_dropdown.dart';
import 'package:mobile_hearing_app/widgets/shared/clinical_ui_components.dart';

class SplAnalysisPage extends StatefulWidget {
  const SplAnalysisPage({super.key});

  @override
  State<SplAnalysisPage> createState() => _SplAnalysisPageState();
}

class _SplAnalysisPageState extends State<SplAnalysisPage> {
  List<SplTest>? _tests;
  Map<String, ParticipantProfile> _profiles = {};
  String? _dataset, _error;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  ParticipantProfile? _profileFor(SplTest test) =>
      _profiles[test.participantId] ?? test.participant;

  String _nameFor(SplTest test) =>
      _profileFor(test)?.name ?? test.participantName;

  Future<void> _load() async {
    try {
      final tests = await SplTestStorage.load();
      tests.sort((a, b) => b.id.compareTo(a.id));
      Map<String, ParticipantProfile> profileMap = {};
      try {
        final prefs = await SharedPreferences.getInstance();
        final loadedProfiles = await SplParticipantRepository(prefs).load();
        profileMap = {for (final p in loadedProfiles) p.id: p};
      } catch (_) {
        /* Saved participant snapshots and IDs remain available. */
      }
      String? defaultDataset;
      try {
        final history = await CalibrationHistoryStorage.load();
        final run = history.runs[history.defaultId];
        if (run != null) {
          final configuration = SplTest(
            participantId: 'analysis',
            calibration: run,
          ).configurationId;
          defaultDataset = tests
              .where((test) => test.configurationId == configuration)
              .firstOrNull
              ?.datasetId;
        }
      } catch (_) {
        /* Historical analysis does not require a current default. */
      }
      final datasets = tests.map((t) => t.datasetId).toSet();
      final selected = datasets.contains(_dataset)
          ? _dataset
          : datasets.contains(defaultDataset)
          ? defaultDataset
          : tests.firstOrNull?.datasetId;
      if (mounted) {
        setState(() {
          _tests = tests;
          _profiles = profileMap;
          _dataset = selected;
          _error = null;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(
          () => _error =
              'SPL–HL history could not load. Retry before continuing.',
        );
      }
    }
  }

  void _calculation(SplPoint point, List<SplTest> participants) {
    final average = SplAverage(point, participants);
    final included = average.included;
    final excluded = participants.where((t) => !included.contains(t)).toList();

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      builder: (context) {
        final theme = Theme.of(context);
        final scheme = theme.colorScheme;
        final clinical =
            theme.extension<ClinicalPalette>() ?? ClinicalPalette.light;

        return SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      '${point.ear} Ear · ${point.frequency} Hz',
                      style: theme.textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  StatusTag(
                    label: 'n = ${included.length}',
                    bg: clinical.standardModeContainer,
                    fg: clinical.onStandardModeContainer,
                  ),
                ],
              ),
              const SizedBox(height: 16),

              if (included.isEmpty)
                const SplInfoNote(
                  message: 'No exact thresholds are available to average.',
                )
              else ...[
                AccentCard(
                  accentGradient: clinical.brandGradient,
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Average: ${average.mean!.toStringAsFixed(1)} dB SPL',
                        style: theme.textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.w800,
                          color: clinical.standardMode,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'Sum: ${average.sum.toStringAsFixed(1)} · Count: ${included.length}',
                        style: theme.textTheme.bodyMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                          color: scheme.onSurface,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        '(${included.map((t) => t.readings[point.key]!.spl.toStringAsFixed(1)).join(' + ')}) ÷ ${included.length}',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: scheme.onSurfaceVariant,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 18),
                SectionHeader(
                  title: 'INCLUDED PARTICIPANTS',
                  accentColor: clinical.standardMode,
                ),
                const SizedBox(height: 8),
                for (final test in included) ...[
                  _ParticipantValueRow(
                    name: _nameFor(test),
                    profile: _profileFor(test),
                    value: test.readings[point.key]!.label,
                  ),
                  const SizedBox(height: 6),
                ],
              ],

              if (excluded.isNotEmpty) ...[
                const SizedBox(height: 14),
                SectionHeader(
                  title: 'EXCLUDED FROM CALCULATION',
                  accentColor: scheme.onSurfaceVariant,
                ),
                const SizedBox(height: 8),
                for (final test in excluded) ...[
                  _ParticipantValueRow(
                    name: _nameFor(test),
                    profile: _profileFor(test),
                    value: test.readings[point.key]!.label,
                    muted: true,
                  ),
                  const SizedBox(height: 6),
                ],
              ],

              const SizedBox(height: 14),
              const SplInfoNote(
                message: 'Only the latest completed test per participant in this calibration dataset is used. Incomplete tests and earlier repeat visits are not counted. Range limits are not exact thresholds.',
              ),
            ],
          ),
        );
      },
    );
  }

  Future<void> _confirmDeleteTest(SplTest test) async {
    if (_busy) return;
    final displayName = _nameFor(test);
    final recordedAt = recordTime(test.id);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => ClinicalDialog(
        centered: true,
        icon: Icons.delete_outline_rounded,
        tone: ClinicalDialogTone.danger,
        title: 'Delete SPL–HL record?',
        subtitle:
            'Remove the SPL–HL record for $displayName ($recordedAt)? Dataset averages will update immediately. Participant profiles and calibration runs are not affected.',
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
      await SplTestStorage.delete(test.id);
      await _load();
      if (mounted) {
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(
            const SnackBar(
              content: Text('SPL–HL record deleted.'),
              behavior: SnackBarBehavior.floating,
            ),
          );
      }
    } catch (_) {
      if (mounted) {
        setState(
          () => _error =
              'Unable to delete this SPL–HL record. Please retry.',
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _details(SplTest test) async {
    final profile = _profileFor(test);
    final displayName = _nameFor(test);

    final action = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      builder: (context) {
        final theme = Theme.of(context);
        final scheme = theme.colorScheme;
        final clinical =
            theme.extension<ClinicalPalette>() ?? ClinicalPalette.light;
        final calName = test.calibration.name.isEmpty
            ? 'Unnamed run'
            : test.calibration.name;

        return SizedBox(
          height: MediaQuery.sizeOf(context).height * 0.84,
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 28),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    InitialsAvatar(name: displayName, size: 48),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            displayName,
                            style: theme.textTheme.titleLarge?.copyWith(
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            recordTime(test.id),
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: scheme.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    StatusTag(
                      label:
                          '${test.readings.length}/18 results · ${test.complete ? 'Completed' : 'Incomplete'}',
                      icon: test.complete
                          ? Icons.check_circle_rounded
                          : Icons.pending_outlined,
                      bg: test.complete
                          ? clinical.standardModeContainer
                          : scheme.surfaceContainerLow,
                      fg: test.complete
                          ? clinical.onStandardModeContainer
                          : scheme.onSurfaceVariant,
                    ),
                    if (profile != null) ...[
                      StatusTag(
                        label: profile.gender.label,
                        bg: scheme.secondaryContainer,
                        fg: scheme.onSecondaryContainer,
                      ),
                      StatusTag(
                        label: 'Age ${profile.age}',
                        bg: scheme.surfaceContainerLow,
                        fg: scheme.onSurfaceVariant,
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 18),

                SectionHeader(
                  title: 'CALIBRATION SNAPSHOT',
                  accentColor: clinical.standardMode,
                ),
                const SizedBox(height: 8),
                AccentCard(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Calibration: $calName',
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Calibration recorded: ${recordTime(test.calibration.createdAt)}',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                      const SizedBox(height: 10),
                      Wrap(
                        spacing: 6,
                        runSpacing: 6,
                        children: [
                          MetaTag(
                            icon: Icons.smartphone_rounded,
                            label:
                                test.calibration.equipment['Phone model'] ??
                                'Unknown phone',
                          ),
                          MetaTag(
                            icon: Icons.headphones_rounded,
                            label:
                                test
                                    .calibration
                                    .equipment['Headphones and connection'] ??
                                'Unknown headphones',
                          ),
                          MetaTag(
                            icon: Icons.lock_outline_rounded,
                            label:
                                'Volume ${splFormatVolumePercent(test.calibration.mediaVolume)}',
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 18),

                SectionHeader(
                  title: 'THRESHOLD RESULTS',
                  accentColor: clinical.standardMode,
                ),
                const SizedBox(height: 8),
                SplReadingsTable(test: test),
                const SizedBox(height: 18),

                if (!test.complete &&
                    test.mappingVersion == SplLevelMap.version) ...[
                  GradientActionButton(
                    enabled: true,
                    label: 'Resume test',
                    icon: Icons.play_arrow_rounded,
                    onPressed: () => Navigator.pop(context, 'resume'),
                  ),
                  const SizedBox(height: 10),
                ],
                OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    foregroundColor: scheme.error,
                    side: BorderSide(
                      color: scheme.error.withValues(alpha: 0.45),
                    ),
                    padding: const EdgeInsets.symmetric(vertical: 13),
                  ),
                  onPressed: () => Navigator.pop(context, 'delete'),
                  icon: const Icon(Icons.delete_outline_rounded, size: 18),
                  label: const Text('Delete record'),
                ),
              ],
            ),
          ),
        );
      },
    );

    if (!mounted) return;
    if (action == 'resume') {
      await Navigator.push(
        context,
        MaterialPageRoute<void>(builder: (_) => SplTestSetupPage(resume: test)),
      );
      await _load();
    } else if (action == 'delete') {
      await _confirmDeleteTest(test);
    }
  }

  Widget _buildEmptyState(
    ThemeData theme,
    ColorScheme scheme,
    ClinicalPalette clinical,
  ) {
    return AccentCard(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 30),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 62,
            height: 62,
            decoration: BoxDecoration(
              color: clinical.standardModeContainer,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(
                color: clinical.standardMode.withValues(alpha: 0.18),
              ),
            ),
            child: Icon(
              Icons.analytics_outlined,
              size: 30,
              color: clinical.standardMode,
            ),
          ),
          const SizedBox(height: 16),
          Text(
            'No SPL–HL results yet',
            textAlign: TextAlign.center,
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w800,
              color: scheme.onSurface,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Start an SPL–HL Test to collect participant thresholds and compute preliminary per-frequency averages.',
            textAlign: TextAlign.center,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: scheme.onSurfaceVariant,
              height: 1.4,
            ),
          ),
          const SizedBox(height: 20),
          GradientActionButton(
            enabled: true,
            label: 'Start SPL–HL Test',
            icon: Icons.hearing_outlined,
            onPressed: () async {
              await Navigator.push(
                context,
                MaterialPageRoute<void>(
                  builder: (_) => const SplTestSetupPage(),
                ),
              );
              if (mounted) await _load();
            },
          ),
        ],
      ),
    );
  }

  Widget _buildAveragesTable(
    ThemeData theme,
    ColorScheme scheme,
    ClinicalPalette clinical,
    List<SplTest> participants,
  ) {
    Widget averageCell(SplPoint point) {
      final average = SplAverage(point, participants);
      final hasMean = average.mean != null;
      return InkWell(
        onTap: () => _calculation(point, participants),
        borderRadius: BorderRadius.circular(10),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      hasMean
                          ? '${average.mean!.toStringAsFixed(1)} dB SPL'
                          : '—',
                      style: theme.textTheme.bodySmall?.copyWith(
                        fontWeight: hasMean ? FontWeight.w800 : FontWeight.w600,
                        color: hasMean
                            ? scheme.onSurface
                            : scheme.onSurfaceVariant,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                    const SizedBox(height: 1),
                    Text(
                      'n = ${average.included.length}',
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: scheme.onSurfaceVariant,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                  ],
                ),
              ),
              Icon(
                Icons.chevron_right_rounded,
                size: 16,
                color: scheme.onSurfaceVariant.withValues(alpha: 0.65),
              ),
            ],
          ),
        ),
      );
    }

    return AccentCard(
      padding: EdgeInsets.zero,
      child: Column(
        children: [
          Container(
            color: scheme.surfaceContainerLow,
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            child: Row(
              children: [
                SizedBox(
                  width: 54,
                  child: Text(
                    'Hz',
                    style: theme.textTheme.labelSmall?.copyWith(
                      fontWeight: FontWeight.w800,
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                ),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 6),
                    child: Text(
                      'Left Ear',
                      style: theme.textTheme.labelSmall?.copyWith(
                        fontWeight: FontWeight.w800,
                        color: clinical.standardMode,
                      ),
                    ),
                  ),
                ),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 6),
                    child: Text(
                      'Right Ear',
                      style: theme.textTheme.labelSmall?.copyWith(
                        fontWeight: FontWeight.w800,
                        color: clinical.standardMode,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          for (final frequency in CalibrationRun.frequencies) ...[
            Divider(
              height: 1,
              color: scheme.outlineVariant.withValues(alpha: 0.45),
            ),
            Material(
              type: MaterialType.transparency,
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 4,
                ),
                child: Row(
                  children: [
                    SizedBox(
                      width: 54,
                      child: Text(
                        '$frequency',
                        style: theme.textTheme.labelMedium?.copyWith(
                          fontWeight: FontWeight.w800,
                          color: scheme.onSurface,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                    ),
                    Expanded(child: averageCell(SplPoint('Left', frequency))),
                    Expanded(child: averageCell(SplPoint('Right', frequency))),
                  ],
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildHistoryCard(
    ThemeData theme,
    ColorScheme scheme,
    ClinicalPalette clinical,
    SplTest test,
  ) {
    final profile = _profileFor(test);
    final displayName = _nameFor(test);
    final count = test.readings.length;
    final progress = count / 18.0;

    return AccentCard(
      accentGradient: test.complete ? clinical.brandGradient : null,
      padding: EdgeInsets.zero,
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          onTap: () => _details(test),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    InitialsAvatar(name: displayName, size: 42),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            displayName,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.titleSmall?.copyWith(
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            recordTime(test.id),
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: scheme.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    StatusTag(
                      label: test.complete ? 'Completed' : 'Incomplete',
                      icon: test.complete
                          ? Icons.check_circle_rounded
                          : Icons.pending_outlined,
                      bg: test.complete
                          ? clinical.standardModeContainer
                          : scheme.surfaceContainerLow,
                      fg: test.complete
                          ? clinical.onStandardModeContainer
                          : scheme.onSurfaceVariant,
                    ),
                    const SizedBox(width: 4),
                    Icon(
                      Icons.chevron_right_rounded,
                      color: scheme.onSurfaceVariant,
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                GradientProgressBar(
                  value: progress,
                  height: 4,
                  gradient: clinical.brandGradient,
                ),
                const SizedBox(height: 8),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Expanded(
                      child: Wrap(
                        spacing: 6,
                        runSpacing: 6,
                        children: [
                          MetaTag(
                            icon: Icons.analytics_outlined,
                            label: '$count/18 results',
                          ),
                          if (profile != null) ...[
                            MetaTag(
                              icon: Icons.wc_rounded,
                              label: profile.gender.label,
                            ),
                            MetaTag(
                              icon: Icons.cake_outlined,
                              label: '${profile.age} yrs',
                            ),
                          ],
                        ],
                      ),
                    ),
                    IconButton(
                      tooltip: 'Delete record',
                      visualDensity: VisualDensity.compact,
                      onPressed: _busy ? null : () => _confirmDeleteTest(test),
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

  void _showFormulaInfo() {
    showDialog<void>(
      context: context,
      builder: (dialogContext) {
        final theme = Theme.of(dialogContext);
        final scheme = theme.colorScheme;
        final clinical =
            theme.extension<ClinicalPalette>() ?? ClinicalPalette.light;
        final mathColor = clinical.onStandardModeContainer;

        Widget equationCard(String caption, Widget equation) {
          return Container(
            width: double.infinity,
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
            decoration: BoxDecoration(
              color: clinical.standardModeContainer.withValues(alpha: 0.45),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: clinical.standardMode.withValues(alpha: 0.22),
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  caption,
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: clinical.standardMode,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 10),
                Center(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: DefaultTextStyle(
                      style: theme.textTheme.titleMedium!.copyWith(
                        fontSize: 17,
                        fontWeight: FontWeight.w700,
                        color: mathColor,
                      ),
                      child: equation,
                    ),
                  ),
                ),
              ],
            ),
          );
        }

        Widget forwardEquation() => Row(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            const _MathVar('L'),
            const _MathOp(' = '),
            const _MathSub('L', 'ref'),
            const _MathOp(' + 20 '),
            const _MathSub('log', '10', italicBase: false),
            _MathParen(
              color: mathColor,
              child: _MathFraction(
                color: mathColor,
                numerator: const _MathVar('g'),
                denominator: const _MathSub('g', 'ref'),
              ),
            ),
          ],
        );

        Widget inverseEquation() => Row(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            const _MathVar('g'),
            const _MathOp(' = '),
            const _MathSub('g', 'ref'),
            const _MathOp(' × '),
            _MathPower(
              base: const _MathText('10'),
              exponent: _MathFraction(
                color: mathColor,
                scale: 0.72,
                numerator: const Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    _MathVar('L'),
                    _MathOp(' − '),
                    _MathSub('L', 'ref'),
                  ],
                ),
                denominator: const _MathText('20'),
              ),
            ),
          ],
        );

        Widget sampleMeanEquation() => Row(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            const _MathText('Mean SPL'),
            const _MathOp(' = '),
            _MathFraction(
              color: mathColor,
              numerator: const Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  _MathText('Σ '),
                  _MathSub('L', 'i'),
                ],
              ),
              denominator: const _MathVar('n'),
            ),
          ],
        );

        Widget symbolLegendCard(
          List<({Widget symbol, String title, String detail})> items,
        ) {
          return Container(
            width: double.infinity,
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: scheme.surfaceContainerLowest,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: scheme.outlineVariant.withValues(alpha: 0.7),
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'What each symbol means',
                  style: theme.textTheme.labelMedium?.copyWith(
                    color: scheme.onSurface,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 10),
                for (var i = 0; i < items.length; i++) ...[
                  if (i > 0)
                    Divider(
                      height: 18,
                      color: scheme.outlineVariant.withValues(alpha: 0.45),
                    ),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        width: 46,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          color: clinical.standardModeContainer.withValues(
                            alpha: 0.55,
                          ),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        alignment: Alignment.center,
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: DefaultTextStyle(
                            style: theme.textTheme.labelLarge!.copyWith(
                              fontSize: 13.5,
                              fontWeight: FontWeight.w700,
                              color: mathColor,
                            ),
                            child: items[i].symbol,
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              items[i].title,
                              style: theme.textTheme.bodySmall?.copyWith(
                                fontWeight: FontWeight.w700,
                                color: scheme.onSurface,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              items[i].detail,
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: scheme.onSurfaceVariant,
                                height: 1.38,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          );
        }

        Widget detailNoteCard(List<({String title, String body})> notes) {
          return Container(
            width: double.infinity,
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: scheme.surfaceContainerLowest,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: scheme.outlineVariant.withValues(alpha: 0.7),
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (var i = 0; i < notes.length; i++) ...[
                  if (i > 0)
                    Divider(
                      height: 18,
                      color: scheme.outlineVariant.withValues(alpha: 0.45),
                    ),
                  Text(
                    notes[i].title,
                    style: theme.textTheme.bodySmall?.copyWith(
                      fontWeight: FontWeight.w700,
                      color: scheme.onSurface,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    notes[i].body,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: scheme.onSurfaceVariant,
                      height: 1.4,
                    ),
                  ),
                ],
              ],
            ),
          );
        }

        return ClinicalDialog(
          icon: Icons.functions_rounded,
          showCloseButton: true,
          maxWidth: 420,
          title: 'Calculation Formulas',
          subtitle: 'Reference-gain formula',
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                '1. SOUND LEVEL & APP VOLUME',
                style: theme.textTheme.labelSmall?.copyWith(
                  color: clinical.standardMode,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 0.8,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                'Converts between the actual sound loudness at the headphones (in dB SPL) and the app\'s digital volume level using your lab calibration.',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: scheme.onSurfaceVariant,
                  height: 1.4,
                ),
              ),
              const SizedBox(height: 10),
              equationCard(
                'Sound level (dB SPL) from app volume',
                forwardEquation(),
              ),
              const SizedBox(height: 10),
              equationCard(
                'App volume needed for a target sound level',
                inverseEquation(),
              ),
              const SizedBox(height: 12),
              symbolLegendCard([
                (
                  symbol: const _MathVar('L'),
                  title: 'Sound level (dB SPL)',
                  detail:
                      'How loud the tone is at the headphones, measured in decibels of sound pressure level.',
                ),
                (
                  symbol: const _MathVar('g'),
                  title: 'App volume (gain)',
                  detail:
                      'The app\'s digital tone level, from 0.10 (10%) up to 1.00 (100% full tone).',
                ),
                (
                  symbol: const _MathSub('L', 'ref'),
                  title: 'Lab reference loudness',
                  detail:
                      'The dB SPL measured in the lab when the app tone is set to full volume (1.00), recorded separately for each ear and frequency.',
                ),
                (
                  symbol: const _MathSub('g', 'ref'),
                  title: 'Reference app volume',
                  detail:
                      'Always 1.00 (100% full app tone) — the volume setting where Lref was measured.',
                ),
              ]),
              const SizedBox(height: 18),
              Text(
                '2. PARTICIPANT AVERAGE (SPL–HL)',
                style: theme.textTheme.labelSmall?.copyWith(
                  color: clinical.standardMode,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 0.8,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                'Finds the average quietest sound level participants could hear for each ear and frequency.',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: scheme.onSurfaceVariant,
                  height: 1.4,
                ),
              ),
              const SizedBox(height: 10),
              equationCard(
                'Average hearing threshold per ear & frequency',
                sampleMeanEquation(),
              ),
              const SizedBox(height: 12),
              symbolLegendCard([
                (
                  symbol: const _MathText('Σ'),
                  title: 'Sum (add together)',
                  detail:
                      'Adds up every included participant\'s threshold for that ear and frequency.',
                ),
                (
                  symbol: const _MathSub('L', 'i'),
                  title: 'Each participant\'s threshold',
                  detail:
                      'The quietest sound level (in dB SPL) that one participant reliably heard in their latest completed test.',
                ),
                (
                  symbol: const _MathVar('n'),
                  title: 'Number of participants',
                  detail:
                      'How many participants had a valid exact threshold included in this average.',
                ),
              ]),
              const SizedBox(height: 10),
              detailNoteCard([
                (
                  title: 'How each threshold is found',
                  body:
                      'Levels change in 5 dB steps: 10 dB quieter after a Yes, and 5 dB louder after a No. A level is confirmed when heard at least twice while stepping upward, with at least half of those upward tries heard.',
                ),
                (
                  title: 'What is left out of the average',
                  body:
                      'Incomplete tests, earlier repeat tests by the same participant, and readings that hit the equipment\'s loud/quiet limit (≤ or >) or could not settle.',
                ),
              ]),
            ],
          ),
          actions: [
            ClinicalDialogButton.primary(
              context: dialogContext,
              label: 'Close',
              onPressed: () => Navigator.pop(dialogContext),
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final clinical =
        theme.extension<ClinicalPalette>() ?? ClinicalPalette.light;

    final representatives = <String, SplTest>{};
    for (final test in _tests ?? <SplTest>[]) {
      representatives.putIfAbsent(test.datasetId, () => test);
    }
    final activeRep = _dataset != null ? representatives[_dataset] : null;
    final participants = _dataset == null
        ? <SplTest>[]
        : splAnalysisParticipants(_tests ?? [], _dataset!);
    final history = (_tests ?? <SplTest>[])
        .where((t) => t.datasetId == _dataset)
        .toList();

    return SplPage(
      title: 'SPL–HL Analysis',
      maxWidth: 520,
      actions: [
        Padding(
          padding: const EdgeInsets.only(right: 8),
          child: IconButton(
            tooltip: 'Formulas',
            onPressed: _showFormulaInfo,
            icon: Icon(
              Icons.info_outline_rounded,
              color: scheme.onSurfaceVariant,
            ),
          ),
        ),
      ],
      children: [
        if (_error != null) ...[
          CalibrationErrorBanner(message: _error!),
          const SizedBox(height: 10),
          OutlinedButton.icon(
            onPressed: _load,
            icon: const Icon(Icons.refresh_rounded, size: 18),
            label: const Text('Retry loading'),
          ),
        ],
        if (_tests == null && _error == null)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 40),
            child: Center(child: CircularProgressIndicator()),
          ),
        if (_tests?.isEmpty == true) _buildEmptyState(theme, scheme, clinical),
        if (representatives.isNotEmpty) ...[
          SectionHeader(
            title: 'CALIBRATION DATASET',
            accentColor: clinical.standardMode,
          ),
          const SizedBox(height: 10),
          AccentCard(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                ClinicalDropdown<String>(
                  items: representatives.keys.toList(),
                  selected: _dataset,
                  labelText: 'Calibration dataset',
                  sheetTitle: 'Calibration datasets',
                  titleBuilder: (id) =>
                      representatives[id]!.calibration.name.isEmpty
                      ? 'Unnamed calibration'
                      : representatives[id]!.calibration.name,
                  subtitleBuilder: (id) =>
                      '${recordTime(representatives[id]!.calibration.createdAt)} · Set ${id.substring(0, 6)}',
                  onChanged: (value) => setState(() => _dataset = value),
                ),
                if (activeRep != null) ...[
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: [
                      MetaTag(
                        icon: Icons.smartphone_rounded,
                        label:
                            activeRep.calibration.equipment['Phone model'] ??
                            'Phone not recorded',
                      ),
                      MetaTag(
                        icon: Icons.headphones_rounded,
                        label:
                            activeRep
                                .calibration
                                .equipment['Headphones and connection'] ??
                            'Headphones not recorded',
                      ),
                      MetaTag(
                        icon: Icons.lock_outline_rounded,
                        label:
                            'Fixed ${splFormatVolumePercent(activeRep.calibration.mediaVolume)}',
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 18),

          // Summary & collection progress card
          AccentCard(
            accentGradient: clinical.brandGradient,
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        '${participants.length} completed ${participants.length == 1 ? 'participant' : 'participants'}',
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    StatusTag(
                      label: 'Target 15–20',
                      bg: clinical.standardModeContainer,
                      fg: clinical.onStandardModeContainer,
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                GradientProgressBar(
                  value: (participants.length / 15.0).clamp(0.0, 1.0),
                  height: 6,
                  gradient: clinical.brandGradient,
                ),
                const SizedBox(height: 10),
                Text(
                  'Current arithmetic means in dB SPL are shown separately for each frequency and ear. Tap a value to inspect its sum and count. Repeat visits use only the latest completed test per participant.',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: scheme.onSurfaceVariant,
                    height: 1.4,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 22),

          SectionHeader(
            title: 'CURRENT AVERAGE',
            accentColor: clinical.standardMode,
          ),
          const SizedBox(height: 10),
          _buildAveragesTable(theme, scheme, clinical, participants),
          const SizedBox(height: 24),

          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              SectionHeader(
                title: 'HISTORY',
                accentColor: clinical.standardMode,
              ),
              StatusTag(
                label:
                    '${history.length} ${history.length == 1 ? 'record' : 'records'}',
                bg: clinical.standardModeContainer,
                fg: clinical.onStandardModeContainer,
              ),
            ],
          ),
          const SizedBox(height: 10),
          for (final test in history) ...[
            _buildHistoryCard(theme, scheme, clinical, test),
            const SizedBox(height: 10),
          ],
        ],
      ],
    );
  }
}

class _ParticipantValueRow extends StatelessWidget {
  const _ParticipantValueRow({
    required this.name,
    required this.value,
    this.profile,
    this.muted = false,
  });

  final String name;
  final ParticipantProfile? profile;
  final String value;
  final bool muted;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: scheme.surfaceContainerLow,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          InitialsAvatar(name: name, size: 34, borderRadius: 10),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                    color: muted ? scheme.onSurfaceVariant : scheme.onSurface,
                  ),
                ),
                if (profile != null)
                  Text(
                    '${profile!.age} yrs · ${profile!.gender.label}',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Text(
            value,
            style: theme.textTheme.labelLarge?.copyWith(
              fontWeight: FontWeight.w800,
              color: muted ? scheme.onSurfaceVariant : scheme.primary,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ],
      ),
    );
  }
}

class _MathText extends StatelessWidget {
  const _MathText(this.text);
  final String text;

  @override
  Widget build(BuildContext context) => Text(text);
}

class _MathOp extends StatelessWidget {
  const _MathOp(this.text);
  final String text;

  @override
  Widget build(BuildContext context) => Text(
    text,
    style: const TextStyle(fontWeight: FontWeight.w600),
  );
}

class _MathVar extends StatelessWidget {
  const _MathVar(this.symbol);
  final String symbol;

  @override
  Widget build(BuildContext context) => Text(
    symbol,
    style: const TextStyle(
      fontStyle: FontStyle.italic,
      fontWeight: FontWeight.w800,
    ),
  );
}

class _MathSub extends StatelessWidget {
  const _MathSub(this.base, this.sub, {this.italicBase = true});
  final String base;
  final String sub;
  final bool italicBase;

  @override
  Widget build(BuildContext context) {
    final baseSize = DefaultTextStyle.of(context).style.fontSize ?? 17;
    return Row(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Text(
          base,
          style: TextStyle(
            fontStyle: italicBase ? FontStyle.italic : FontStyle.normal,
            fontWeight: FontWeight.w800,
          ),
        ),
        Transform.translate(
          offset: const Offset(0, 3),
          child: Text(
            sub,
            style: TextStyle(
              fontSize: baseSize * 0.65,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ],
    );
  }
}

class _MathFraction extends StatelessWidget {
  const _MathFraction({
    required this.numerator,
    required this.denominator,
    required this.color,
    this.scale = 0.88,
  });

  final Widget numerator;
  final Widget denominator;
  final Color color;
  final double scale;

  @override
  Widget build(BuildContext context) {
    final parentStyle = DefaultTextStyle.of(context).style;
    final scaledStyle = parentStyle.copyWith(
      fontSize: (parentStyle.fontSize ?? 17) * scale,
    );
    return DefaultTextStyle(
      style: scaledStyle,
      child: IntrinsicWidth(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 5),
              child: numerator,
            ),
            Container(
              height: 1.4,
              margin: const EdgeInsets.symmetric(vertical: 3),
              color: color,
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 5),
              child: denominator,
            ),
          ],
        ),
      ),
    );
  }
}

class _MathParen extends StatelessWidget {
  const _MathParen({required this.child, required this.color});
  final Widget child;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final style = TextStyle(
      fontSize: 32,
      fontWeight: FontWeight.w300,
      height: 1.0,
      color: color.withValues(alpha: 0.85),
    );
    return Row(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Text('(', style: style),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 2),
          child: child,
        ),
        Text(')', style: style),
      ],
    );
  }
}

class _MathPower extends StatelessWidget {
  const _MathPower({required this.base, required this.exponent});
  final Widget base;
  final Widget exponent;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 12),
          child: base,
        ),
        Padding(
          padding: const EdgeInsets.only(left: 2),
          child: exponent,
        ),
      ],
    );
  }
}
