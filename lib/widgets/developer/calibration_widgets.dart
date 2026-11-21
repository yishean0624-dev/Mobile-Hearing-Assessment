import 'package:flutter/material.dart';
import 'package:mobile_hearing_app/app/theme/app_theme.dart';
import 'package:mobile_hearing_app/logic/calibration/calibration_run.dart';
import 'package:mobile_hearing_app/widgets/developer/developer_settings_widgets.dart';
import 'package:mobile_hearing_app/widgets/shared/clinical_ui_components.dart';

class CalibrationErrorBanner extends StatelessWidget {
  const CalibrationErrorBanner({
    super.key,
    required this.message,
    this.onDismiss,
  });

  final String message;
  final VoidCallback? onDismiss;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: scheme.errorContainer,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: scheme.error.withValues(alpha: 0.35)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Icon(
            Icons.error_outline_rounded,
            size: 20,
            color: scheme.onErrorContainer,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              message,
              style: theme.textTheme.bodySmall?.copyWith(
                color: scheme.onErrorContainer,
                fontWeight: FontWeight.w600,
                height: 1.35,
              ),
            ),
          ),
          if (onDismiss != null) ...[
            const SizedBox(width: 6),
            IconButton(
              onPressed: onDismiss,
              style: IconButton.styleFrom(
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                padding: EdgeInsets.zero,
                minimumSize: const Size(28, 28),
              ),
              constraints: const BoxConstraints(minWidth: 28, minHeight: 28),
              icon: Icon(
                Icons.close_rounded,
                size: 18,
                color: scheme.onErrorContainer,
              ),
              tooltip: 'Dismiss message',
            ),
          ],
        ],
      ),
    );
  }
}

class CalibrationOverviewCard extends StatelessWidget {
  const CalibrationOverviewCard({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final clinical =
        theme.extension<ClinicalPalette>() ?? ClinicalPalette.light;

    return AccentCard(
      accentGradient: clinical.brandGradient,
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              DeveloperIconBadge(
                icon: Icons.checklist_rounded,
                iconColor: clinical.standardMode,
                backgroundColor: clinical.standardModeContainer,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  'Before You Begin',
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w800,
                    color: scheme.onSurface,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          const _PrepChecklistRow(
            number: '1',
            text: 'Fit the left earphone to the ear simulator first.',
          ),
          const SizedBox(height: 8),
          const _PrepChecklistRow(
            number: '2',
            text:
                'Set the phone media volume now; it will be recorded and kept fixed.',
          ),
          Divider(
            height: 24,
            color: scheme.outlineVariant.withValues(alpha: 0.6),
          ),
          _OverviewTestRow(
            label: 'Test 1 · Pure Tone',
            countLabel: '180 readings (L → R)',
            icon: Icons.graphic_eq_rounded,
            accentColor: clinical.standardMode,
            containerColor: clinical.standardModeContainer,
          ),
          const SizedBox(height: 8),
          _OverviewTestRow(
            label: 'Test 2 · Masking Noise',
            countLabel: '180 readings (L → R)',
            icon: Icons.blur_on_rounded,
            accentColor: clinical.fsMode,
            containerColor: clinical.fsModeContainer,
          ),
          const SizedBox(height: 12),
          Text(
            '360 readings total · 250–8000 Hz · Est. 30–60+ min',
            style: theme.textTheme.bodySmall?.copyWith(
              color: scheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}

class _PrepChecklistRow extends StatelessWidget {
  const _PrepChecklistRow({required this.number, required this.text});

  final String number;
  final String text;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final clinical =
        theme.extension<ClinicalPalette>() ?? ClinicalPalette.light;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 22,
          height: 22,
          margin: const EdgeInsets.only(top: 1),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: clinical.standardModeContainer,
            shape: BoxShape.circle,
          ),
          child: Text(
            number,
            style: theme.textTheme.labelSmall?.copyWith(
              color: clinical.onStandardModeContainer,
              fontWeight: FontWeight.w800,
            ),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            text,
            style: theme.textTheme.bodySmall?.copyWith(
              color: scheme.onSurfaceVariant,
              height: 1.4,
            ),
          ),
        ),
      ],
    );
  }
}

class _OverviewTestRow extends StatelessWidget {
  const _OverviewTestRow({
    required this.label,
    required this.countLabel,
    required this.icon,
    required this.accentColor,
    required this.containerColor,
  });

