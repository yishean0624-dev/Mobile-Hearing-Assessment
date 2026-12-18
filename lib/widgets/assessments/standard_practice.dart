import 'package:flutter/material.dart';
import 'package:mobile_hearing_app/widgets/assessments/listening_layout.dart';

import 'package:mobile_hearing_app/app/theme/app_theme.dart';
import 'package:mobile_hearing_app/widgets/assessments/practice_tour_button.dart';
import 'package:mobile_hearing_app/widgets/shared/clinical_ui_components.dart';

class StandardPractice extends StatefulWidget {
  const StandardPractice({
    super.key,
    required this.playing,
    required this.ready,
    required this.canAnswer,
    required this.feedback,
    required this.onPlay,
    required this.onStop,
    required this.onAnswer,
    required this.onStart,
    this.status,
    this.enableAutoTour = true,
  });

  final bool playing, ready, canAnswer;
  final String? feedback;
  final VoidCallback onPlay, onStop, onStart;
  final ValueChanged<bool> onAnswer;
  final Widget? status;
  final bool enableAutoTour;

  @override
  State<StandardPractice> createState() => _StandardPracticeState();
}

class _StandardPracticeState extends State<StandardPractice> {
  final GlobalKey _playSampleKey = GlobalKey();
  final GlobalKey _responseKey = GlobalKey();
  final GlobalKey _startTestKey = GlobalKey();

  @override
  Widget build(BuildContext context) {
    final layout = ListeningLayout.of(context);
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final palette = theme.extension<ClinicalPalette>() ?? ClinicalPalette.light;

    final statusLabel = widget.playing ? 'Playing' : '1000 Hz';
    final listeningPrompt = widget.playing
        ? 'Playing Tone...'
        : widget.canAnswer
        ? 'Tone finished. Did you hear it?'
        : widget.ready
        ? 'Ready'
        : 'Waiting';

    return RepaintBoundary(
      child: Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 480),
          child: Padding(
            padding: layout.pagePadding,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Practice header row
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Flexible(
                      child: StatusTag(
                        label: 'Practice Mode',
                        icon: Icons.headphones_rounded,
                        bg: palette.standardModeContainer,
                        fg: palette.onStandardModeContainer,
                      ),
                    ),
                    PracticeTourButton(
                      enableAutoTour: widget.enableAutoTour,
                      steps: [
                        PracticeTourStep(
                          target: _playSampleKey,
                          showBelow: false,
                          icon: Icons.play_circle_outline_rounded,
                          title: 'Play a sample tone',
                          description: 'This is practice. You can replay the sample tone as often as you like.',
                        ),
                        PracticeTourStep(
                          target: _responseKey,
                          icon: Icons.touch_app_rounded,
                          title: 'Answer Yes or No',
                          description: 'Answer as soon as the tone starts or after it ends. Tap Yes even for a faint tone, or No if you heard nothing. Practice answers are never saved.',
                        ),
                        PracticeTourStep(
                          target: _startTestKey,
                          icon: Icons.arrow_forward_rounded,
                          title: 'Start the hearing test',
                          description: 'When you’re ready, tap Start Test to leave practice. Each test tone plays only once.',
                        ),
                      ],
                    ),
                  ],
                ),
                SizedBox(height: layout.gap),
                const OnePlayNotice(),
                SizedBox(height: layout.gap),

                // Unified listening & response card (matches real test layout)
                AccentCard(
                  accentGradient: palette.brandGradient,
                  padding: layout.cardPadding,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (!layout.compact)
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                'Sample tone',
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
                              child: StatusTag(
                                key: ValueKey(statusLabel),
                                label: statusLabel,
                                bg: widget.playing
                                    ? scheme.secondaryContainer
                                    : scheme.surfaceContainerLow,
                                fg: widget.playing
                                    ? scheme.onSecondaryContainer
                                    : scheme.onSurfaceVariant,
                              ),
                            ),
                          ],
                        ),
                      if (widget.status != null) ...[
                        SizedBox(height: layout.gap),
                        widget.status!,
                      ],
                      SizedBox(height: layout.gap),

                      // Unified pulsing headphones tone-playing emblem
                      Center(
                        child: TonePlaybackEmblem(
                          size: layout.emblem,
                          playing: widget.playing,
                          highlighted: widget.canAnswer,
                        ),
                      ),
                      SizedBox(height: layout.gap),
                      if (!layout.compact)
                        AnimatedSwitcher(
                          duration: const Duration(milliseconds: 220),
                          switchInCurve: Curves.easeOutCubic,
                          switchOutCurve: Curves.easeInCubic,
                          child: Text(
                            listeningPrompt,
                            key: ValueKey(listeningPrompt),
                            textAlign: TextAlign.center,
                            style: theme.textTheme.bodyMedium?.copyWith(
                              color: widget.playing || widget.canAnswer
                                  ? scheme.onSurface
                                  : scheme.onSurfaceVariant,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      SizedBox(height: layout.gap),
                      Container(
                        key: _playSampleKey,
                        child: TonePlaybackButton(
                          playing: widget.playing,
                          enabled: widget.ready,
                          onPlay: widget.onPlay,
                          onStop: widget.onStop,
                        ),
                      ),

                      Divider(
                        height: layout.gap * 2,
                        color: scheme.outlineVariant.withValues(alpha: 0.55),
                      ),

                      // Response section (same as real test)
                      Text(
                        'Can you hear the tone?',
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      SizedBox(height: layout.gap),
                      Container(
                        key: _responseKey,
                        child: Row(
                          children: [
                            Expanded(
                              child: OutlinedButton(
                                onPressed: widget.canAnswer && widget.ready
                                    ? () => widget.onAnswer(false)
                                    : null,
                                style: OutlinedButton.styleFrom(
                                  minimumSize: const Size(0, 50),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                ),
                                child: const Text(
                                  'No',
                                  style: TextStyle(fontWeight: FontWeight.w700),
                                ),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: FilledButton(
                                onPressed: widget.canAnswer && widget.ready
                                    ? () => widget.onAnswer(true)
                                    : null,
                                style: FilledButton.styleFrom(
                                  minimumSize: const Size(0, 50),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                ),
                                child: const Text(
                                  'Yes',
                                  style: TextStyle(fontWeight: FontWeight.w700),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      if (widget.feedback != null) ...[
                        SizedBox(height: layout.gap),
                        Semantics(
                          liveRegion: true,
                          child: Text(
                            widget.feedback!,
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: scheme.primary,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                SizedBox(height: layout.gap),

                // Primary start action
                Container(
                  key: _startTestKey,
                  child: GradientActionButton(
                    enabled: widget.ready,
                    label: layout.compact
                        ? "Start Test"
                        : "I'm Ready - Start Test",
                    icon: Icons.arrow_forward_rounded,
                    onPressed: widget.onStart,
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
