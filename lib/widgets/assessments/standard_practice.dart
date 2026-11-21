import 'dart:async';
import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:tutorial_coach_mark/tutorial_coach_mark.dart';

import 'package:mobile_hearing_app/app/theme/app_theme.dart';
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

  TutorialCoachMark? _coachMark;
  bool _tourScheduled = false;
  Timer? _tourTimer;
  Animation<double>? _routeAnimation;
  void Function(AnimationStatus)? _routeStatusListener;

  @override
  void initState() {
    super.initState();
    if (widget.enableAutoTour) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _scheduleTourAfterTransition();
      });
    }
  }

  @override
  void dispose() {
    _tourTimer?.cancel();
    _tourTimer = null;
    if (_routeAnimation != null && _routeStatusListener != null) {
      _routeAnimation!.removeStatusListener(_routeStatusListener!);
    }
    _routeAnimation = null;
    _routeStatusListener = null;
    if (_coachMark?.isShowing ?? false) {
      _coachMark?.removeOverlayEntry();
    }
    _coachMark = null;
    super.dispose();
  }

  void _scheduleTourAfterTransition() {
    if (!mounted || _tourScheduled) return;
    final routeAnim = ModalRoute.of(context)?.animation;
    if (routeAnim == null || routeAnim.status == AnimationStatus.completed) {
      _triggerAutoTour();
      return;
    }
    _routeAnimation = routeAnim;
    _routeStatusListener = (status) {
      if (status == AnimationStatus.completed) {
        routeAnim.removeStatusListener(_routeStatusListener!);
        _routeAnimation = null;
        _routeStatusListener = null;
        _tourTimer?.cancel();
        _tourTimer = Timer(const Duration(milliseconds: 80), () {
          if (mounted) _triggerAutoTour();
        });
      }
    };
    routeAnim.addStatusListener(_routeStatusListener!);
  }

  void _triggerAutoTour() {
    if (!mounted || _tourScheduled) return;
    _tourScheduled = true;
    _showSpotlightTour();
  }

  Future<void> _ensureTargetVisible(GlobalKey? key) async {
    final targetContext = key?.currentContext;
    if (targetContext == null || !targetContext.mounted) return;

    final renderObject = targetContext.findRenderObject();
    if (renderObject is RenderBox && renderObject.hasSize) {
      final viewportHeight = MediaQuery.sizeOf(context).height;
      final top = renderObject.localToGlobal(Offset.zero).dy;
      final bottom = top + renderObject.size.height;
      const topComfortMargin = 110.0;
      const bottomComfortMargin = 220.0;
      if (top >= topComfortMargin &&
          bottom <= viewportHeight - bottomComfortMargin) {
        return;
      }
    }

    await Scrollable.ensureVisible(
      targetContext,
      duration: const Duration(milliseconds: 240),
      curve: Curves.easeInOutCubic,
      alignment: 0.42,
    );
  }

  void _showSpotlightTour() {
    if (!mounted) return;
    if (_coachMark?.isShowing ?? false) return;

    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final palette = theme.extension<ClinicalPalette>() ?? ClinicalPalette.light;
    final targets = _buildTourTargets(palette);

    _coachMark = TutorialCoachMark(
      targets: targets,
      colorShadow: scheme.scrim,
      opacityShadow: 0.72,
      paddingFocus: 10,
      hideSkip: true,
      pulseEnable: false,
      focusAnimationDuration: const Duration(milliseconds: 420),
      unFocusAnimationDuration: const Duration(milliseconds: 220),
      imageFilter: ImageFilter.blur(sigmaX: 3.5, sigmaY: 3.5),
      beforeFocus: (target) async {
        await _ensureTargetVisible(target.keyTarget);
      },
      onSkip: () => true,
    )..show(context: context);
  }

  List<TargetFocus> _buildTourTargets(ClinicalPalette palette) {
    final highlightBorder = BorderSide(
      color: palette.standardMode.withValues(alpha: 0.9),
      width: 2.2,
    );
    return [
      _buildTarget(
        identify: 'play_sample',
        keyTarget: _playSampleKey,
        stepIndex: 0,
        totalSteps: 3,
        icon: Icons.play_circle_outline_rounded,
        title: 'Play a sample tone',
        description:
            'Tap here to play a short practice beep through your headphones. You can stop or replay it as many times as you like.',
        align: ContentAlign.bottom,
        borderSide: highlightBorder,
      ),
      _buildTarget(
        identify: 'response_buttons',
        keyTarget: _responseKey,
        stepIndex: 1,
        totalSteps: 3,
        icon: Icons.touch_app_rounded,
        title: 'Answer Yes or No',
        description:
            'Tap Yes if you heard the tone—even if it was faint—or No if you did not hear it. Practice answers are never saved.',
        align: ContentAlign.top,
        borderSide: highlightBorder,
      ),
      _buildTarget(
        identify: 'start_test',
        keyTarget: _startTestKey,
        stepIndex: 2,
        totalSteps: 3,
        icon: Icons.arrow_forward_rounded,
        title: 'Start the hearing test',
        description:
            'Once you feel comfortable listening and responding, tap here to begin your actual Standard Audiometry assessment.',
        align: ContentAlign.top,
        borderSide: highlightBorder,
      ),
    ];
  }

  TargetFocus _buildTarget({
    required String identify,
    required GlobalKey keyTarget,
    required int stepIndex,
    required int totalSteps,
    required IconData icon,
    required String title,
    required String description,
    required ContentAlign align,
    required BorderSide borderSide,
  }) {
    return TargetFocus(
      identify: identify,
      keyTarget: keyTarget,
      shape: ShapeLightFocus.RRect,
      radius: 16,
      borderSide: borderSide,
      enableOverlayTab: false,
      enableTargetTab: false,
      contents: [
        TargetContent(
          align: align,
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
          builder: (context, controller) {
            return _SpotlightCalloutCard(
              stepIndex: stepIndex,
              totalSteps: totalSteps,
              icon: icon,
              title: title,
              description: description,
              onSkip: controller.skip,
              onBack: stepIndex > 0 ? controller.previous : null,
              onNext: controller.next,
            );
          },
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final palette = theme.extension<ClinicalPalette>() ?? ClinicalPalette.light;

    final statusLabel = widget.playing
        ? 'Playing'
        : widget.canAnswer
        ? 'Respond now'
        : '1000 Hz';

    return RepaintBoundary(
      child: Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 480),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Clean open header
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
                    Tooltip(
                      message: 'Replay guided tour',
                      child: IconButton(
                        onPressed: _showSpotlightTour,
                        visualDensity: VisualDensity.compact,
                        icon: Icon(
                          Icons.help_outline_rounded,
                          size: 20,
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  'Try it before you begin',
                  style: theme.textTheme.headlineSmall?.copyWith(
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.4,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  'Practise listening and answering. Practice responses are not saved.',
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: scheme.onSurfaceVariant,
                    height: 1.4,
                  ),
                ),
                const SizedBox(height: 20),

                // Single unified practice card
                AccentCard(
                  accentGradient: palette.brandGradient,
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      // 1. Sample tone
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              '1. Listen to the tone',
                              style: theme.textTheme.titleSmall?.copyWith(
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          StatusTag(
                            label: statusLabel,
                            bg: widget.playing
                                ? scheme.secondaryContainer
                                : widget.canAnswer
                                ? palette.standardModeContainer
                                : scheme.surfaceContainerLow,
                            fg: widget.playing
                                ? scheme.onSecondaryContainer
                                : widget.canAnswer
                                ? palette.onStandardModeContainer
                                : scheme.onSurfaceVariant,
                          ),
                        ],
                      ),
                      if (widget.status != null) ...[
                        const SizedBox(height: 12),
                        widget.status!,
                      ],
                      const SizedBox(height: 14),
                      Container(
                        key: _playSampleKey,
                        child: FilledButton.icon(
                          onPressed: widget.playing
                              ? widget.onStop
                              : (widget.ready ? widget.onPlay : null),
                          style: FilledButton.styleFrom(
                            backgroundColor: widget.playing
                                ? scheme.errorContainer
                                : palette.standardModeContainer,
                            foregroundColor: widget.playing
                                ? scheme.onErrorContainer
                                : palette.onStandardModeContainer,
                            minimumSize: const Size.fromHeight(50),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                          icon: Icon(
                            widget.playing
                                ? Icons.stop_rounded
                                : Icons.play_arrow_rounded,
                          ),
                          label: Text(
                            widget.playing ? 'Stop sample' : 'Play sample',
                            style: const TextStyle(fontWeight: FontWeight.w700),
                          ),
                        ),
                      ),
                      const SizedBox(height: 10),
                      Text(
                        widget.playing
                            ? 'Tone playing… You can answer now or wait until it finishes.'
                            : widget.canAnswer
                            ? 'Tone finished. Did you hear it?'
                            : 'Keep your headphones on and tap Play sample.',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: scheme.onSurfaceVariant,
                          height: 1.35,
                        ),
                      ),

                      Divider(
                        height: 32,
                        color: scheme.outlineVariant.withValues(alpha: 0.55),
                      ),

                      // 2. Response
                      Text(
                        '2. Did you hear it?',
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Choose Yes if you heard the tone, even if it was faint.',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: scheme.onSurfaceVariant,
                          height: 1.35,
                        ),
                      ),
                      const SizedBox(height: 14),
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
                        const SizedBox(height: 14),
                        Semantics(
                          liveRegion: true,
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 12,
                            ),
                            decoration: BoxDecoration(
                              color: palette.standardModeContainer.withValues(
                                alpha: 0.55,
                              ),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Icon(
                                  Icons.check_circle_rounded,
                                  size: 18,
                                  color: palette.standardMode,
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Text(
                                    widget.feedback!,
                                    style: theme.textTheme.bodySmall?.copyWith(
                                      color: palette.onStandardModeContainer,
                                      fontWeight: FontWeight.w600,
                                      height: 1.4,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: 20),

                // Primary start action
                Container(
                  key: _startTestKey,
                  child: GradientActionButton(
                    enabled: widget.ready,
                    label: "I'm Ready - Start Test",
                    icon: Icons.arrow_forward_rounded,
                    onPressed: widget.onStart,
                  ),
                ),
                const SizedBox(height: 14),
                Text(
                  'Research prototype: levels are uncalibrated and results are not clinically validated.',
                  textAlign: TextAlign.center,
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: scheme.onSurfaceVariant.withValues(alpha: 0.78),
                    height: 1.4,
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

class _SpotlightCalloutCard extends StatelessWidget {
  const _SpotlightCalloutCard({
    required this.stepIndex,
    required this.totalSteps,
    required this.icon,
    required this.title,
    required this.description,
    required this.onSkip,
    required this.onNext,
    this.onBack,
  });

  final int stepIndex;
  final int totalSteps;
  final IconData icon;
  final String title;
  final String description;
  final VoidCallback onSkip;
  final VoidCallback? onBack;
  final VoidCallback onNext;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final palette = theme.extension<ClinicalPalette>() ?? ClinicalPalette.light;
    final isLast = stepIndex == totalSteps - 1;

    return TweenAnimationBuilder<double>(
      key: ValueKey(stepIndex),
      tween: Tween(begin: 0, end: 1),
      duration: const Duration(milliseconds: 240),
      curve: Curves.easeOutCubic,
      builder: (context, t, child) {
        return Opacity(
          opacity: t,
          child: Transform.translate(
            offset: Offset(0, (1 - t) * 10),
            child: child,
          ),
        );
      },
      child: Material(
        color: Colors.transparent,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 420),
          child: Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: scheme.surfaceContainerLowest,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(
                color: scheme.outlineVariant.withValues(alpha: 0.8),
              ),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.22),
                  blurRadius: 24,
                  offset: const Offset(0, 10),
                ),
              ],
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        color: palette.standardModeContainer,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Icon(icon, color: palette.standardMode, size: 22),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          StatusTag(
                            label: 'Step ${stepIndex + 1} of $totalSteps',
                            bg: palette.standardModeContainer,
                            fg: palette.onStandardModeContainer,
                          ),
                          const SizedBox(height: 4),
                          Text(
                            title,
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
                const SizedBox(height: 12),
                Text(
                  description,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: scheme.onSurfaceVariant,
                    height: 1.45,
                  ),
                ),
                const SizedBox(height: 18),
                Row(
                  children: [
                    TextButton(
                      onPressed: onSkip,
                      style: TextButton.styleFrom(
                        foregroundColor: scheme.onSurfaceVariant,
                        padding: const EdgeInsets.symmetric(horizontal: 10),
                      ),
                      child: const Text('Skip'),
                    ),
                    const Spacer(),
                    OutlinedButton(
                      onPressed: onBack,
                      style: OutlinedButton.styleFrom(
                        minimumSize: const Size(0, 40),
                        padding: const EdgeInsets.symmetric(horizontal: 14),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                      child: const Text('Back'),
                    ),
                    const SizedBox(width: 8),
                    FilledButton(
                      onPressed: onNext,
                      style: FilledButton.styleFrom(
                        minimumSize: const Size(0, 40),
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                      child: Text(isLast ? 'Done' : 'Next'),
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
}
