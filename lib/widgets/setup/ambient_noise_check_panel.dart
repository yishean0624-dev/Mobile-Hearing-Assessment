import 'dart:async';

import 'package:flutter/material.dart';
import 'package:mobile_hearing_app/app/theme/app_theme.dart';
import 'package:mobile_hearing_app/services/audio/ambient/ambient_microphone.dart';
import 'package:mobile_hearing_app/services/audio/ambient/ambient_noise_service.dart';
import 'package:mobile_hearing_app/widgets/setup/environment_noise_meter.dart';
import 'package:mobile_hearing_app/widgets/shared/clinical_ui_components.dart';
import 'package:permission_handler/permission_handler.dart';

/// Reusable ambient room-noise verification panel backed by [AmbientNoiseService]
/// and [EnvironmentNoiseMeter].
class AmbientNoiseCheckPanel extends StatefulWidget {
  const AmbientNoiseCheckPanel({
    super.key,
    this.noiseService,
    required this.completedMessage,
    this.completionDelay = const Duration(milliseconds: 800),
    this.onComplete,
    this.onLoudChanged,
    this.showGuidanceTip = true,
  });

  final AmbientNoiseService? noiseService;
  final String completedMessage;
  final Duration completionDelay;
  final Future<void> Function()? onComplete;
  final ValueChanged<bool>? onLoudChanged;
  final bool showGuidanceTip;

  @override
  State<AmbientNoiseCheckPanel> createState() => AmbientNoiseCheckPanelState();
}

