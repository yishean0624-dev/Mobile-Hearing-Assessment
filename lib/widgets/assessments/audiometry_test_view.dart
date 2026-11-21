import 'package:flutter/material.dart';
import 'package:mobile_hearing_app/app/theme/app_theme.dart';
import 'package:mobile_hearing_app/logic/assessment_shared/test_mode.dart';
import 'package:mobile_hearing_app/services/utils/app_translations.dart';
import 'package:mobile_hearing_app/widgets/shared/clinical_ui_components.dart';

class AudiometryTestView extends StatelessWidget {
  const AudiometryTestView({
    super.key,
    required this.mode,
    required this.left,
    required this.isNotchPhase,
    required this.confidence,
    required this.isPlaying,
    required this.pendingTone,
    required this.manuallyStopped,
    required this.awaitingResponse,
    required this.busy,
    required this.suspended,
    required this.assetsReady,
    required this.checkingAssets,
    required this.headphonesConnected,
    required this.interruptionActive,
    required this.simulation,
    required this.onStop,
    required this.onResumeTone,
    required this.onRetryAssets,
    required this.onYes,
    required this.onNo,
  });

  final TestMode mode;
  final bool left;
  final bool isNotchPhase;
  final double confidence;
  final bool isPlaying;
  final bool pendingTone;
  final bool manuallyStopped;
  final bool awaitingResponse;
  final bool busy;
  final bool suspended;
  final bool assetsReady;
  final bool checkingAssets;
  final bool headphonesConnected;
  final bool interruptionActive;
  final bool simulation;
  final VoidCallback onStop;
  final VoidCallback onResumeTone;
  final VoidCallback onRetryAssets;
  final VoidCallback onYes;
  final VoidCallback onNo;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final palette = theme.extension<ClinicalPalette>() ?? ClinicalPalette.light;
    final isFs = mode == TestMode.fsTest;

    final modeColor = isFs ? palette.fsMode : palette.standardMode;
    final modeContainer = isFs
        ? palette.fsModeContainer
        : palette.standardModeContainer;
    final onModeContainer = isFs
        ? palette.onFsModeContainer
        : palette.onStandardModeContainer;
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

    final canRespond = awaitingResponse && !busy && !suspended;
    final canShowRetry = !interruptionActive && !assetsReady && !checkingAssets;
    final showingPlaying = isPlaying || (busy && !pendingTone);
    final isPreparingNext = pendingTone && !showingPlaying;
    final isToneFinished = awaitingResponse && !showingPlaying;
    final isToneActiveOrScheduled = showingPlaying || isPreparingNext;
    final canResume =
        !interruptionActive &&
        !isToneFinished &&
        !busy &&
        !suspended &&
        headphonesConnected &&
        assetsReady;

    final String? statusLabel = showingPlaying
        ? 'Playing'
        : awaitingResponse
        ? null
        : manuallyStopped
        ? 'Stopped'
        : (!headphonesConnected || suspended)
        ? 'Paused'
        : pendingTone
        ? 'Preparing'
        : null;

    final statusBg = showingPlaying
        ? scheme.secondaryContainer
        : pendingTone
        ? modeContainer.withValues(alpha: 0.6)
        : (!headphonesConnected || suspended)
        ? scheme.errorContainer
        : scheme.surfaceContainerLow;

    final statusFg = showingPlaying
        ? scheme.onSecondaryContainer
        : pendingTone
        ? onModeContainer
        : (!headphonesConnected || suspended)
        ? scheme.onErrorContainer
        : scheme.onSurfaceVariant;

    final listeningPrompt = showingPlaying
        ? t('playing_tone')
        : awaitingResponse
        ? 'Tone finished. Did you hear it?'
        : manuallyStopped
        ? 'Audio stopped.'
        : (!headphonesConnected || suspended)
        ? 'Assessment paused.'
        : pendingTone
        ? 'Preparing next tone...'
        : 'Audio stopped.';

    final progressGradient = isFs
        ? LinearGradient(
            colors: [
              palette.fsMode,
              Color.lerp(palette.fsMode, palette.standardMode, 0.45)!,
            ],
          )
        : palette.brandGradient;
    final progressPct = (confidence.clamp(0.0, 1.0) * 100).toInt();

