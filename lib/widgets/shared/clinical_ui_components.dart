import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:mobile_hearing_app/app/theme/app_theme.dart';

class CircleBackButton extends StatelessWidget {
  const CircleBackButton({super.key, this.onTap, this.tooltip});

  final VoidCallback? onTap;
  final String? tooltip;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final button = Material(
      color: scheme.surfaceContainerLowest,
      shape: CircleBorder(
        side: BorderSide(color: scheme.outlineVariant.withValues(alpha: 0.8)),
      ),
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: onTap ?? () => Navigator.maybePop(context),
        child: SizedBox(
          width: 40,
          height: 40,
          child: Icon(
            Icons.arrow_back_ios_new_rounded,
            size: 16,
            color: scheme.onSurface,
          ),
        ),
      ),
    );

    return Padding(
      padding: const EdgeInsets.only(left: 16),
      child: Center(
        child: tooltip == null
            ? button
            : Tooltip(message: tooltip!, child: button),
      ),
    );
  }
}

class SectionHeader extends StatelessWidget {
  const SectionHeader({
    super.key,
    required this.title,
    required this.accentColor,
    this.trailing,
  });

  final String title;
  final Color accentColor;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    final label = Text(
      title,
      style: theme.textTheme.labelSmall?.copyWith(
        color: scheme.onSurfaceVariant,
        fontWeight: FontWeight.w800,
        letterSpacing: 1.1,
      ),
    );
    final header = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 3.5,
          height: 14,
          decoration: BoxDecoration(
            color: accentColor,
            borderRadius: BorderRadius.circular(2),
          ),
        ),
        const SizedBox(width: 8),
        Flexible(child: label),
      ],
    );
    if (trailing == null) return header;
    return Wrap(
      alignment: WrapAlignment.spaceBetween,
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: 8,
      runSpacing: 6,
      children: [header, trailing!],
    );
  }
}

class AccentCard extends StatelessWidget {
  const AccentCard({
    super.key,
    required this.child,
    this.accentGradient,
    this.padding = const EdgeInsets.all(20),
  });

  final Widget child;
  final LinearGradient? accentGradient;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return Container(
      decoration: BoxDecoration(
        color: scheme.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(
          color: scheme.outlineVariant.withValues(alpha: 0.75),
        ),
        boxShadow: [
          BoxShadow(
            color: scheme.shadow.withValues(alpha: 0.045),
            blurRadius: 20,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(21),
        child: accentGradient == null
            ? Padding(padding: padding, child: child)
            : IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Container(
                      width: 5,
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: accentGradient!.colors,
                        ),
                      ),
                    ),
                    Expanded(
                      child: Padding(padding: padding, child: child),
                    ),
                  ],
                ),
              ),
      ),
    );
  }
}

class GradientActionButton extends StatelessWidget {
  const GradientActionButton({
    super.key,
    required this.enabled,
    required this.label,
    required this.icon,
    required this.onPressed,
    this.loading = false,
  });

