import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:mobile_hearing_app/app/theme/app_theme.dart';
import 'package:mobile_hearing_app/services/audio/assessment/assessment_audio.dart';
import 'package:mobile_hearing_app/services/audio/device_audio.dart';
import 'package:mobile_hearing_app/services/assessment_session.dart';
import 'package:mobile_hearing_app/widgets/setup/setup_progress.dart';
import 'package:mobile_hearing_app/widgets/shared/clinical_ui_components.dart';

class HeadphoneSetupPage extends StatefulWidget {
  const HeadphoneSetupPage({super.key});

  @override
  State<HeadphoneSetupPage> createState() => _HeadphoneSetupPageState();
}

class _HeadphoneSetupPageState extends State<HeadphoneSetupPage>
    with WidgetsBindingObserver {
  final _player = AssessmentAudioSession(AudioPlayersAssessmentAudio());
  Timer? _timer;
  bool _connected = false,
      _volumeStep = false,
      _played = false,
      _playing = false,
      _busy = false,
      _polling = false;
  double _volume = 0;
  bool _foreground = true;
  String? _error;
  List<String> _devices = [];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _poll();
    _timer = Timer.periodic(const Duration(milliseconds: 300), (_) => _poll());
  }

  Future<void> _poll() async {
    if (AssessmentSession.simulation) return;
    if (_polling) return;
    _polling = true;
    try {
      final connected = await DeviceAudio.connected();
      final devices = await DeviceAudio.outputs();
      final volume = await DeviceAudio.volume();
      if (!mounted) return;
      if (!connected && _playing) await _player.stop();
      if (!mounted) return;
      setState(() {
        _connected = connected;
        _devices = devices;
        _volume = volume;
        if (!connected) {
          _playing = false;
          _played = false;
        }
      });
    } catch (_) {
      if (mounted) {
        setState(
          () => _error = 'Unable to read headphone connection or media volume. Check the device and retry.',
        );
      }
    } finally {
      _polling = false;
    }
  }

  Future<void> _play() async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      if (_playing) {
        await _player.stop();
        if (mounted) setState(() => _playing = false);
      } else {
        await rootBundle.load('assets/tone_1000.wav');
        if (!await DeviceAudio.connected()) throw StateError('Disconnected');
        if (!mounted || !_foreground) return;
        final played = await _player.run((isCurrent) async {
          if (isCurrent()) {
            await _player.audio.playTone(
              'tone_1000.wav',
              0.4,
              0,
              isCurrent: isCurrent,
            );
          }
        });
        if (!played) return;
        if (mounted) {
          setState(() {
            _playing = true;
            _played = true;
          });
        }
      }
    } catch (_) {
      if (mounted) {
        setState(
          () => _error = 'Sample audio is unavailable or playback failed. Ask the project maintainer to supply the sample, then retry.',
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _foreground = state == AppLifecycleState.resumed;
    if (state != AppLifecycleState.resumed) {
      unawaited(_player.stop());
      if (mounted) {
        setState(() {
          _playing = false;
          _played = false;
        });
      }
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    unawaited(_player.close());
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final clinical =
        theme.extension<ClinicalPalette>() ?? ClinicalPalette.light;
    final canFinishVolume = _connected && _played && !_busy;

    return Scaffold(
      backgroundColor: scheme.surface,
      appBar: AppBar(
        leadingWidth: 64,
        leading: CircleBackButton(
          onTap: _volumeStep
              ? () {
                  _player.stop();
                  setState(() {
                    _volumeStep = false;
                    _playing = false;
                    _played = false;
                  });
                }
              : null,
        ),
        title: Text(
          'Setup',
          style: const TextStyle(fontWeight: FontWeight.w700),
        ),
        backgroundColor: Colors.transparent,
        elevation: 0,
        actions: [
          if (AssessmentSession.simulation)
            Padding(
              padding: const EdgeInsets.only(right: 12),
              child: TextButton.icon(
                onPressed: () {
                  if (!_volumeStep) {
                    setState(() => _volumeStep = true);
                  } else {
                    AssessmentSession.ready = true;
                    Navigator.pushNamedAndRemoveUntil(
                      context,
                      '/home',
                      (_) => false,
                    );
                  }
                },
                icon: const Icon(Icons.skip_next_rounded, size: 20),
                label: const Text('Skip'),
              ),
            ),
        ],
      ),
      body: SafeArea(
        child: Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 480),
            child: ListView(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
              children: [
                SetupProgress(
                  step: _volumeStep ? 4 : 3,
                  label: _volumeStep ? 'Volume Calibration' : 'Headphones Connection',
                ),
                const SizedBox(height: 16),

                if (AssessmentSession.simulation) ...[
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 11,
                    ),
                    decoration: BoxDecoration(
                      color: clinical.simulationBanner,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          Icons.science_outlined,
                          size: 18,
                          color: clinical.onSimulationBanner,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            'Simulation — connection and volume setup may be skipped. No setup sample is required.',
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: clinical.onSimulationBanner,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                ],

                if (_error != null) ...[
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: scheme.errorContainer.withValues(alpha: 0.45),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: scheme.error.withValues(alpha: 0.35),
                      ),
                    ),
                    child: Row(
                      children: [
                        Icon(Icons.error_outline_rounded, color: scheme.error),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            _error!,
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: scheme.onErrorContainer,
                            ),
                          ),
                        ),
                        TextButton(
                          onPressed: () {
                            setState(() => _error = null);
                            _poll();
                          },
                          child: const Text('Retry'),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                ],

                // STEP 3: CONNECT HEADPHONES
                if (!_volumeStep) ...[
                  SectionHeader(
                    title: 'DEVICE CONNECTION',
                    accentColor: clinical.standardMode,
                  ),
                  const SizedBox(height: 10),
                  AccentCard(
                    accentGradient: _connected ? clinical.brandGradient : null,
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      children: [
                        StatusTag(
                          label: _connected
                              ? 'AUDIO OUTPUT READY'
                              : 'WAITING FOR HEADPHONES',
                          icon: _connected
                              ? Icons.check_circle_rounded
                              : Icons.sync_rounded,
                          bg: _connected
                              ? clinical.standardModeContainer
                              : scheme.surfaceContainerLow,
                          fg: _connected
                              ? clinical.onStandardModeContainer
                              : scheme.onSurfaceVariant,
                        ),
                        const SizedBox(height: 20),

                        AnimatedContainer(
                          duration: const Duration(milliseconds: 250),
                          width: 92,
                          height: 92,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: _connected
                                ? clinical.standardModeContainer
                                : scheme.surfaceContainerLow,
                            border: Border.all(
                              color: _connected
                                  ? clinical.standardMode.withValues(alpha: 0.2)
                                  : scheme.outlineVariant.withValues(
                                      alpha: 0.6,
                                    ),
                            ),
                          ),
                          child: Icon(
                            _connected
                                ? Icons.headphones_rounded
                                : Icons.headphones_outlined,
                            size: 44,
                            color: _connected
                                ? clinical.standardMode
                                : scheme.onSurfaceVariant,
                          ),
                        ),
                        const SizedBox(height: 18),

                        Text(
                          _connected
                              ? 'Headphones connected'
                              : 'Connect your headphones',
                          textAlign: TextAlign.center,
                          style: theme.textTheme.titleLarge?.copyWith(
                            fontWeight: FontWeight.w800,
                            letterSpacing: -0.3,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'Use wired, USB, or Bluetooth headphones or earbuds. Put them on before continuing.',
                          textAlign: TextAlign.center,
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: scheme.onSurfaceVariant,
                            height: 1.4,
                          ),
                        ),

                        if (_devices.isNotEmpty) ...[
                          const SizedBox(height: 18),
                          for (final device in _devices)
                            Padding(
                              padding: const EdgeInsets.only(top: 8),
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 14,
                                  vertical: 11,
                                ),
                                decoration: BoxDecoration(
                                  color: clinical.standardModeContainer
                                      .withValues(alpha: 0.65),
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Row(
                                  children: [
                                    Icon(
                                      Icons.check_circle_rounded,
                                      size: 20,
                                      color: clinical.standardMode,
                                    ),
                                    const SizedBox(width: 10),
                                    Expanded(
                                      child: Text(
                                        device,
                                        style: theme.textTheme.titleSmall
                                            ?.copyWith(
                                              fontWeight: FontWeight.w700,
                                              color: clinical
                                                  .onStandardModeContainer,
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
                  const SizedBox(height: 26),

                  GradientActionButton(
                    enabled: _connected,
                    label: 'I am wearing them — Continue',
                    icon: Icons.arrow_forward_rounded,
                    onPressed: () => setState(() => _volumeStep = true),
                  ),
                ],

                // STEP 4: SET COMFORTABLE VOLUME
                if (_volumeStep) ...[
                  SectionHeader(
                    title: 'AUDIO CALIBRATION',
                    accentColor: scheme.secondary,
                  ),
                  const SizedBox(height: 10),
                  AccentCard(
                    accentGradient: clinical.brandGradient,
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Row(
                          children: [
                            Container(
                              width: 48,
                              height: 48,
                              decoration: BoxDecoration(
                                color: scheme.secondaryContainer,
                                borderRadius: BorderRadius.circular(14),
                                border: Border.all(
                                  color: scheme.secondary.withValues(
                                    alpha: 0.16,
                                  ),
                                ),
                              ),
                              child: Icon(
                                Icons.volume_up_rounded,
                                color: scheme.secondary,
                                size: 24,
                              ),
                            ),
                            const SizedBox(width: 14),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Sample Tone Calibration',
                                    style: theme.textTheme.titleMedium
                                        ?.copyWith(fontWeight: FontWeight.w800),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    '1000 Hz reference audio',
                                    style: theme.textTheme.bodySmall?.copyWith(
                                      color: scheme.onSurfaceVariant,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            if (_played)
                              StatusTag(
                                label: 'Tested',
                                bg: clinical.standardModeContainer,
                                fg: clinical.onStandardModeContainer,
                              ),
                          ],
                        ),
                        const SizedBox(height: 14),
                        Text(
                          'Play the temporary sample tone. Start low and adjust the phone media volume until it is comfortable. A voice sample will replace this tone later.',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: scheme.onSurfaceVariant,
                            height: 1.4,
                          ),
                        ),
                        const SizedBox(height: 16),

                        FilledButton.tonalIcon(
                          onPressed: _connected && !_busy ? _play : null,
                          style: FilledButton.styleFrom(
                            backgroundColor: _playing
                                ? scheme.secondaryContainer
                                : clinical.standardModeContainer,
                            foregroundColor: _playing
                                ? scheme.onSecondaryContainer
                                : clinical.onStandardModeContainer,
                            minimumSize: const Size.fromHeight(48),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                          icon: Icon(
                            _playing
                                ? Icons.stop_rounded
                                : Icons.play_arrow_rounded,
                          ),
                          label: Text(
                            _playing ? 'Stop sample' : 'Play sample tone',
                            style: const TextStyle(fontWeight: FontWeight.w700),
                          ),
                        ),
                        const SizedBox(height: 18),

                        Container(
                          padding: const EdgeInsets.fromLTRB(14, 12, 14, 8),
                          decoration: BoxDecoration(
                            color: scheme.surfaceContainerLow,
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: Column(
                            children: [
                              Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  Text(
                                    'Media volume',
                                    style: theme.textTheme.labelMedium
                                        ?.copyWith(
                                          fontWeight: FontWeight.w700,
                                          color: scheme.onSurfaceVariant,
                                        ),
                                  ),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 10,
                                      vertical: 2,
                                    ),
                                    decoration: BoxDecoration(
                                      color: scheme.surfaceContainerLowest,
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                    child: Text(
                                      '${(_volume * 100).round()}%',
                                      style: theme.textTheme.labelMedium
                                          ?.copyWith(
                                            fontWeight: FontWeight.w800,
                                            color: scheme.primary,
                                          ),
                                    ),
                                  ),
                                ],
                              ),
                              Row(
                                children: [
                                  Icon(
                                    Icons.volume_mute_rounded,
                                    size: 20,
                                    color: scheme.onSurfaceVariant,
                                  ),
                                  Expanded(
                                    child: Slider(
                                      value: _volume.clamp(0, 1),
                                      label: '${(_volume * 100).round()}%',
                                      onChanged: _connected
                                          ? (v) async {
                                              try {
                                                await DeviceAudio.setVolume(v);
                                                if (mounted) {
                                                  setState(() => _volume = v);
                                                }
                                              } catch (_) {
                                                if (mounted) {
                                                  setState(
                                                    () => _error = 'Unable to adjust media volume. Retry.',
                                                  );
                                                }
                                              }
                                            }
                                          : null,
                                    ),
                                  ),
                                  Icon(
                                    Icons.volume_up_rounded,
                                    size: 20,
                                    color: scheme.onSurfaceVariant,
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 26),

                  GradientActionButton(
                    enabled: canFinishVolume,
                    label: 'The sound is comfortable — Go to Home',
                    icon: Icons.check_circle_outline_rounded,
                    onPressed: () async {
                      await _player.stop();
                      if (!await DeviceAudio.connected() || !context.mounted) {
                        return;
                      }
                      AssessmentSession.ready = true;
                      Navigator.pushNamedAndRemoveUntil(
                        context,
                        '/home',
                        (_) => false,
                      );
                    },
                  ),
                  const SizedBox(height: 10),
                  OutlinedButton(
                    onPressed: () {
                      _player.stop();
                      setState(() {
                        _volumeStep = false;
                        _played = false;
                        _playing = false;
                      });
                    },
                    style: OutlinedButton.styleFrom(
                      backgroundColor: scheme.surfaceContainerLowest,
                      minimumSize: const Size.fromHeight(48),
                      side: BorderSide(color: scheme.outlineVariant),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    child: Text(
                      'Back to headphone check',
                      style: theme.textTheme.titleSmall?.copyWith(
                        color: scheme.onSurface,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
