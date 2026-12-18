import 'dart:async';
import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:tutorial_coach_mark/tutorial_coach_mark.dart';

import 'package:mobile_hearing_app/app/theme/app_theme.dart';
import 'package:mobile_hearing_app/widgets/shared/clinical_ui_components.dart';

class PracticeTourStep {
  const PracticeTourStep({
    required this.target,
    required this.icon,
    required this.title,
    required this.description,
    this.showBelow = false,
  });

  final GlobalKey target;
  final IconData icon;
  final String title;
  final String description;
  final bool showBelow;
}

class PracticeTourButton extends StatefulWidget {
  const PracticeTourButton({
    super.key,
    required this.steps,
    this.enableAutoTour = true,
    this.onClose,
  });

  final List<PracticeTourStep> steps;
  final bool enableAutoTour;
  final VoidCallback? onClose;

  @override
  State<PracticeTourButton> createState() => _PracticeTourButtonState();
}

class _PracticeTourButtonState extends State<PracticeTourButton> {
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

  Future<void> _ensureTargetVisible(PracticeTourStep step) async {
    final targetContext = step.target.currentContext;
    if (targetContext == null || !targetContext.mounted) return;

    final renderObject = targetContext.findRenderObject();
    if (renderObject is RenderBox && renderObject.hasSize) {
      final media = MediaQuery.of(context);
      final viewportHeight = media.size.height;
      final top = renderObject.localToGlobal(Offset.zero).dy;
      final bottom = top + renderObject.size.height;
      final topComfortMargin = media.padding.top + 290.0;
      final bottomComfortMargin = media.padding.bottom + 36.0;
      if (!step.showBelow &&
          top >= topComfortMargin &&
          bottom <= viewportHeight - bottomComfortMargin) {
        return;
      }
    }

    await Scrollable.ensureVisible(
      targetContext,
      duration: const Duration(milliseconds: 240),
      curve: Curves.easeInOutCubic,
      alignment: step.showBelow ? 0.12 : 0.75,
    );
  }

  void _showSpotlightTour() {
    if (!mounted) return;
    if (_coachMark?.isShowing ?? false) return;

    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final palette = theme.extension<ClinicalPalette>() ?? ClinicalPalette.light;
    final steps = widget.steps;
    final targets = [
      for (var i = 0; i < steps.length; i++)
        _buildTarget(steps[i], i, steps.length, palette),
    ];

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
      beforeFocus: (target) =>
          _ensureTargetVisible(steps[target.identify as int]),
      onFinish: widget.onClose,
      onSkip: () {
        widget.onClose?.call();
        return true;
      },
    )..show(context: context);
  }

  TargetFocus _buildTarget(
    PracticeTourStep step,
    int index,
    int count,
    ClinicalPalette palette,
  ) {
    return TargetFocus(
      identify: index,
      keyTarget: step.target,
      shape: ShapeLightFocus.RRect,
      radius: 16,
      borderSide: BorderSide(
        color: palette.standardMode.withValues(alpha: 0.9),
        width: 2.2,
      ),
      enableOverlayTab: false,
      enableTargetTab: false,
      contents: [
        TargetContent(
          align: step.showBelow ? ContentAlign.bottom : ContentAlign.top,
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
          builder: (context, controller) {
            final box =
                step.target.currentContext?.findRenderObject() as RenderBox?;
            if (box == null || !box.hasSize) return const SizedBox.shrink();
            final media = MediaQuery.of(context);
            final top = box.localToGlobal(Offset.zero).dy;
            final space = step.showBelow
                ? media.size.height -
                      media.padding.bottom -
                      top -
                      box.size.height
                : top - media.padding.top;
            // Leave room for the focus halo and the callout's outer padding.
            return ConstrainedBox(
              constraints: BoxConstraints(
                maxHeight: (space - 48).clamp(0, media.size.height),
              ),
              child: SingleChildScrollView(
                child: _SpotlightCalloutCard(
                  stepIndex: index,
                  totalSteps: count,
                  icon: step.icon,
                  title: step.title,
                  description: step.description,
                  onSkip: controller.skip,
                  onBack: index > 0 ? controller.previous : null,
                  onNext: controller.next,
                ),
              ),
            );
          },
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return IconButton(
      tooltip: 'Replay guided tour',
      onPressed: _showSpotlightTour,
      visualDensity: VisualDensity.compact,
      icon: Icon(
        Icons.help_outline_rounded,
        size: 20,
        color: Theme.of(context).colorScheme.onSurfaceVariant,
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
                    Flexible(
                      child: TextButton(
                        onPressed: onSkip,
                        style: TextButton.styleFrom(
                          foregroundColor: scheme.onSurfaceVariant,
                          padding: const EdgeInsets.symmetric(horizontal: 6),
                        ),
                        child: const Text('Skip'),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: OutlinedButton(
                        onPressed: onBack,
                        style: OutlinedButton.styleFrom(
                          minimumSize: const Size(0, 40),
                          padding: const EdgeInsets.symmetric(horizontal: 6),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                        child: const Text('Back'),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: FilledButton(
                        onPressed: onNext,
                        style: FilledButton.styleFrom(
                          minimumSize: const Size(0, 40),
                          padding: const EdgeInsets.symmetric(horizontal: 6),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                        child: Text(isLast ? 'Done' : 'Next'),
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
}