    return Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 480),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (simulation) ...[
                const SimulationBanner(
                  message:
                      'Simulation — Skip fills example values. Results are not saved to history.',
                ),
                const SizedBox(height: 14),
              ],
              if (checkingAssets) ...[
                ClipRRect(
                  borderRadius: BorderRadius.circular(999),
                  child: const LinearProgressIndicator(minHeight: 4),
                ),
                const SizedBox(height: 12),
              ],

              // Tidy 2-segment Ear Stepper
              _EarSegmentBar(
                leftActive: left,
                accentColor: modeColor,
                accentContainer: modeContainer,
                onAccentContainer: onModeContainer,
              ),
              const SizedBox(height: 12),

              // Gradient progress bar
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Progress',
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: scheme.onSurfaceVariant,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  Text(
                    '$progressPct%',
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: modeColor,
                      fontWeight: FontWeight.w800,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              GradientProgressBar(
                value: confidence,
                height: 6,
                gradient: progressGradient,
              ),

              if (isFs) ...[
                const SizedBox(height: 14),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 10,
                  ),
                  decoration: BoxDecoration(
                    color: palette.fsModeContainer,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: palette.fsMode.withValues(alpha: 0.25),
                    ),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        Icons.analytics_outlined,
                        color: palette.fsMode,
                        size: 20,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              isNotchPhase
                                  ? 'NOTCHED-NOISE ACTIVE'
                                  : 'NARROWBAND ACTIVE',
                              style: theme.textTheme.labelSmall?.copyWith(
                                color: palette.onFsModeContainer,
                                fontWeight: FontWeight.w800,
                                letterSpacing: 0.5,
                              ),
                            ),
                            Text(
                              'Masking same ear',
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: palette.onFsModeContainer.withValues(
                                  alpha: 0.85,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ],

              const SizedBox(height: 16),

              // Unified listening & response card (matches StandardPractice)
              AccentCard(
                accentGradient: accentGradient,
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            'Listen to the tone',
                            style: theme.textTheme.titleSmall?.copyWith(
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        AnimatedSwitcher(
                          duration: const Duration(milliseconds: 220),
                          switchInCurve: Curves.easeOutCubic,
                          switchOutCurve: Curves.easeInCubic,
                          child: statusLabel == null
                              ? const SizedBox.shrink(key: ValueKey('empty'))
                              : StatusTag(
                                  key: ValueKey(statusLabel),
                                  label: statusLabel,
                                  bg: statusBg,
                                  fg: statusFg,
                                ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),

                    // Unified pulsing headphones tone-playing emblem
                    Center(
                      child: TonePlaybackEmblem(
                        playing: showingPlaying,
                        highlighted: awaitingResponse,
                        preparing: pendingTone && !showingPlaying,
                        accentColor: modeColor,
                        accentContainer: modeContainer,
                      ),
                    ),
                    const SizedBox(height: 10),
                    AnimatedSwitcher(
                      duration: const Duration(milliseconds: 220),
                      switchInCurve: Curves.easeOutCubic,
                      switchOutCurve: Curves.easeInCubic,
                      child: Text(
                        listeningPrompt,
                        key: ValueKey(listeningPrompt),
                        textAlign: TextAlign.center,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: awaitingResponse || showingPlaying
                              ? scheme.onSurface
                              : scheme.onSurfaceVariant,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),

                    // Single clean TonePlaybackButton (same control as Practice Mode)
                    if (canShowRetry)
                      OutlinedButton.icon(
                        onPressed: onRetryAssets,
                        icon: const Icon(Icons.refresh_rounded, size: 18),
                        label: const Text(
                          'Retry audio check',
                          style: TextStyle(fontWeight: FontWeight.w700),
                        ),
                        style: OutlinedButton.styleFrom(
                          minimumSize: const Size.fromHeight(50),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                      )
                    else if (!interruptionActive)
                      TonePlaybackButton(
                        playing: isToneActiveOrScheduled,
                        enabled: canResume,
                        playLabel: isToneFinished ? 'Tone played' : 'Resume tone',
                        playIcon: isToneFinished
                            ? Icons.check_rounded
                            : Icons.play_arrow_rounded,
                        stopLabel: isPreparingNext ? 'Preparing' : 'Stop audio',
                        stopIcon: isPreparingNext
                            ? Icons.pending_rounded
                            : Icons.stop_rounded,
                        idleBackgroundColor: modeContainer,
                        idleForegroundColor: onModeContainer,
                        stopBackgroundColor: showingPlaying
                            ? null
                            : scheme.surfaceContainerLow,
                        stopForegroundColor: showingPlaying
                            ? null
                            : scheme.onSurfaceVariant,
                        stopBorderSide: showingPlaying
                            ? null
                            : BorderSide(color: scheme.outlineVariant),
                        onPlay: onResumeTone,
                        onStop: onStop,
                      ),

                    Divider(
                      height: 28,
                      color: scheme.outlineVariant.withValues(alpha: 0.55),
                    ),

                    // Response section (same as Practice Mode)
                    Text(
                      t('can_you_hear'),
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Choose YES if you heard the tone, even if it was faint.',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: scheme.onSurfaceVariant,
                        height: 1.35,
                      ),
                    ),
                    const SizedBox(height: 14),
                    Row(
                      children: [
                        Expanded(
                          child: ElevatedButton(
                            onPressed: canRespond ? onNo : null,
                            style: ElevatedButton.styleFrom(
                              backgroundColor: scheme.surfaceContainerLowest,
                              foregroundColor: scheme.primary,
                              disabledBackgroundColor:
                                  scheme.surfaceContainerLowest,
                              disabledForegroundColor: scheme.onSurface
                                  .withValues(alpha: 0.38),
                              elevation: 0,
                              minimumSize: const Size(0, 50),
                              side: BorderSide(
                                color: canRespond
                                    ? scheme.outlineVariant
                                    : scheme.outlineVariant.withValues(
                                        alpha: 0.45,
                                      ),
                              ),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                            child: Text(
                              t('no'),
                              style: const TextStyle(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: ElevatedButton(
                            onPressed: canRespond ? onYes : null,
                            style: ElevatedButton.styleFrom(
                              backgroundColor: modeColor,
                              foregroundColor: scheme.onPrimary,
                              disabledBackgroundColor: scheme.onSurface
                                  .withValues(alpha: 0.12),
                              disabledForegroundColor: scheme.onSurface
                                  .withValues(alpha: 0.38),
                              elevation: 0,
                              minimumSize: const Size(0, 50),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                            child: Text(
                              t('yes'),
                              style: const TextStyle(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _EarSegmentBar extends StatelessWidget {
  const _EarSegmentBar({
    required this.leftActive,
    required this.accentColor,
    required this.accentContainer,
    required this.onAccentContainer,
  });

  final bool leftActive;
  final Color accentColor;
  final Color accentContainer;
  final Color onAccentContainer;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: scheme.surfaceContainerLow,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: scheme.outlineVariant.withValues(alpha: 0.65)),
      ),
      child: Row(
        children: [
          Expanded(
            child: _EarSegmentTile(
              label: t('left_ear'),
              active: leftActive,
              completed: !leftActive,
              accentColor: accentColor,
              accentContainer: accentContainer,
              onAccentContainer: onAccentContainer,
            ),
          ),
          const SizedBox(width: 4),
          Expanded(
            child: _EarSegmentTile(
              label: t('right_ear'),
              active: !leftActive,
              completed: false,
              accentColor: accentColor,
              accentContainer: accentContainer,
              onAccentContainer: onAccentContainer,
            ),
          ),
        ],
      ),
    );
  }
}

class _EarSegmentTile extends StatelessWidget {
  const _EarSegmentTile({
    required this.label,
    required this.active,
    required this.completed,
    required this.accentColor,
    required this.accentContainer,
    required this.onAccentContainer,
  });

  final String label;
  final bool active;
  final bool completed;
  final Color accentColor;
  final Color accentContainer;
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
