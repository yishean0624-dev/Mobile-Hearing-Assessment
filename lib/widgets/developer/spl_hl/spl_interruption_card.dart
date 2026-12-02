import 'package:flutter/material.dart';
import 'package:mobile_hearing_app/app/theme/app_theme.dart';
import 'package:mobile_hearing_app/core/spl_hl/spl_test_device.dart';
import 'package:mobile_hearing_app/widgets/developer/spl_hl/spl_test_widgets.dart';
import 'package:mobile_hearing_app/widgets/shared/clinical_ui_components.dart';

/// Modal status card matching the main app's media-volume and headphone
/// interruption dialog in `unified_audiometry_page.dart`.
class SplInterruptionCard extends StatelessWidget {
  const SplInterruptionCard({
    super.key,
    required this.issue,
    required this.targetVolume,
    required this.recordedHeadphones,
    required this.restoringVolume,
    required this.onRestoreOrResume,
    this.currentVolume,
    this.volumeRestoreError,
    this.isSetupCheck = false,
    this.onExit,
    this.exitLabel = 'Exit test',
  });

  final SplDeviceIssue issue;
  final double targetVolume;
  final String recordedHeadphones;
  final bool restoringVolume;
  final double? currentVolume;
  final String? volumeRestoreError;
  final bool isSetupCheck;
  final VoidCallback onRestoreOrResume;
  final VoidCallback? onExit;
  final String exitLabel;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final palette = theme.extension<ClinicalPalette>() ?? ClinicalPalette.light;

    final isDisconnected =
        issue == SplDeviceIssue.headphones ||
        issue == SplDeviceIssue.unavailable;
    final isVolumeAlert = issue == SplDeviceIssue.volume;
    final isReady = issue == SplDeviceIssue.none;

    final accentGradient = isReady
        ? palette.brandGradient
        : LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [scheme.error, scheme.error.withValues(alpha: 0.7)],
          );

    final iconBg = isReady
        ? palette.standardModeContainer
        : scheme.errorContainer;
    final iconColor = isReady ? palette.standardMode : scheme.error;
    final tagFg = isReady
        ? palette.onStandardModeContainer
        : scheme.onErrorContainer;

    final icon = isDisconnected
        ? Icons.headset_off_rounded
        : isVolumeAlert
        ? Icons.volume_up_rounded
        : Icons.headset_rounded;

    final tagLabel = isDisconnected
        ? 'HEADPHONES DISCONNECTED'
        : isVolumeAlert
        ? 'VOLUME CHANGED'
        : 'READY TO RESUME';

    final title = isDisconnected
        ? 'Reconnect your headphones'
        : isVolumeAlert
        ? 'Keep media volume fixed'
        : 'Headphones connected';

    final message = isDisconnected
        ? '${isSetupCheck ? 'Sound check' : 'Test'} paused. Reconnect $recordedHeadphones to continue.'
        : isVolumeAlert
        ? 'Please do not adjust the phone volume during the ${isSetupCheck ? 'sound check' : 'test'}. Changing volume affects the accuracy of your results.'
        : 'Your recorded headphones are reconnected and ready.';

    return Container(
      decoration: BoxDecoration(
        color: scheme.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(
          color: scheme.outlineVariant.withValues(alpha: 0.65),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.14),
            blurRadius: 28,
            offset: const Offset(0, 12),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(23),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(
              height: 3.5,
              decoration: BoxDecoration(gradient: accentGradient),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(22, 22, 22, 18),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: iconBg,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: iconColor.withValues(alpha: 0.18),
                  ),
                ),
                child: Icon(icon, color: iconColor, size: 24),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    StatusTag(
                      label: tagLabel,
                      bg: iconBg,
                      fg: tagFg,
                      icon: icon,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      title,
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w800,
                        color: scheme.onSurface,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      message,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: scheme.onSurfaceVariant,
                        height: 1.4,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          if (isVolumeAlert) ...[
            const SizedBox(height: 14),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              decoration: BoxDecoration(
                color: scheme.surfaceContainerLow,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: scheme.outlineVariant.withValues(alpha: 0.65),
                ),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Current',
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: scheme.onSurfaceVariant,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          currentVolume == null
                              ? '--%'
                              : splFormatVolumePercent(currentVolume!),
                          style: theme.textTheme.titleSmall?.copyWith(
                            color: scheme.error,
                            fontWeight: FontWeight.w800,
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                      ],
                    ),
                  ),
                  Icon(
                    Icons.arrow_forward_rounded,
                    size: 18,
                    color: scheme.onSurfaceVariant,
                  ),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text(
                          'Fixed',
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: scheme.onSurfaceVariant,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          splFormatVolumePercent(targetVolume),
                          style: theme.textTheme.titleSmall?.copyWith(
                            color: palette.standardMode,
                            fontWeight: FontWeight.w800,
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
          if (isVolumeAlert && volumeRestoreError != null) ...[
            const SizedBox(height: 10),
            Text(
              volumeRestoreError!,
              style: theme.textTheme.bodySmall?.copyWith(
                color: scheme.error,
                fontWeight: FontWeight.w600,
                height: 1.35,
              ),
            ),
          ],
          if (isVolumeAlert || isReady) ...[
            const SizedBox(height: 14),
            GradientActionButton(
              enabled: !restoringVolume,
              loading: restoringVolume,
              label: isVolumeAlert ? 'Restore volume & resume' : 'Resume',
              icon: isVolumeAlert
                  ? Icons.restore_rounded
                  : Icons.play_arrow_rounded,
              onPressed: onRestoreOrResume,
            ),
          ],
          if (onExit != null) ...[
            const SizedBox(height: 6),
            TextButton(
              onPressed: onExit,
              style: TextButton.styleFrom(
                foregroundColor: scheme.onSurfaceVariant,
                minimumSize: const Size.fromHeight(40),
              ),
              child: Text(
                exitLabel,
                style: const TextStyle(fontWeight: FontWeight.w600),
              ),
            ),
          ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
