import 'package:flutter/material.dart';

/// Displays microphone software levels; this is not a calibrated SPL meter.
class EnvironmentNoiseMeter extends StatelessWidget {
  final double? reading;
  final double limit;
  final double progress;
  final String message;
  final bool complete;
  const EnvironmentNoiseMeter({
    super.key,
    required this.reading,
    required this.limit,
    required this.progress,
    required this.message,
    required this.complete,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final loud = reading != null && reading! > limit;
    final quiet = reading != null && !loud;
    final color = loud ? scheme.error : scheme.primary;
    final remaining = ((1 - progress) * 5).clamp(0, 5);
    final maximum = (limit + 30).clamp(60.0, 150.0);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'Find a quiet place',
          style: theme.textTheme.headlineMedium?.copyWith(
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          'Keep your phone nearby and stay quiet. We’ll continue after 5 seconds below the noise limit.',
          style: theme.textTheme.bodyLarge?.copyWith(
            color: scheme.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: 24),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      complete
                          ? Icons.check_circle_outline
                          : quiet
                          ? Icons.graphic_eq
                          : Icons.hearing_outlined,
                      color: color,
                    ),
                    const SizedBox(width: 8),
                    Flexible(
                      child: Text(
                        complete
                            ? 'Check complete'
                            : reading == null
                            ? 'Waiting for sound reading'
                            : loud
                            ? 'Environment is too loud'
                            : 'Within the noise limit',
                        style: theme.textTheme.titleMedium?.copyWith(
                          color: color,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 24),
                Semantics(
                  liveRegion: false,
                  label: 'Current microphone level',
                  value: reading == null
                      ? 'Unavailable'
                      : reading!.toStringAsFixed(1),
                  child: Text(
                    reading == null ? '—' : reading!.toStringAsFixed(1),
                    style: theme.textTheme.displayLarge?.copyWith(
                      fontWeight: FontWeight.w700,
                      color: color,
                    ),
                  ),
                ),
                Text(
                  'dB · microphone reading',
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: scheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 28),
                LayoutBuilder(
                  builder: (context, constraints) => Column(
                    children: [
                      SizedBox(
                        height: 40,
                        child: Stack(
                          clipBehavior: Clip.none,
                          children: [
                            Positioned(
                              left: 0,
                              right: 0,
                              top: 12,
                              child: ClipRRect(
                                borderRadius: BorderRadius.circular(8),
                                child: LinearProgressIndicator(
                                  value: reading == null
                                      ? 0
                                      : (reading! / maximum).clamp(0, 1),
                                  minHeight: 16,
                                  backgroundColor:
                                      scheme.surfaceContainerHighest,
                                  color: color,
                                  semanticsLabel: 'Environment noise meter',
                                ),
                              ),
                            ),
                            Positioned(
                              left: (constraints.maxWidth * limit / maximum)
                                  .clamp(0, constraints.maxWidth - 2),
                              top: 4,
                              child: Container(
                                width: 2,
                                height: 32,
                                color: scheme.onSurface,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text('0'),
                          Text('Limit ${limit.toStringAsFixed(0)}'),
                          Text(maximum.toStringAsFixed(0)),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 24),
                const Divider(),
                const SizedBox(height: 16),
                Row(
                  children: [
                    SizedBox(
                      width: 48,
                      height: 48,
                      child: CircularProgressIndicator(
                        value: progress,
                        strokeWidth: 5,
                        backgroundColor: scheme.surfaceContainerHighest,
                        color: color,
                        semanticsLabel: 'Quiet time progress',
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            complete
                                ? 'Ready to continue'
                                : quiet
                                ? '${remaining.toStringAsFixed(1)} seconds remaining'
                                : '5 quiet seconds needed',
                            style: theme.textTheme.titleMedium,
                          ),
                          Text(
                            loud
                                ? 'The timer restarts when the room is quiet.'
                                : reading == null
                                ? 'The timer starts with a usable reading.'
                                : 'Keep the environment quiet.',
                            style: theme.textTheme.bodySmall,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),
        Text(
          message,
          textAlign: TextAlign.center,
          style: theme.textTheme.bodyMedium?.copyWith(
            color: scheme.onSurfaceVariant,
          ),
        ),
      ],
    );
  }
}