  final String label;
  final String countLabel;
  final IconData icon;
  final Color accentColor;
  final Color containerColor;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: containerColor.withValues(alpha: 0.45),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: accentColor.withValues(alpha: 0.2)),
      ),
      child: Row(
        children: [
          Icon(icon, size: 17, color: accentColor),
          const SizedBox(width: 8),
          Expanded(
            child: Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 8,
              runSpacing: 2,
              children: [
                Text(
                  label,
                  style: theme.textTheme.labelLarge?.copyWith(
                    fontWeight: FontWeight.w800,
                    color: scheme.onSurface,
                  ),
                ),
                Text(
                  countLabel,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: scheme.onSurfaceVariant,
                    fontWeight: FontWeight.w600,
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

class CalibrationTransitionCallout extends StatelessWidget {
  const CalibrationTransitionCallout({
    super.key,
    required this.title,
    required this.message,
    required this.icon,
    required this.accentColor,
    required this.containerColor,
    required this.onContainerColor,
  });

  final String title;
  final String message;
  final IconData icon;
  final Color accentColor;
  final Color containerColor;
  final Color onContainerColor;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: containerColor.withValues(alpha: 0.65),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: accentColor.withValues(alpha: 0.3)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              color: accentColor.withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, size: 19, color: onContainerColor),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: theme.textTheme.labelLarge?.copyWith(
                    color: onContainerColor,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  message,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: onContainerColor,
                    height: 1.4,
                    fontWeight: FontWeight.w500,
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

class CalibrationProgressCard extends StatelessWidget {
  const CalibrationProgressCard({
    super.key,
    required this.run,
    this.currentIndex,
  });

  final CalibrationRun run;
  final int? currentIndex;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final clinical =
        theme.extension<ClinicalPalette>() ?? ClinicalPalette.light;

    final savedCount = run.readings.length;
    final progress = savedCount / run.totalCount;
    final percent = (progress * 100).round();
    final isComplete = savedCount >= run.totalCount;
    final activeIndex = currentIndex ?? run.nextIndex;
    final inMasking =
        run.includesMasking &&
        activeIndex < run.totalCount &&
        CalibrationRun.isMasking(activeIndex);

    final toneLeft = run.readings.keys
        .where((i) => !CalibrationRun.isMasking(i) && CalibrationRun.ear(i) == 'Left')
        .length;
    final toneRight = run.readings.keys
        .where((i) => !CalibrationRun.isMasking(i) && CalibrationRun.ear(i) == 'Right')
        .length;
    final toneCount = toneLeft + toneRight;

    final maskLeft = run.readings.keys
        .where((i) => CalibrationRun.isMasking(i) && CalibrationRun.ear(i) == 'Left')
        .length;
    final maskRight = run.readings.keys
        .where((i) => CalibrationRun.isMasking(i) && CalibrationRun.ear(i) == 'Right')
        .length;
    final maskCount = maskLeft + maskRight;

    return AccentCard(
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Session Progress',
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w800,
                        color: scheme.onSurface,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '$savedCount / ${run.totalCount} readings saved · Volume ${(run.mediaVolume * 100).round()}%',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              StatusTag(
                label: isComplete ? 'Complete' : '$percent%',
                icon: isComplete
                    ? Icons.check_circle_rounded
                    : Icons.donut_large_rounded,
                bg: isComplete
                    ? clinical.standardModeContainer
                    : (inMasking
                          ? clinical.fsModeContainer
                          : clinical.standardModeContainer),
                fg: isComplete
                    ? clinical.onStandardModeContainer
                    : (inMasking
                          ? clinical.onFsModeContainer
                          : clinical.onStandardModeContainer),
              ),
            ],
          ),
          const SizedBox(height: 12),
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: LinearProgressIndicator(
              value: progress,
              minHeight: 8,
              backgroundColor: scheme.surfaceContainerHigh,
              valueColor: AlwaysStoppedAnimation<Color>(
                isComplete
                    ? clinical.standardMode
                    : (inMasking ? clinical.fsMode : clinical.standardMode),
              ),
            ),
          ),
          const SizedBox(height: 14),
          if (run.includesMasking) ...[
            _PhaseProgressRow(
              title: 'Test 1 · Pure Tone',
              icon: Icons.graphic_eq_rounded,
              count: toneCount,
              total: 180,
              earBreakdown: 'Left $toneLeft/90 · Right $toneRight/90',
              isActive: !isComplete && !inMasking,
              isDone: toneCount >= 180,
              accentColor: clinical.standardMode,
              containerColor: clinical.standardModeContainer,
              onContainerColor: clinical.onStandardModeContainer,
            ),
            const SizedBox(height: 8),
            _PhaseProgressRow(
              title: 'Test 2 · Masking Noise',
              icon: Icons.blur_on_rounded,
              count: maskCount,
              total: 180,
              earBreakdown: 'Left $maskLeft/90 · Right $maskRight/90',
              isActive: !isComplete && inMasking,
              isDone: maskCount >= 180,
              accentColor: clinical.fsMode,
              containerColor: clinical.fsModeContainer,
              onContainerColor: clinical.onFsModeContainer,
            ),
          ] else
            Row(
              children: [
                Expanded(
                  child: _EarSummaryTile(
                    label: 'Left Ear',
                    count: toneLeft,
                    total: 90,
                    isActive: !isComplete && CalibrationRun.ear(activeIndex) == 'Left',
                    accentColor: clinical.standardMode,
                    containerColor: clinical.standardModeContainer,
                    onContainerColor: clinical.onStandardModeContainer,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _EarSummaryTile(
                    label: 'Right Ear',
                    count: toneRight,
                    total: 90,
                    isActive: !isComplete && CalibrationRun.ear(activeIndex) == 'Right',
                    accentColor: clinical.fsMode,
                    containerColor: clinical.fsModeContainer,
                    onContainerColor: clinical.onFsModeContainer,
                  ),
                ),
              ],
            ),
        ],
      ),
    );
  }
}

class _PhaseProgressRow extends StatelessWidget {
  const _PhaseProgressRow({
    required this.title,
    required this.icon,
    required this.count,
    required this.total,
    required this.earBreakdown,
    required this.isActive,
    required this.isDone,
    required this.accentColor,
    required this.containerColor,
    required this.onContainerColor,
  });

  final String title;
  final IconData icon;
  final int count;
  final int total;
  final String earBreakdown;
  final bool isActive;
  final bool isDone;
  final Color accentColor;
  final Color containerColor;
  final Color onContainerColor;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final stateLabel = isActive
        ? 'Current'
        : isDone
        ? 'Done'
        : 'Up next';

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: isActive
            ? containerColor.withValues(alpha: 0.52)
            : scheme.surfaceContainerLow,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: isActive
              ? accentColor.withValues(alpha: 0.7)
              : scheme.outlineVariant.withValues(alpha: 0.55),
          width: isActive ? 1.5 : 1,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                icon,
                size: 16,
                color: isActive ? accentColor : scheme.onSurfaceVariant,
              ),
              const SizedBox(width: 7),
              Expanded(
                child: Text(
                  title,
                  style: theme.textTheme.labelLarge?.copyWith(
                    fontWeight: FontWeight.w800,
                    color: scheme.onSurface,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                decoration: BoxDecoration(
                  color: isActive
                      ? accentColor
                      : isDone
                      ? containerColor
                      : scheme.surfaceContainerHighest,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  stateLabel,
                  style: theme.textTheme.labelSmall?.copyWith(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w700,
                    color: isActive
                        ? Colors.white
                        : isDone
                        ? onContainerColor
                        : scheme.onSurfaceVariant,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: count / total,
              minHeight: 5,
              backgroundColor: scheme.surfaceContainerHighest,
              valueColor: AlwaysStoppedAnimation<Color>(accentColor),
            ),
          ),
          const SizedBox(height: 6),
          Row(
            children: [
              Text(
                '$count/$total',
                style: theme.textTheme.labelSmall?.copyWith(
                  fontWeight: FontWeight.w800,
                  color: isActive ? onContainerColor : scheme.onSurface,
                ),
              ),
              const Spacer(),
              Text(
                earBreakdown,
                style: theme.textTheme.labelSmall?.copyWith(
                  color: scheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _EarSummaryTile extends StatelessWidget {
  const _EarSummaryTile({
    required this.label,
    required this.count,
    required this.total,
    required this.isActive,
    required this.accentColor,
    required this.containerColor,
    required this.onContainerColor,
  });

  final String label;
  final int count;
  final int total;
  final bool isActive;
  final Color accentColor;
  final Color containerColor;
  final Color onContainerColor;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: isActive
            ? containerColor.withValues(alpha: 0.5)
            : scheme.surfaceContainerLow,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: isActive
              ? accentColor.withValues(alpha: 0.65)
              : scheme.outlineVariant.withValues(alpha: 0.55),
          width: isActive ? 1.5 : 1,
        ),
      ),
      child: Row(
        children: [
          Icon(
            Icons.hearing_rounded,
            size: 16,
            color: isActive ? accentColor : scheme.onSurfaceVariant,
          ),
          const SizedBox(width: 6),
          Expanded(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.labelMedium?.copyWith(
                fontWeight: FontWeight.w700,
                color: isActive ? onContainerColor : scheme.onSurface,
              ),
            ),
          ),
          Text(
            '$count/$total',
            style: theme.textTheme.labelMedium?.copyWith(
              fontWeight: FontWeight.w800,
              color: isActive ? onContainerColor : scheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}

class CalibrationVolumeLevelBar extends StatelessWidget {
  const CalibrationVolumeLevelBar({
    super.key,
    required this.stepIndex,
    required this.accentColor,
  });

  final int stepIndex;
  final Color accentColor;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final volumeStep = (stepIndex % 10) + 1;
    final volume = CalibrationRun.volume(stepIndex);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: scheme.surfaceContainerLow,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: scheme.outlineVariant.withValues(alpha: 0.65),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.volume_up_rounded, size: 17, color: accentColor),
              const SizedBox(width: 6),
              Text(
                'App volume ${volume.toStringAsFixed(2)}',
                style: theme.textTheme.labelLarge?.copyWith(
                  fontWeight: FontWeight.w700,
                  color: scheme.onSurface,
                ),
              ),
              const Spacer(),
              Text(
                'Level $volumeStep of 10',
                style: theme.textTheme.labelSmall?.copyWith(
                  color: scheme.onSurfaceVariant,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              for (var i = 1; i <= 10; i++) ...[
                if (i > 1) const SizedBox(width: 4),
                Expanded(
                  child: Container(
                    height: 6,
                    decoration: BoxDecoration(
                      color: i <= volumeStep
                          ? accentColor
                          : scheme.surfaceContainerHighest,
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }
}

enum _EarFilter { all, left, right }

enum _TestFilter { all, tone, masking }

class CalibrationReadingsSheet extends StatefulWidget {
  const CalibrationReadingsSheet({
    super.key,
    required this.run,
    required this.currentIndex,
  });

  final CalibrationRun run;
  final int currentIndex;

  @override
  State<CalibrationReadingsSheet> createState() =>
      _CalibrationReadingsSheetState();
}

class _CalibrationReadingsSheetState extends State<CalibrationReadingsSheet> {
  _EarFilter _earFilter = _EarFilter.all;
  _TestFilter _testFilter = _TestFilter.all;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final clinical =
        theme.extension<ClinicalPalette>() ?? ClinicalPalette.light;

    final allKeys = widget.run.readings.keys.toList()..sort();
    final testFilteredKeys = allKeys.where((i) {
      return switch (_testFilter) {
        _TestFilter.all => true,
        _TestFilter.tone => !CalibrationRun.isMasking(i),
        _TestFilter.masking => CalibrationRun.isMasking(i),
      };
    }).toList();
    final filteredKeys = testFilteredKeys.where((i) {
      return switch (_earFilter) {
        _EarFilter.all => true,
        _EarFilter.left => CalibrationRun.ear(i) == 'Left',
        _EarFilter.right => CalibrationRun.ear(i) == 'Right',
      };
    }).toList();

    return SafeArea(
      child: SizedBox(
        height: MediaQuery.sizeOf(context).height * 0.74,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(
                margin: const EdgeInsets.only(top: 10, bottom: 8),
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: scheme.outlineVariant,
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 4, 12, 8),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Recorded Readings',
                          style: theme.textTheme.titleLarge?.copyWith(
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'Select a recorded reading to edit or replay',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: scheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close_rounded),
                    onPressed: () => Navigator.pop(context),
                  ),
                ],
              ),
            ),
            if (allKeys.isNotEmpty) ...[
              if (widget.run.includesMasking)
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 4, 20, 8),
                  child: Wrap(
                    spacing: 8,
                    runSpacing: 6,
                    children: [
                      ChoiceChip(
                        label: Text('All tests (${allKeys.length})'),
                        selected: _testFilter == _TestFilter.all,
                        onSelected: (_) =>
                            setState(() => _testFilter = _TestFilter.all),
                      ),
                      ChoiceChip(
                        label: Text(
                          'Pure tone (${allKeys.where((i) => !CalibrationRun.isMasking(i)).length})',
                        ),
                        selected: _testFilter == _TestFilter.tone,
                        onSelected: (_) =>
                            setState(() => _testFilter = _TestFilter.tone),
                      ),
                      ChoiceChip(
                        label: Text(
                          'Masking (${allKeys.where(CalibrationRun.isMasking).length})',
                        ),
                        selected: _testFilter == _TestFilter.masking,
                        onSelected: (_) =>
                            setState(() => _testFilter = _TestFilter.masking),
                      ),
                    ],
                  ),
                ),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
                child: Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  children: [
                    ChoiceChip(
                      label: Text('All ears (${testFilteredKeys.length})'),
                      selected: _earFilter == _EarFilter.all,
                      onSelected: (_) =>
                          setState(() => _earFilter = _EarFilter.all),
                    ),
                    ChoiceChip(
                      label: Text(
                        'Left (${testFilteredKeys.where((i) => CalibrationRun.ear(i) == 'Left').length})',
                      ),
                      selected: _earFilter == _EarFilter.left,
                      onSelected: (_) =>
                          setState(() => _earFilter = _EarFilter.left),
                    ),
                    ChoiceChip(
                      label: Text(
                        'Right (${testFilteredKeys.where((i) => CalibrationRun.ear(i) == 'Right').length})',
                      ),
                      selected: _earFilter == _EarFilter.right,
                      onSelected: (_) =>
                          setState(() => _earFilter = _EarFilter.right),
                    ),
                  ],
                ),
              ),
            ],
            Expanded(
              child: filteredKeys.isEmpty
                  ? Center(
                      child: Padding(
                        padding: const EdgeInsets.all(24),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.playlist_remove_rounded,
                              size: 40,
                              color: scheme.onSurfaceVariant,
                            ),
                            const SizedBox(height: 10),
                            Text(
                              allKeys.isEmpty
                                  ? 'No readings saved yet.'
                                  : 'No readings match the selected filters.',
                              style: theme.textTheme.bodyMedium?.copyWith(
                                color: scheme.onSurfaceVariant,
                              ),
                            ),
                          ],
                        ),
                      ),
                    )
                  : ListView.separated(
                      padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
                      itemCount: filteredKeys.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 8),
                      itemBuilder: (context, pos) {
                        final i = filteredKeys[pos];
                        final isLeft = CalibrationRun.ear(i) == 'Left';
                        final isMasking = CalibrationRun.isMasking(i);
                        final isCurrent = i == widget.currentIndex;
                        final phaseBg = isMasking
                            ? clinical.fsModeContainer
                            : clinical.standardModeContainer;
                        final phaseFg = isMasking
                            ? clinical.onFsModeContainer
                            : clinical.onStandardModeContainer;
                        final reading = widget.run.readings[i]!;

                        return InkWell(
                          onTap: () => Navigator.pop(context, i),
                          borderRadius: BorderRadius.circular(14),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 12,
                            ),
                            decoration: BoxDecoration(
                              color: isCurrent
                                  ? phaseBg.withValues(alpha: 0.65)
                                  : scheme.surfaceContainerLowest,
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(
                                color: isCurrent
                                    ? phaseFg.withValues(alpha: 0.45)
                                    : scheme.outlineVariant.withValues(
                                        alpha: 0.65,
                                      ),
                              ),
                            ),
                            child: Row(
                              children: [
                                Container(
                                  width: 34,
                                  height: 34,
                                  alignment: Alignment.center,
                                  decoration: BoxDecoration(
                                    color: phaseBg,
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                  child: Text(
                                    isLeft ? 'L' : 'R',
                                    style: theme.textTheme.labelLarge?.copyWith(
                                      color: phaseFg,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        '${CalibrationRun.stimulus(i)} · ${CalibrationRun.ear(i)} · ${CalibrationRun.frequency(i)} Hz · ${CalibrationRun.volume(i).toStringAsFixed(2)}',
                                        style: theme.textTheme.titleSmall
                                            ?.copyWith(
                                              fontWeight: FontWeight.w700,
                                            ),
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        'Step ${i + 1} of ${widget.run.totalCount}',
                                        style: theme.textTheme.bodySmall
                                            ?.copyWith(
                                              color: scheme.onSurfaceVariant,
                                            ),
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Text(
                                  '$reading dB SPL',
                                  style: theme.textTheme.titleSmall?.copyWith(
                                    fontWeight: FontWeight.w800,
                                    color: isMasking
                                        ? clinical.fsMode
                                        : scheme.primary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }
}
