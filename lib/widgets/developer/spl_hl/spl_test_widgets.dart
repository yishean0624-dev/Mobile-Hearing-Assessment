import 'package:flutter/material.dart';
import 'package:mobile_hearing_app/app/theme/app_theme.dart';
import 'package:mobile_hearing_app/logic/calibration/calibration_run.dart';
import 'package:mobile_hearing_app/logic/spl_hl/spl_test.dart';
import 'package:mobile_hearing_app/logic/spl_hl/spl_threshold.dart';
import 'package:mobile_hearing_app/widgets/shared/clinical_ui_components.dart';

String splFormatVolumePercent(double volume) {
  final pct = volume * 100;
  final rounded = pct.roundToDouble();
  if ((pct - rounded).abs() < 0.05) return '${rounded.toInt()}%';
  return '${pct.toStringAsFixed(1)}%';
}

class SplPage extends StatelessWidget {
  const SplPage({
    super.key,
    required this.title,
    required this.children,
    this.onBack,
    this.showBackButton = true,
    this.backgroundColor,
    this.maxWidth = 480,
    this.scrollController,
    this.actions,
  });

  final String title;
  final List<Widget> children;
  final VoidCallback? onBack;
  final bool showBackButton;
  final Color? backgroundColor;
  final double maxWidth;
  final ScrollController? scrollController;
  final List<Widget>? actions;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Scaffold(
      backgroundColor: scheme.surface,
      appBar: AppBar(
        automaticallyImplyLeading: false,
        leadingWidth: showBackButton ? 64 : null,
        leading: showBackButton ? CircleBackButton(onTap: onBack) : null,
        titleSpacing: showBackButton ? 4 : NavigationToolbar.kMiddleSpacing,
        title: Text(
          title,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(fontWeight: FontWeight.w700),
        ),
        actions: actions,
        backgroundColor: Colors.transparent,
        elevation: 0,
      ),
      body: AnimatedContainer(
        duration: const Duration(milliseconds: 300),
        color: backgroundColor ?? scheme.surface,
        child: SafeArea(
          child: Align(
            alignment: Alignment.topCenter,
            child: ConstrainedBox(
              constraints: BoxConstraints(maxWidth: maxWidth),
              child: ListView(
                controller: scrollController,
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
                children: children,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class SplInfoNote extends StatelessWidget {
  const SplInfoNote({
    super.key,
    required this.message,
    this.icon = Icons.info_outline_rounded,
  });

  final String message;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: scheme.surfaceContainerLow,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: scheme.outlineVariant.withValues(alpha: 0.65),
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 18, color: scheme.onSurfaceVariant),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              message,
              style: theme.textTheme.bodySmall?.copyWith(
                color: scheme.onSurfaceVariant,
                height: 1.4,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class SplResponseButtons extends StatelessWidget {
  const SplResponseButtons({
    super.key,
    required this.enabled,
    required this.onNo,
    required this.onYes,
    this.noLabel = 'No',
    this.yesLabel = 'Yes',
  });

  final bool enabled;
  final VoidCallback onNo;
  final VoidCallback onYes;
  final String noLabel;
  final String yesLabel;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final palette =
        Theme.of(context).extension<ClinicalPalette>() ?? ClinicalPalette.light;

    return Row(
      children: [
        Expanded(
          child: ElevatedButton(
            onPressed: enabled ? onNo : null,
            style: ElevatedButton.styleFrom(
              backgroundColor: scheme.surfaceContainerLowest,
              foregroundColor: scheme.primary,
              disabledBackgroundColor: scheme.surfaceContainerLowest,
              disabledForegroundColor: scheme.onSurface.withValues(alpha: 0.38),
              elevation: 0,
              minimumSize: const Size(0, 50),
              side: BorderSide(
                color: enabled
                    ? scheme.outlineVariant
                    : scheme.outlineVariant.withValues(alpha: 0.45),
              ),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            child: Text(
              noLabel,
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: ElevatedButton(
            onPressed: enabled ? onYes : null,
            style: ElevatedButton.styleFrom(
              backgroundColor: palette.standardMode,
              foregroundColor: scheme.onPrimary,
              disabledBackgroundColor: scheme.onSurface.withValues(alpha: 0.12),
              disabledForegroundColor: scheme.onSurface.withValues(alpha: 0.38),
              elevation: 0,
              minimumSize: const Size(0, 50),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            child: Text(
              yesLabel,
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
          ),
        ),
      ],
    );
  }
}

class SplEarSegmentBar extends StatelessWidget {
  const SplEarSegmentBar({
    super.key,
    required this.leftActive,
    required this.leftCompleted,
    required this.rightCompleted,
  });

  final bool leftActive;
  final bool leftCompleted;
  final bool rightCompleted;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final palette =
        Theme.of(context).extension<ClinicalPalette>() ?? ClinicalPalette.light;

    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: scheme.surfaceContainerLow,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: scheme.outlineVariant.withValues(alpha: 0.65),
        ),
      ),
      child: Row(
        children: [
          Expanded(
            child: _SplEarSegmentTile(
              label: 'Left Ear',
              active: leftActive,
              completed: leftCompleted,
              accentColor: palette.standardMode,
              onAccentContainer: palette.onStandardModeContainer,
            ),
          ),
          const SizedBox(width: 4),
          Expanded(
            child: _SplEarSegmentTile(
              label: 'Right Ear',
              active: !leftActive,
              completed: rightCompleted,
              accentColor: palette.standardMode,
              onAccentContainer: palette.onStandardModeContainer,
            ),
          ),
        ],
      ),
    );
  }
}

class _SplEarSegmentTile extends StatelessWidget {
  const _SplEarSegmentTile({
    required this.label,
    required this.active,
    required this.completed,
    required this.accentColor,
    required this.onAccentContainer,
  });

  final String label;
  final bool active;
  final bool completed;
  final Color accentColor;
  final Color onAccentContainer;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return AnimatedContainer(
      duration: const Duration(milliseconds: 200),
      padding: const EdgeInsets.symmetric(vertical: 9, horizontal: 10),
      decoration: BoxDecoration(
        color: active ? scheme.surfaceContainerLowest : Colors.transparent,
        borderRadius: BorderRadius.circular(10),
        boxShadow: active
            ? [
                BoxShadow(
                  color: scheme.shadow.withValues(alpha: 0.06),
                  blurRadius: 8,
                  offset: const Offset(0, 2),
                ),
              ]
            : null,
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          if (completed) ...[
            Icon(Icons.check_circle_rounded, size: 15, color: accentColor),
            const SizedBox(width: 6),
          ] else if (active) ...[
            Container(
              width: 8,
              height: 8,
              decoration: BoxDecoration(
                color: accentColor,
                shape: BoxShape.circle,
              ),
            ),
            const SizedBox(width: 6),
          ],
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.labelMedium?.copyWith(
                color: active
                    ? scheme.onSurface
                    : completed
                    ? onAccentContainer
                    : scheme.onSurfaceVariant,
                fontWeight: active ? FontWeight.w800 : FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class SplReadingsTable extends StatelessWidget {
  const SplReadingsTable({super.key, required this.test});

  final SplTest test;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final palette = theme.extension<ClinicalPalette>() ?? ClinicalPalette.light;

    Widget readingCell(SplReading? reading) {
      if (reading == null) {
        return Text(
          'Not tested',
          style: theme.textTheme.bodySmall?.copyWith(
            color: scheme.onSurfaceVariant,
          ),
        );
      }
      final isExact = reading.outcome == SplOutcome.threshold;
      return Text(
        reading.label,
        style: theme.textTheme.bodySmall?.copyWith(
          fontWeight: isExact ? FontWeight.w700 : FontWeight.w600,
          color: isExact ? scheme.onSurface : scheme.onSurfaceVariant,
          fontFeatures: const [FontFeature.tabularFigures()],
        ),
      );
    }

    return Container(
      decoration: BoxDecoration(
        color: scheme.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: scheme.outlineVariant.withValues(alpha: 0.7),
        ),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(15),
        child: Column(
          children: [
            Container(
              color: scheme.surfaceContainerLow,
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              child: Row(
                children: [
                  SizedBox(
                    width: 64,
                    child: Text(
                      'Hz',
                      style: theme.textTheme.labelSmall?.copyWith(
                        fontWeight: FontWeight.w800,
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                  ),
                  Expanded(
                    child: Text(
                      'Left Ear',
                      style: theme.textTheme.labelSmall?.copyWith(
                        fontWeight: FontWeight.w800,
                        color: palette.standardMode,
                      ),
                    ),
                  ),
                  Expanded(
                    child: Text(
                      'Right Ear',
                      style: theme.textTheme.labelSmall?.copyWith(
                        fontWeight: FontWeight.w800,
                        color: palette.standardMode,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            for (var i = 0; i < CalibrationRun.frequencies.length; i++) ...[
              Divider(
                height: 1,
                color: scheme.outlineVariant.withValues(alpha: 0.45),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 11,
                ),
                child: Row(
                  children: [
                    SizedBox(
                      width: 64,
                      child: Text(
                        '${CalibrationRun.frequencies[i]}',
                        style: theme.textTheme.labelMedium?.copyWith(
                          fontWeight: FontWeight.w800,
                          color: scheme.onSurface,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                    ),
                    Expanded(
                      child: readingCell(
                        test.readings['Left:${CalibrationRun.frequencies[i]}'],
                      ),
                    ),
                    Expanded(
                      child: readingCell(
                        test.readings['Right:${CalibrationRun.frequencies[i]}'],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
