import 'package:flutter/material.dart';
import 'package:mobile_hearing_app/logic/spl_hl/hearing_level.dart';
import 'package:mobile_hearing_app/app/theme/app_theme.dart';
import 'package:mobile_hearing_app/logic/calibration/calibration_run.dart';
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
    final savedCount = run.readings.length;
    final progress = savedCount / run.totalCount;
    final toneLeft = run.readings.keys
        .where((i) => !run.layout.isMasking(i) && run.layout.ear(i) == 'Left')
        .length;
    final toneRight = run.readings.keys
        .where((i) => !run.layout.isMasking(i) && run.layout.ear(i) == 'Right')
        .length;
    return AccentCard(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Text(
                '$savedCount / ${run.totalCount} saved',
                style: theme.textTheme.labelLarge?.copyWith(
                  fontWeight: FontWeight.w800,
                  color: scheme.onSurface,
                ),
              ),
              const Spacer(),
              Text(
                'Vol ${(run.mediaVolume * 100).round()}%',
                style: theme.textTheme.labelMedium?.copyWith(
                  color: scheme.onSurfaceVariant,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          GradientProgressBar(value: progress, height: 6),
          const SizedBox(height: 6),
          Text(
            'Left $toneLeft/${run.layout.perEar} · Right $toneRight/${run.layout.perEar}',
            style: theme.textTheme.labelSmall?.copyWith(
              color: scheme.onSurfaceVariant,
              fontWeight: FontWeight.w600,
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

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(Icons.volume_up_rounded, size: 16, color: accentColor),
            const SizedBox(width: 6),
            Text(
              'App level ${volume.toStringAsFixed(2)}',
              style: theme.textTheme.labelLarge?.copyWith(
                fontWeight: FontWeight.w700,
                color: scheme.onSurface,
              ),
            ),
            const Spacer(),
            Text(
              '$volumeStep / 10',
              style: theme.textTheme.labelSmall?.copyWith(
                color: scheme.onSurfaceVariant,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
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
    );
  }
}

enum _EarFilter { all, left, right }

class CalibrationReadingsSheet extends StatefulWidget {
  const CalibrationReadingsSheet({
    super.key,
    required this.run,
    required this.currentIndex,
    this.references,
  });

  final CalibrationRun run;
  final int currentIndex;
  final HearingLevel? references;

  @override
  State<CalibrationReadingsSheet> createState() =>
      _CalibrationReadingsSheetState();
}

class _CalibrationReadingsSheetState extends State<CalibrationReadingsSheet> {
  _EarFilter _earFilter = _EarFilter.all;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final clinical =
        theme.extension<ClinicalPalette>() ?? ClinicalPalette.light;

    final run = widget.run;
    final allKeys = run.currentFrequencyIndices;
    final filteredKeys = allKeys.where((i) {
      return switch (_earFilter) {
        _EarFilter.all => true,
        _EarFilter.left => run.layout.ear(i) == 'Left',
        _EarFilter.right => run.layout.ear(i) == 'Right',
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
                    child: Text(
                      'Recorded Readings',
                      style: theme.textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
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
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
                child: Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  children: [
                    ChoiceChip(
                      label: Text('All ears (${allKeys.length})'),
                      selected: _earFilter == _EarFilter.all,
                      onSelected: (_) =>
                          setState(() => _earFilter = _EarFilter.all),
                    ),
                    ChoiceChip(
                      label: Text(
                        'Left (${allKeys.where((i) => run.layout.ear(i) == 'Left').length})',
                      ),
                      selected: _earFilter == _EarFilter.left,
                      onSelected: (_) =>
                          setState(() => _earFilter = _EarFilter.left),
                    ),
                    ChoiceChip(
                      label: Text(
                        'Right (${allKeys.where((i) => run.layout.ear(i) == 'Right').length})',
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
                              run.readings.isEmpty
                                  ? 'No readings saved yet.'
                                  : allKeys.isEmpty
                                  ? 'No readings at current frequencies. Export includes all original readings.'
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
                        final isLeft = run.layout.ear(i) == 'Left';
                        final isCurrent = i == widget.currentIndex;
                        final phaseBg = clinical.standardModeContainer;
                        final phaseFg = clinical.onStandardModeContainer;
                        final reading = run.readings[i]!;
                        final hl = widget.references?.fromSpl(
                          reading,
                          run.layout.frequency(i),
                          run.layout.ear(i),
                        );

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
                                        '${run.layout.stimulus(i)} · ${run.layout.ear(i)} · ${run.layout.frequency(i)} Hz · ${CalibrationRun.volume(i).toStringAsFixed(2)}',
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
                                const SizedBox(width: 8),
                                Flexible(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.end,
                                    children: [
                                      Text(
                                        '$reading dB SPL',
                                        style: theme.textTheme.titleSmall
                                            ?.copyWith(
                                              fontWeight: FontWeight.w800,
                                              color: scheme.primary,
                                            ),
                                      ),
                                      if (hl != null)
                                        Text(
                                          '${hl.toStringAsFixed(2)} dB HL (est.)',
                                          style: theme.textTheme.bodySmall,
                                        ),
                                    ],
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