class AmbientNoiseCheckPanelState extends State<AmbientNoiseCheckPanel>
    with WidgetsBindingObserver {
  late final AmbientNoiseService _noise;
  double? _db;
  double _progress = 0;
  String _message = 'Requesting microphone access...';
  AmbientInputDevice? _preferredInput;
  AmbientInputDevice? _phoneInput;
  bool _switchingToPhone = false;
  bool _hasInputPacket = false;
  Timer? _tick, _completionTimer;
  int _ticksWithoutReading = 0, _generation = 0;
  bool _starting = false,
      _running = false,
      _complete = false,
      _canRetry = false,
      _lastLoud = false;

  @override
  void initState() {
    super.initState();
    _noise = widget.noiseService ?? AmbientNoiseService();
    WidgetsBinding.instance.addObserver(this);
    _start();
  }

  void _notifyLoud(double? db) {
    final loud = db != null && db > AmbientNoiseService.maxAcceptableNoiseDb;
    if (loud != _lastLoud) {
      _lastLoud = loud;
      widget.onLoudChanged?.call(loud);
    }
  }

  /// Cancels any active timers and stops microphone capture.
  Future<void> stop() async {
    ++_generation;
    _tick?.cancel();
    _completionTimer?.cancel();
    _notifyLoud(null);
    await _noise.stopListening();
  }

  void _fail(String message) {
    if (!mounted) return;
    ++_generation;
    _tick?.cancel();
    _completionTimer?.cancel();
    _stopNoise();
    _notifyLoud(null);
    setState(() {
      _running = false;
      _starting = false;
      _complete = false;
      _progress = 0;
      _db = null;
      _canRetry = true;
      _message = message;
    });
  }

  void _stopNoise({bool reportFailure = true}) {
    unawaited(
      _noise.stopListening().catchError((Object _) {
        if (!mounted || !reportFailure) return;
        ++_generation;
        _tick?.cancel();
        _completionTimer?.cancel();
        _notifyLoud(null);
        setState(() {
          _running = false;
          _starting = false;
          _complete = false;
          _progress = 0;
          _db = null;
          _canRetry = true;
          _message =
              'Unable to release the microphone. Exit the assessment and check the device.';
        });
      }),
    );
  }

  Future<void> _finalizeCompletion(int generation) async {
    try {
      await _noise.stopListening();
    } catch (_) {
      if (mounted && generation == _generation) {
        _fail('Unable to release microphone routing. Exit and retry.');
      }
      return;
    }
    if (!mounted || !_complete || generation != _generation) return;
    await widget.onComplete?.call();
  }

  Future<void> _start() async {
    final generation = ++_generation;
    _tick?.cancel();
    _completionTimer?.cancel();
    _notifyLoud(null);
    setState(() {
      _starting = true;
      _running = false;
      _complete = false;
      _canRetry = false;
      _db = null;
      _progress = 0;
      _ticksWithoutReading = 0;
      _hasInputPacket = false;
      _message = 'Requesting microphone access...';
    });
    if (_noise.supportsInputSelection && _preferredInput == null) {
      try {
        final devices = await _noise.inputs();
        if (!mounted || generation != _generation) return;
        _phoneInput = devices
            .where((device) => device.kind.startsWith('Phone'))
            .firstOrNull;
        if (_phoneInput == null) {
          _fail(
            'No phone microphone is available. Check microphone access and retry.',
          );
          return;
        }
        _preferredInput = _phoneInput;
      } catch (_) {
        if (mounted && generation == _generation) {
          _fail('Unable to find the phone microphone. Please retry.');
        }
        return;
      }
    }
    final started = await _noise.startListening(
      (value) {
        if (!mounted || generation != _generation || _complete) return;
        _notifyLoud(value);
        setState(() {
          _db = value;
          _hasInputPacket = true;
          _ticksWithoutReading = 0;
        });
      },
      (message) {
        if (mounted && generation == _generation) _fail(message);
      },
      preferredInputId: _preferredInput?.id,
      onInputChanged: (device) {
        if (!mounted || generation != _generation || _complete) return;
        setState(() {
          _progress = 0;
        });
      },
      onSuppressed: () {
        if (!mounted || generation != _generation || _complete) return;
        if (_preferredInput != null &&
            !_preferredInput!.kind.startsWith('Phone') &&
            _phoneInput != null) {
          unawaited(
            _usePhoneForAmbient('The headset suppressed ambient sound.'),
          );
          return;
        }
        _notifyLoud(null);
        setState(() {
          _hasInputPacket = true;
          _ticksWithoutReading = 0;
          _db = null;
          _progress = 0;
          _message =
              'Microphone connected. Ambient audio is suppressed or muted. Readings resume automatically when sound returns. Use the phone microphone to check room noise.';
        });
      },
    );
    if (!mounted || generation != _generation) return;
    if (!started) {
      _fail('Microphone access is required. Check permission, then retry.');
      return;
    }
    setState(() {
      _starting = false;
      _running = true;
      _message = 'Waiting for a microphone reading...';
    });
    _tick = Timer.periodic(const Duration(milliseconds: 100), (_) {
      if (!mounted || !_running || generation != _generation) return;
      _ticksWithoutReading++;
      final waitingForRoute = !_hasInputPacket && _noise.supportsInputSelection;
      if (_ticksWithoutReading > (waitingForRoute ? 100 : 10)) {
        if (_preferredInput != null &&
            !_preferredInput!.kind.startsWith('Phone') &&
            _phoneInput != null) {
          unawaited(
            _usePhoneForAmbient(
              'The selected microphone stopped supplying usable ambient audio.',
            ),
          );
          return;
        }
        _fail(
          waitingForRoute
              ? 'The microphone did not become active. Reconnect the device or choose this phone, then retry.'
              : 'No fresh microphone readings. Check the microphone and retry.',
        );
        return;
      }
      if (_db == null) return;
      setState(() {
        if (_db! <= AmbientNoiseService.maxAcceptableNoiseDb) {
          _progress = (_progress + 0.02).clamp(0.0, 1.0);
          _message = 'Quiet. Hold still...';
        } else {
          _progress = 0;
          _message = 'Too loud. Move to a quieter place.';
        }
      });
      if (_progress < 1) return;
      _complete = true;
      _running = false;
      _tick?.cancel();
      _stopNoise();
      _notifyLoud(null);
      setState(() => _message = widget.completedMessage);
      if (widget.completionDelay == Duration.zero) {
        unawaited(_finalizeCompletion(generation));
      } else {
        _completionTimer = Timer(widget.completionDelay, () {
          unawaited(_finalizeCompletion(generation));
        });
      }
    });
  }

  Future<void> _usePhoneForAmbient(String reason) async {
    if (_switchingToPhone || _phoneInput == null) return;
    _switchingToPhone = true;
    final generation = ++_generation;
    _tick?.cancel();
    _completionTimer?.cancel();
    _notifyLoud(null);
    setState(() {
      _starting = true;
      _running = false;
      _complete = false;
      _canRetry = false;
      _db = null;
      _progress = 0;
      _message = 'Switching to the phone microphone...';
    });
    try {
      await _noise.stopListening();
      if (!mounted || generation != _generation) return;
      _preferredInput = _phoneInput;

      await _start();
    } catch (_) {
      if (mounted && generation == _generation) {
        _fail('Unable to switch to the phone microphone. Exit and retry.');
      }
    } finally {
      _switchingToPhone = false;
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (_starting && state == AppLifecycleState.inactive) return;
    if (state != AppLifecycleState.resumed &&
        (_starting || _running || _complete)) {
      _fail('Noise check paused. Return to the app and retry.');
    }
  }

  @override
  void dispose() {
    ++_generation;
    WidgetsBinding.instance.removeObserver(this);
    _tick?.cancel();
    _completionTimer?.cancel();
    _stopNoise(reportFailure: false);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final clinical =
        theme.extension<ClinicalPalette>() ?? ClinicalPalette.light;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        EnvironmentNoiseMeter(
          reading: _db,
          limit: AmbientNoiseService.maxAcceptableNoiseDb,
          progress: _progress,
          message: _message,
          complete: _complete,
        ),
        if (widget.showGuidanceTip && !_canRetry && !_complete) ...[
          const SizedBox(height: 16),
          AccentCard(
            accentGradient: clinical.brandGradient,
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: clinical.standardModeContainer,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: clinical.standardMode.withValues(alpha: 0.16),
                    ),
                  ),
                  child: Icon(
                    Icons.tips_and_updates_outlined,
                    size: 20,
                    color: clinical.standardMode,
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Text(
                    'Keep the device still and avoid speaking while ambient room noise is verified.',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: scheme.onSurfaceVariant,
                      height: 1.38,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
        if (_canRetry) ...[
          const SizedBox(height: 18),
          GradientActionButton(
            enabled: true,
            label: 'Retry noise check',
            icon: Icons.refresh_rounded,
            onPressed: _start,
          ),
          const SizedBox(height: 10),
          OutlinedButton.icon(
            onPressed: () async {
              try {
                final opened = await openAppSettings();
                if (!opened && mounted) {
                  _fail(
                    'Open the device settings manually to allow microphone access.',
                  );
                }
              } catch (_) {
                if (mounted) {
                  _fail(
                    'Open the device settings manually to allow microphone access.',
                  );
                }
              }
            },
            style: OutlinedButton.styleFrom(
              backgroundColor: scheme.surfaceContainerLowest,
              minimumSize: const Size.fromHeight(50),
              side: BorderSide(color: scheme.outlineVariant),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
            ),
            icon: Icon(
              Icons.settings_outlined,
              size: 20,
              color: scheme.primary,
            ),
            label: Text(
              'Open app settings',
              style: theme.textTheme.titleSmall?.copyWith(
                color: scheme.onSurface,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ],
    );
  }
}