  final bool enabled;
  final bool loading;
  final String label;
  final IconData icon;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final clinical =
        theme.extension<ClinicalPalette>() ?? ClinicalPalette.light;

    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: enabled ? clinical.brandGradient : null,
        color: enabled ? null : scheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(14),
        boxShadow: enabled
            ? [
                BoxShadow(
                  color: scheme.primary.withValues(alpha: 0.26),
                  blurRadius: 14,
                  offset: const Offset(0, 5),
                ),
              ]
            : null,
      ),
      child: FilledButton(
        onPressed: enabled ? onPressed : null,
        style: FilledButton.styleFrom(
          backgroundColor: Colors.transparent,
          disabledBackgroundColor: Colors.transparent,
          shadowColor: Colors.transparent,
          minimumSize: const Size.fromHeight(52),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            if (loading) ...[
              const SizedBox(
                width: 18,
                height: 18,
                child: CircularProgressIndicator(
                  strokeWidth: 2.2,
                  color: Colors.white,
                ),
              ),
              const SizedBox(width: 10),
            ],
            Flexible(
              child: Text(
                label,
                textAlign: TextAlign.center,
                style: theme.textTheme.titleSmall?.copyWith(
                  color: enabled ? Colors.white : scheme.onSurfaceVariant,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            if (!loading) ...[
              const SizedBox(width: 8),
              Icon(
                icon,
                color: enabled ? Colors.white : scheme.onSurfaceVariant,
                size: 20,
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class GradientProgressBar extends StatelessWidget {
  const GradientProgressBar({
    super.key,
    required this.value,
    this.height = 7,
    this.gradient,
    this.backgroundColor,
  });

  final double value;
  final double height;
  final LinearGradient? gradient;
  final Color? backgroundColor;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final palette = theme.extension<ClinicalPalette>() ?? ClinicalPalette.light;
    final clamped = value.clamp(0.0, 1.0);

    return ClipRRect(
      borderRadius: BorderRadius.circular(999),
      child: Container(
        height: height,
        width: double.infinity,
        color: backgroundColor ?? scheme.surfaceContainerHigh,
        child: TweenAnimationBuilder<double>(
          tween: Tween<double>(end: clamped),
          duration: const Duration(milliseconds: 360),
          curve: Curves.easeOutCubic,
          builder: (context, animatedValue, _) {
            return FractionallySizedBox(
              alignment: Alignment.centerLeft,
              widthFactor: animatedValue,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: gradient ?? palette.brandGradient,
                  borderRadius: BorderRadius.circular(999),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

class TonePlaybackEmblem extends StatefulWidget {
  const TonePlaybackEmblem({
    super.key,
    required this.playing,
    this.highlighted = false,
    this.preparing = false,
    this.accentColor,
    this.accentContainer,
    this.icon = Icons.headphones_rounded,
    this.size = 168,
  });

  final bool playing;
  final bool highlighted;
  final bool preparing;
  final Color? accentColor;
  final Color? accentContainer;
  final IconData icon;
  final double size;

  @override
  State<TonePlaybackEmblem> createState() => _TonePlaybackEmblemState();
}

class _TonePlaybackEmblemState extends State<TonePlaybackEmblem>
    with TickerProviderStateMixin {
  late final AnimationController _pulseController;
  late final AnimationController _prepController;

  @override
  void initState() {
    super.initState();
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 3200),
    );
    _prepController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2800),
    );
    if (widget.playing) {
      _pulseController.forward(from: 0);
    } else if (widget.preparing) {
      _prepController.forward(from: 0);
    }
  }

  @override
  void didUpdateWidget(covariant TonePlaybackEmblem oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.playing && !oldWidget.playing) {
      _pulseController.forward(from: 0);
    } else if (!widget.playing && _pulseController.isAnimating) {
      _pulseController.stop();
    }

    final isPrepNow = !widget.playing && widget.preparing;
    final wasPrepBefore = !oldWidget.playing && oldWidget.preparing;
    if (isPrepNow && !wasPrepBefore) {
      _prepController.forward(from: 0);
    } else if (!isPrepNow && _prepController.isAnimating) {
      _prepController.stop();
    }
  }

  @override
  void dispose() {
    _pulseController.dispose();
    _prepController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final palette = theme.extension<ClinicalPalette>() ?? ClinicalPalette.light;
    final accent = widget.accentColor ?? palette.standardMode;
    final container = widget.accentContainer ?? palette.standardModeContainer;
    final secondaryAccent = palette.brandGradient.colors.first;
    final coreSize = widget.size * 0.68;

    return SizedBox(
      width: widget.size,
      height: widget.size,
      child: Stack(
        alignment: Alignment.center,
        children: [
          // Calm readiness halo while preparing the next tone
          AnimatedOpacity(
            opacity: !widget.playing && widget.preparing ? 1.0 : 0.0,
            duration: const Duration(milliseconds: 260),
            curve: Curves.easeOutCubic,
            child: Container(
              width: coreSize + 20,
              height: coreSize + 20,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: container.withValues(alpha: 0.25),
                border: Border.all(
                  color: accent.withValues(alpha: 0.2),
                  width: 1.25,
                ),
              ),
            ),
          ),
          // Concentric expanding acoustic ripple waves while playing
          AnimatedOpacity(
            opacity: widget.playing ? 1.0 : 0.0,
            duration: const Duration(milliseconds: 280),
            curve: Curves.easeOutCubic,
            child: AnimatedBuilder(
              animation: _pulseController,
              builder: (context, _) {
                return CustomPaint(
                  size: Size.square(widget.size),
                  painter: _PulseRipplePainter(
                    progress: _pulseController.value,
                    coreRadius: coreSize / 2,
                    color: accent,
                    secondaryColor: secondaryAccent,
                  ),
                );
              },
            ),
          ),
          // Core circular medallion with smooth play/pause/resume transition
          AnimatedBuilder(
            animation: _pulseController,
            builder: (context, child) {
              final breath = widget.playing
                  ? 0.5 - 0.5 * math.cos(_pulseController.value * math.pi * 6)
                  : 0.0;
              return Transform.scale(
                scale: 1.0 + (breath * 0.045),
                child: child,
              );
            },
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 280),
              curve: Curves.easeOutCubic,
              width: coreSize,
              height: coreSize,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: widget.playing
                    ? LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [
                          secondaryAccent.withValues(alpha: 0.18),
                          accent.withValues(alpha: 0.22),
                        ],
                      )
                    : null,
                color: widget.playing
                    ? null
                    : widget.highlighted
                    ? container.withValues(alpha: 0.65)
                    : widget.preparing
                    ? container.withValues(alpha: 0.35)
                    : scheme.surfaceContainerLow,
                border: Border.all(
                  color: widget.playing
                      ? accent.withValues(alpha: 0.65)
                      : widget.highlighted
                      ? accent.withValues(alpha: 0.32)
                      : widget.preparing
                      ? accent.withValues(alpha: 0.38)
                      : scheme.outlineVariant.withValues(alpha: 0.75),
                  width: widget.playing ? 2.2 : 1.5,
                ),
                boxShadow: widget.playing
                    ? [
                        BoxShadow(
                          color: accent.withValues(alpha: 0.24),
                          blurRadius: 22,
                          spreadRadius: 2,
                        ),
                      ]
                    : [
                        BoxShadow(
                          color: scheme.shadow.withValues(alpha: 0.04),
                          blurRadius: 10,
                          offset: const Offset(0, 3),
                        ),
                      ],
              ),
              child: Center(
                child: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 220),
                  switchInCurve: Curves.easeOutCubic,
                  switchOutCurve: Curves.easeInCubic,
                  transitionBuilder: (child, anim) => ScaleTransition(
                    scale: Tween<double>(begin: 0.82, end: 1.0).animate(anim),
                    child: FadeTransition(opacity: anim, child: child),
                  ),
                  child: (!widget.playing && widget.preparing)
                      ? _JumpingDotsIndicator(
                          key: const ValueKey('preparing-dots'),
                          animation: _prepController,
                          color: accent,
                          secondaryColor: secondaryAccent,
                          dotSize: coreSize * 0.13,
                        )
                      : AnimatedScale(
                          key: const ValueKey('emblem-icon'),
                          scale: widget.playing ? 1.06 : 1.0,
                          duration: const Duration(milliseconds: 260),
                          curve: Curves.easeOutCubic,
                          child: Icon(
                            widget.icon,
                            size: coreSize * 0.48,
                            color: widget.playing || widget.highlighted
                                ? accent
                                : scheme.onSurfaceVariant.withValues(
                                    alpha: 0.5,
                                  ),
                          ),
                        ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _JumpingDotsIndicator extends StatelessWidget {
  const _JumpingDotsIndicator({
    super.key,
    required this.animation,
    required this.color,
    required this.secondaryColor,
    required this.dotSize,
  });

  final Animation<double> animation;
  final Color color;
  final Color secondaryColor;
  final double dotSize;

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: animation,
      builder: (context, _) {
        const cycles = 3.5;
        return Row(
          mainAxisSize: MainAxisSize.min,
          children: List.generate(3, (index) {
            final phase = (animation.value * cycles) - (index * 0.18);
            final local = phase - phase.floorToDouble();
            final jump = (phase >= 0 && local < 0.55)
                ? math.sin((local / 0.55) * math.pi)
                : 0.0;
            final dotColor = Color.lerp(secondaryColor, color, index / 2)!;

            return Padding(
              padding: EdgeInsets.symmetric(horizontal: dotSize * 0.34),
              child: Transform.translate(
                offset: Offset(0, -jump * dotSize * 1.15),
                child: Transform.scale(
                  scale: 1.0 + (jump * 0.18),
                  child: Container(
                    width: dotSize,
                    height: dotSize,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: dotColor.withValues(alpha: 0.45 + (jump * 0.55)),
                    ),
                  ),
                ),
              ),
            );
          }),
        );
      },
    );
  }
}

class _PulseRipplePainter extends CustomPainter {
  const _PulseRipplePainter({
    required this.progress,
    required this.coreRadius,
    required this.color,
    required this.secondaryColor,
  });

  final double progress;
  final double coreRadius;
  final Color color;
  final Color secondaryColor;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final maxRadius = size.width / 2 - 2;
    final span = (maxRadius - coreRadius).clamp(0.0, double.infinity);
    if (span <= 0) return;

    // 3 waves across the 3.2s playback duration with 2 staggered rings
    const cycles = 3.0;
    const offsets = [0.0, 0.5];
    for (var i = 0; i < offsets.length; i++) {
      final raw = (progress * cycles) + offsets[i];
      final waveT = raw - raw.floorToDouble();
      final eased = Curves.easeOut.transform(waveT);
      final radius = coreRadius + span * eased;
      final opacity = (1.0 - eased) * (i == 0 ? 0.36 : 0.26);
      if (opacity <= 0.01) continue;

      final ringColor = Color.lerp(color, secondaryColor, i == 0 ? 0.2 : 0.65)!;
      canvas.drawCircle(
        center,
        radius,
        Paint()
          ..color = ringColor.withValues(alpha: opacity * 0.35)
          ..style = PaintingStyle.fill,
      );
      canvas.drawCircle(
        center,
        radius,
        Paint()
          ..color = ringColor.withValues(alpha: opacity)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.0 * (1.0 - eased * 0.45),
      );
    }
  }

  @override
  bool shouldRepaint(covariant _PulseRipplePainter oldDelegate) =>
      oldDelegate.progress != progress ||
      oldDelegate.color != color ||
      oldDelegate.coreRadius != coreRadius;
}

class TonePlaybackButton extends StatelessWidget {
  const TonePlaybackButton({
    super.key,
    required this.playing,
    required this.enabled,
    required this.onPlay,
    required this.onStop,
    this.playLabel = 'Play sample',
    this.stopLabel = 'Stop sample',
    this.playIcon = Icons.play_arrow_rounded,
    this.stopIcon = Icons.stop_rounded,
    this.idleBackgroundColor,
    this.idleForegroundColor,
    this.stopBackgroundColor,
    this.stopForegroundColor,
    this.stopBorderSide,
  });

  final bool playing;
  final bool enabled;
  final VoidCallback onPlay;
  final VoidCallback onStop;
  final String playLabel;
  final String stopLabel;
  final IconData playIcon;
  final IconData stopIcon;
  final Color? idleBackgroundColor;
  final Color? idleForegroundColor;
  final Color? stopBackgroundColor;
  final Color? stopForegroundColor;
  final BorderSide? stopBorderSide;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final palette = theme.extension<ClinicalPalette>() ?? ClinicalPalette.light;

    return FilledButton.icon(
      onPressed: playing ? onStop : (enabled ? onPlay : null),
      style: FilledButton.styleFrom(
        animationDuration: const Duration(milliseconds: 240),
        backgroundColor: playing
            ? (stopBackgroundColor ?? scheme.errorContainer)
            : (idleBackgroundColor ?? palette.standardModeContainer),
        foregroundColor: playing
            ? (stopForegroundColor ?? scheme.onErrorContainer)
            : (idleForegroundColor ?? palette.onStandardModeContainer),
        side: playing ? stopBorderSide : null,
        minimumSize: const Size.fromHeight(50),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
      icon: AnimatedSwitcher(
        duration: const Duration(milliseconds: 200),
        transitionBuilder: (child, anim) => ScaleTransition(
          scale: anim,
          child: FadeTransition(opacity: anim, child: child),
        ),
        child: Icon(
          playing ? stopIcon : playIcon,
          key: ValueKey(playing ? stopIcon : playIcon),
        ),
      ),
      label: AnimatedSwitcher(
        duration: const Duration(milliseconds: 200),
        child: Text(
          playing ? stopLabel : playLabel,
          key: ValueKey(playing ? stopLabel : playLabel),
          style: const TextStyle(fontWeight: FontWeight.w700),
        ),
      ),
    );
  }
}

class StatusTag extends StatelessWidget {
  const StatusTag({
    super.key,
    required this.label,
    required this.bg,
    required this.fg,
    this.icon,
    this.allowWrap = false,
  });

  final String label;
  final bool allowWrap;
  final Color bg;
  final Color fg;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3.5),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 12, color: fg),
            const SizedBox(width: 4),
          ],
          Flexible(
            child: Text(
              label,
              maxLines: allowWrap ? null : 1,
              overflow: allowWrap
                  ? TextOverflow.visible
                  : TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.labelSmall?.copyWith(
                color: fg,
                fontWeight: FontWeight.w700,
                letterSpacing: 0.2,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class MetaTag extends StatelessWidget {
  const MetaTag({
    super.key,
    required this.icon,
    required this.label,
    this.allowWrap = false,
  });

  final IconData icon;
  final String label;
  final bool allowWrap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: scheme.surfaceContainerLow,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: scheme.onSurfaceVariant),
          const SizedBox(width: 5),
          Flexible(
            child: Text(
              label,
              maxLines: allowWrap ? null : 1,
              overflow: allowWrap
                  ? TextOverflow.visible
                  : TextOverflow.ellipsis,
              style: theme.textTheme.labelMedium?.copyWith(
                color: scheme.onSurfaceVariant,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class InitialsAvatar extends StatelessWidget {
  const InitialsAvatar({
    super.key,
    required this.name,
    this.size = 52,
    this.borderRadius = 16,
    this.placeholderIcon = Icons.person_outline_rounded,
  });

  final String? name;
  final double size;
  final double borderRadius;
  final IconData placeholderIcon;

  static String initialsFor(String name) {
    final parts = name.trim().split(RegExp(r'\s+'));
    if (parts.isEmpty || parts.first.isEmpty) return '?';
    if (parts.length == 1) return parts.first[0].toUpperCase();
    return '${parts.first[0]}${parts.last[0]}'.toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final clinical =
        theme.extension<ClinicalPalette>() ?? ClinicalPalette.light;
    final hasName = name != null && name!.trim().isNotEmpty;

    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        gradient: hasName ? clinical.brandGradient : null,
        color: hasName ? null : scheme.surfaceContainerLow,
        borderRadius: BorderRadius.circular(borderRadius),
        border: hasName
            ? null
            : Border.all(color: scheme.outlineVariant.withValues(alpha: 0.7)),
      ),
      child: hasName
          ? Text(
              initialsFor(name!),
              style: theme.textTheme.titleMedium?.copyWith(
                color: Colors.white,
                fontWeight: FontWeight.w800,
                fontSize: size * 0.34,
                letterSpacing: 0.4,
              ),
            )
          : Icon(
              placeholderIcon,
              color: scheme.onSurfaceVariant,
              size: size * 0.48,
            ),
    );
  }
}

class SimulationBanner extends StatelessWidget {
  const SimulationBanner({
    super.key,
    this.message =
        'Simulation — example assessment data. Nothing is saved to history.',
  });

  final String message;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final palette = theme.extension<ClinicalPalette>() ?? ClinicalPalette.light;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
      decoration: BoxDecoration(
        color: palette.simulationBanner,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          Icon(
            Icons.science_outlined,
            size: 18,
            color: palette.onSimulationBanner,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              message,
              style: theme.textTheme.bodySmall?.copyWith(
                color: palette.onSimulationBanner,
                fontWeight: FontWeight.w600,
                height: 1.35,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
