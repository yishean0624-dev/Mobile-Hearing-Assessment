import 'package:flutter/material.dart';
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
  const CalibrationProgressCard({super.key, required this.run});

  final CalibrationRun run;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final clinical =
        theme.extension<ClinicalPalette>() ?? ClinicalPalette.light;

    final savedCount = run.readings.length;
    final progress = savedCount / CalibrationRun.count;
    final percent = (progress * 100).round();
    final isComplete = savedCount >= CalibrationRun.count;
    final leftCount = run.readings.keys.where((i) => i < 90).length;
    final rightCount = savedCount - leftCount;
    final headphones = run.equipment['Headphones and connection']?.trim() ?? '';
    final phone = run.equipment['Phone model']?.trim() ?? '';

    return AccentCard(
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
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
                      '$savedCount / ${CalibrationRun.count} readings saved · Volume ${(run.mediaVolume * 100).round()}%',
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
                    : clinical.fsModeContainer,
                fg: isComplete
                    ? clinical.onStandardModeContainer
                    : clinical.onFsModeContainer,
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
                isComplete ? clinical.standardMode : scheme.primary,
              ),
            ),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              MetaTag(
                icon: Icons.hearing_rounded,
                label: 'Left $leftCount/90',
              ),
              MetaTag(
                icon: Icons.hearing_rounded,
                label: 'Right $rightCount/90',
              ),
            ],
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
  _EarFilter _filter = _EarFilter.all;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final clinical =
        theme.extension<ClinicalPalette>() ?? ClinicalPalette.light;

    final allKeys = widget.run.readings.keys.toList()..sort();
    final filteredKeys = allKeys.where((i) {
      return switch (_filter) {
        _EarFilter.all => true,
        _EarFilter.left => i < 90,
        _EarFilter.right => i >= 90,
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
            if (allKeys.isNotEmpty)
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 4, 20, 12),
                child: Wrap(
                  spacing: 8,
                  children: [
                    ChoiceChip(
                      label: Text('All (${allKeys.length})'),
                      selected: _filter == _EarFilter.all,
                      onSelected: (_) =>
                          setState(() => _filter = _EarFilter.all),
                    ),
                    ChoiceChip(
                      label: Text(
                        'Left (${allKeys.where((i) => i < 90).length})',
                      ),
                      selected: _filter == _EarFilter.left,
                      onSelected: (_) =>
                          setState(() => _filter = _EarFilter.left),
                    ),
                    ChoiceChip(
                      label: Text(
                        'Right (${allKeys.where((i) => i >= 90).length})',
                      ),
                      selected: _filter == _EarFilter.right,
                      onSelected: (_) =>
                          setState(() => _filter = _EarFilter.right),
                    ),
                  ],
                ),
              ),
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
                                  : 'No readings saved for this ear yet.',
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
                        final isLeft = i < 90;
                        final isCurrent = i == widget.currentIndex;
                        final earBg = isLeft
                            ? clinical.standardModeContainer
                            : clinical.fsModeContainer;
                        final earFg = isLeft
                            ? clinical.onStandardModeContainer
                            : clinical.onFsModeContainer;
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
                                  ? earBg.withValues(alpha: 0.65)
                                  : scheme.surfaceContainerLowest,
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(
                                color: isCurrent
                                    ? earFg.withValues(alpha: 0.45)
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
                                    color: earBg,
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                  child: Text(
                                    isLeft ? 'L' : 'R',
                                    style: theme.textTheme.labelLarge?.copyWith(
                                      color: earFg,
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
                                        '${CalibrationRun.ear(i)} · ${CalibrationRun.frequency(i)} Hz · ${CalibrationRun.volume(i).toStringAsFixed(2)}',
                                        style: theme.textTheme.titleSmall
                                            ?.copyWith(
                                              fontWeight: FontWeight.w700,
                                            ),
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        'Step ${i + 1} of ${CalibrationRun.count}',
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
                                    color: scheme.primary,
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
