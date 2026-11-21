import 'dart:async';

import 'package:mobile_hearing_app/core/errors/user_message.dart';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:mobile_hearing_app/app/theme/app_theme.dart';
import 'package:mobile_hearing_app/services/audio/assessment/assessment_audio.dart';
import 'package:mobile_hearing_app/services/audio/assessment/assessment_assets.dart';
import 'package:mobile_hearing_app/services/audio/device_audio.dart';
import 'package:mobile_hearing_app/services/assessment_session.dart';
import 'package:mobile_hearing_app/pages/setup/environment_noise_check_page.dart';
import 'package:mobile_hearing_app/logic/assessment_shared/test_mode.dart';
import 'package:mobile_hearing_app/widgets/setup/setup_progress.dart';
import 'package:mobile_hearing_app/widgets/shared/clinical_ui_components.dart';

class HeadphoneSetupPage extends StatefulWidget {
  const HeadphoneSetupPage({super.key, this.audio, this.volumeOnly = false});

  final bool volumeOnly;

  final AssessmentAudio? audio;

  @override
  State<HeadphoneSetupPage> createState() => _HeadphoneSetupPageState();
}

class _HeadphoneSetupPageState extends State<HeadphoneSetupPage>
    with WidgetsBindingObserver {
  late final _player = AssessmentAudioSession(
    widget.audio ?? AudioPlayersAssessmentAudio(),
  );
  Timer? _timer;
  StreamSubscription<void>? _completion;
  bool _connected = false,
      _volumeStep = false,
      _played = false,
      _playing = false,
      _busy = false,
      _finishing = false,
      _polling = false;
  double _volume = 0;
  int? _volumeSteps;
  static const _deviceReadError =
      'Unable to read headphone connection or media volume. Check the device and retry.';
  int _volumeRevision = 0;
  bool _adjustingVolume = false;
  bool _foreground = true;
  String? _error;
  List<String> _devices = [];
  int _sampleRequest = 0;

  void _stopAudio() {
    ++_sampleRequest;
    unawaited(
      _player.stop().catchError((Object _) {
        if (mounted) {
          setState(
            () => _error =
                'Unable to stop audio. Leave setup and check the device.',
          );
        }
      }),
    );
    if (mounted) {
      setState(() {
        _playing = false;
        _busy = false;
      });
    }
  }

  @override
  void initState() {
    super.initState();
    _volumeStep = widget.volumeOnly;
    WidgetsBinding.instance.addObserver(this);
    _completion = _player.audio.toneCompleted.listen((_) {
      if (mounted) setState(() => _playing = false);
    });
    _poll();
    _timer = Timer.periodic(const Duration(milliseconds: 300), (_) => _poll());
  }

  Future<void> _poll() async {
    if (AssessmentSession.simulation) return;
    if (_polling) return;
    _polling = true;
    final revision = _volumeRevision;
    try {
      var connected = await DeviceAudio.connected();
      final devices = await DeviceAudio.outputs();
      if (widget.volumeOnly) {
        connected =
            connected &&
            devices.length == 1 &&
            devices.contains(AssessmentSession.headphones);
        if (connected && AssessmentSession.headphoneIdentity != null) {
          connected =
              await DeviceAudio.identity(AssessmentSession.headphones!) ==
              AssessmentSession.headphoneIdentity;
        }
      }
      final volume = await DeviceAudio.volume();
      final steps = await DeviceAudio.volumeSteps();
      if (!mounted) return;
      if (!connected && _playing) await _player.stop();
      if (!mounted) return;
      setState(() {
        _connected =
            connected &&
            (!widget.volumeOnly ||
                devices.contains(AssessmentSession.headphones));
        _devices = devices;
        _volumeSteps = steps;
        if (_error == _deviceReadError) _error = null;
        if (!_adjustingVolume && revision == _volumeRevision) _volume = volume;
        if (!connected) {
          if (widget.volumeOnly) {
            _error = 'Reconnect ${AssessmentSession.headphones} to continue.';
          }
          _playing = false;
          _played = false;
        } else if (_error ==
            'Reconnect ${AssessmentSession.headphones} to continue.') {
          _error = null;
        }
      });
    } catch (_) {
      if (mounted) {
        setState(() => _error = _deviceReadError);
      }
    } finally {
      _polling = false;
    }
  }

  Future<void> _play() async {
    if (_busy || _playing) return;
    final request = ++_sampleRequest;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      try {
        await rootBundle.load(AssessmentAssets.bundlePath('tone_1000.wav'));
      } catch (_) {
        throw const UserMessage(
          'Sample audio is missing. Update the app and try again.',
        );
      }
      if (!await DeviceAudio.connected()) {
        throw const UserMessage('Connect your headphones.');
      }
      if (widget.volumeOnly) {
        final devices = await DeviceAudio.outputs();
        final identity = await DeviceAudio.identity(
          AssessmentSession.headphones!,
        );
        if (devices.length != 1 ||
            !devices.contains(AssessmentSession.headphones) ||
            (AssessmentSession.headphoneIdentity != null &&
                identity != AssessmentSession.headphoneIdentity)) {
          throw UserMessage(
            'Reconnect ${AssessmentSession.headphones} to continue.',
          );
        }
      }
      if (!mounted || !_foreground || request != _sampleRequest) return;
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
      if (!played || request != _sampleRequest) return;
      if (mounted) {
        setState(() {
          _playing = true;
          _played = true;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(
          () => _error = errorMessage(
            e,
            fallback: 'The sample could not play. Try again.',
          ),
        );
      }
    } finally {
      if (mounted && request == _sampleRequest) setState(() => _busy = false);
    }
  }

  Future<void> _setVolume(double value) async {
    _adjustingVolume = true;
    ++_volumeRevision;
    try {
      await DeviceAudio.setVolume(value);
      final actual = await DeviceAudio.volume();
      if (mounted) setState(() => _volume = actual);
    } catch (_) {
      if (mounted) {
        setState(() => _error = 'Unable to adjust media volume. Retry.');
      }
    } finally {
      _adjustingVolume = false;
      ++_volumeRevision;
    }
  }

  void _back() {
    unawaited(_player.stop());
    if (widget.volumeOnly) {
      Navigator.pop(context);
    } else if (_volumeStep) {
      setState(() {
        _volumeStep = false;
        _playing = false;
        _played = false;
      });
    } else {
      Navigator.pushReplacement(
        context,
        MaterialPageRoute<void>(
          builder: (_) => NoiseCheckScreen(
            mode: TestMode.standard,
            setup: true,
            simulation: AssessmentSession.simulation,
          ),
        ),
      );
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _foreground = state == AppLifecycleState.resumed;
    if (state != AppLifecycleState.resumed) {
      _stopAudio();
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
    unawaited(_completion?.cancel());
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
    final canFinishVolume = _connected && _played && !_finishing;

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _back();
      },
      child: Scaffold(
        backgroundColor: scheme.surface,
        appBar: AppBar(
          leadingWidth: 64,
          leading: CircleBackButton(onTap: _back),
          title: Text(
            widget.volumeOnly ? 'Change participant' : 'Setup',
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
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                  SetupProgress(
                    step: widget.volumeOnly ? 2 : (_volumeStep ? 4 : 3),
                    totalSteps: widget.volumeOnly ? 2 : 4,
                    label: _volumeStep
                        ? 'Volume Calibration'
                        : 'Headphones Connection',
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

                  // STEP 3: CONNECT HEADPHONES
                  if (!_volumeStep) ...[
                    SectionHeader(
                      title: 'DEVICE CONNECTION',
                      accentColor: clinical.standardMode,
                    ),
                    const SizedBox(height: 10),
                    AccentCard(
                      accentGradient: _connected
                          ? clinical.brandGradient
                          : null,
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
                                    ? clinical.standardMode.withValues(
                                        alpha: 0.2,
                                      )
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
                              Expanded(
                                child: Text(
                                  'Sample Tone Calibration',
                                  style: theme.textTheme.titleSmall?.copyWith(
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              StatusTag(
                                label: (_playing || _busy)
                                    ? 'Playing'
                                    : _played
                                    ? 'Ready'
                                    : '1000 Hz',
                                bg: (_playing || _busy)
                                    ? scheme.secondaryContainer
                                    : _played
                                    ? clinical.standardModeContainer
                                    : scheme.surfaceContainerLow,
                                fg: (_playing || _busy)
                                    ? scheme.onSecondaryContainer
                                    : _played
                                    ? clinical.onStandardModeContainer
                                    : scheme.onSurfaceVariant,
                              ),
                            ],
                          ),
                          const SizedBox(height: 14),
                          if (widget.volumeOnly &&
                              AssessmentSession.headphones != null) ...[
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 10,
                              ),
                              decoration: BoxDecoration(
                                color: _connected
                                    ? clinical.standardModeContainer
                                          .withValues(alpha: 0.6)
                                    : scheme.errorContainer.withValues(
                                        alpha: 0.45,
                                      ),
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(
                                  color: _connected
                                      ? clinical.standardMode.withValues(
                                          alpha: 0.22,
                                        )
                                      : scheme.error.withValues(alpha: 0.3),
                                ),
                              ),
                              child: Row(
                                children: [
                                  Icon(
                                    _connected
                                        ? Icons.headphones_rounded
                                        : Icons.headset_off_rounded,
                                    size: 18,
                                    color: _connected
                                        ? clinical.standardMode
                                        : scheme.error,
                                  ),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: Text(
                                      AssessmentSession.headphones!,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: theme.textTheme.labelLarge
                                          ?.copyWith(
                                            fontWeight: FontWeight.w700,
                                            color: _connected
                                                ? clinical
                                                      .onStandardModeContainer
                                                : scheme.onErrorContainer,
                                          ),
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  StatusTag(
                                    label: _connected
                                        ? 'Connected'
                                        : 'Reconnect',
                                    bg: _connected
                                        ? scheme.surfaceContainerLowest
                                        : scheme.errorContainer,
                                    fg: _connected
                                        ? clinical.onStandardModeContainer
                                        : scheme.onErrorContainer,
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 14),
                          ],
                          Text(
                            'Play the temporary sample tone. Start low and adjust the phone media volume until it is comfortable. A voice sample will replace this tone later.',
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: scheme.onSurfaceVariant,
                              height: 1.4,
                            ),
                          ),
                          const SizedBox(height: 16),

                          // Unified pulsing headphones tone-playing emblem
                          Center(
                            child: TonePlaybackEmblem(
                              playing: _playing || _busy,
                              highlighted: _played,
                              size: 132,
                            ),
                          ),
                          const SizedBox(height: 10),
                          AnimatedSwitcher(
                            duration: const Duration(milliseconds: 220),
                            switchInCurve: Curves.easeOutCubic,
                            switchOutCurve: Curves.easeInCubic,
                            child: Text(
                              (_playing || _busy)
                                  ? 'Playing Tone...'
                                  : _played
                                  ? 'Sample finished. Adjust volume or play again.'
                                  : 'Tap Play sample to hear the 1000 Hz tone.',
                              key: ValueKey('${_playing || _busy}:$_played'),
                              textAlign: TextAlign.center,
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: (_playing || _busy) || _played
                                    ? scheme.onSurface
                                    : scheme.onSurfaceVariant,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                          const SizedBox(height: 14),

                          TonePlaybackButton(
                            playing: _playing || _busy,
                            enabled: _connected,
                            onPlay: _play,
                            onStop: _stopAudio,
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
                                        divisions: _volumeSteps,
                                        label: '${(_volume * 100).round()}%',
                                        onChangeStart: _connected
                                            ? (_) {
                                                _adjustingVolume = true;
                                                ++_volumeRevision;
                                              }
                                            : null,
                                        onChangeEnd: _connected
                                            ? _setVolume
                                            : null,
                                        onChanged: _connected
                                            ? (v) => setState(() => _volume = v)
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
                      label: 'Continue to Home',
                      icon: Icons.check_circle_outline_rounded,
                      onPressed: () async {
                        if (_finishing) return;
                        setState(() => _finishing = true);
                        try {
                          await _player.stop();
                          if (!await DeviceAudio.connected() ||
                              !context.mounted) {
                            return;
                          }
                          final outputs = await DeviceAudio.outputs();
                          final device = widget.volumeOnly
                              ? AssessmentSession.headphones
                              : (outputs.length == 1 ? outputs.single : null);
                          if (device == null || !outputs.contains(device)) {
                            if (mounted) {
                              setState(
                                () => _error = widget.volumeOnly
                                    ? 'Reconnect the original headphones to continue.'
                                    : 'Connect only the headphones you will use, then retry.',
                              );
                            }
                            return;
                          }
                          final identity = await DeviceAudio.identity(device);
                          if (widget.volumeOnly &&
                              AssessmentSession.headphoneIdentity != null &&
                              identity != AssessmentSession.headphoneIdentity) {
                            if (mounted) {
                              setState(
                                () => _error = 'Reconnect the original headphones to continue.',
                              );
                            }
                            return;
                          }
                          final actual = await DeviceAudio.volume();
                          if (!context.mounted) return;
                          AssessmentSession.recordSetup(device, actual);
                          AssessmentSession.headphoneIdentity = identity;
                          AssessmentSession.ready = true;
                          Navigator.pushNamedAndRemoveUntil(
                            context,
                            '/home',
                            (_) => false,
                          );
                        } finally {
                          if (mounted) setState(() => _finishing = false);
                        }
                      },
                    ),
                  ],
                  if (_error != null) ...[
                    const SizedBox(height: 16),
                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: scheme.errorContainer.withValues(alpha: 0.5),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: scheme.error.withValues(alpha: 0.35),
                        ),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            Icons.error_outline_rounded,
                            color: scheme.error,
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              _error!,
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: scheme.onErrorContainer,
                                fontWeight: FontWeight.w600,
                                height: 1.35,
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
                  ],
                ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
