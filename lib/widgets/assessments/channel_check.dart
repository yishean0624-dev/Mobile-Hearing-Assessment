import 'package:flutter/material.dart';

class ChannelCheck extends StatelessWidget {
  const ChannelCheck({
    super.key,
    required this.right,
    required this.playing,
    required this.busy,
    required this.started,
    required this.enabled,
    required this.resume,
    required this.device,
    required this.genericUsb,
    required this.error,
    required this.onPlay,
    required this.onStop,
    required this.onConfirm,
  });

  final bool right, playing, busy, started, enabled, resume;
  final String device;
  final bool genericUsb;
  final String? error;
  final VoidCallback onPlay, onStop, onConfirm;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final ear = right ? 'right' : 'left';
    final active = busy || playing;
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 440),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Icon(
                Icons.headphones_rounded,
                color: theme.colorScheme.primary,
                size: 56,
              ),
              const SizedBox(height: 16),
              Text(
                'Check your $ear ear',
                textAlign: TextAlign.center,
                style: theme.textTheme.headlineSmall,
              ),
              const SizedBox(height: 8),
              Text(
                device,
                textAlign: TextAlign.center,
                style: theme.textTheme.titleSmall,
              ),
              const SizedBox(height: 24),
              if (genericUsb)
                const Text(
                  'Check that earphones are plugged into the USB adapter before playing.',
                ),

              Text(
                'Play the sample. Confirm only if you hear it in your $ear ear alone. '
                'If the sound is missing or on the wrong side, check your earphones and try again.',
              ),
              const SizedBox(height: 16),
              if (error != null)
                Text(error!, style: TextStyle(color: theme.colorScheme.error))
              else
                Semantics(
                  liveRegion: true,
                  child: Text(
                    busy
                        ? 'Preparing sound…'
                        : playing
                        ? 'Playing in the $ear ear'
                        : started
                        ? 'Sample played'
                        : 'Ready',
                  ),
                ),
              const SizedBox(height: 16),
              OutlinedButton.icon(
                icon: Icon(
                  active ? Icons.stop_rounded : Icons.play_arrow_rounded,
                ),
                onPressed: active
                    ? onStop
                    : enabled
                    ? onPlay
                    : null,
                label: Text(active ? 'Stop' : 'Play $ear sample'),
              ),
              const SizedBox(height: 12),
              FilledButton(
                onPressed: enabled && started && !busy && error == null
                    ? onConfirm
                    : null,
                child: Text(
                  right
                      ? 'Heard right only — ${resume ? "Continue" : "Start test"}'
                      : 'Heard left only — Check right',
                  textAlign: TextAlign.center,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
