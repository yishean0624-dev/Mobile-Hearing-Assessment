import 'dart:async';

import 'package:flutter/material.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:mobile_hearing_app/core/audio/ambient_noise_service.dart';
import 'package:mobile_hearing_app/core/audio/ambient_microphone.dart';

import '../../pta/domain/test_mode.dart';
import '../../participants/domain/participant_profile.dart';
import '../../pta/presentation/unified_audiometry_screen.dart';

class NoiseCheckScreen extends StatefulWidget {
  final TestMode mode;
  final ParticipantProfile? participant;
  final AmbientNoiseService? noiseService;
  final WidgetBuilder? assessmentBuilder;
  const NoiseCheckScreen({
    super.key,
    required this.mode,
    this.participant,
    this.noiseService,
    this.assessmentBuilder,
  });
  @override
  State<NoiseCheckScreen> createState() => _NoiseCheckScreenState();
}

class _NoiseCheckScreenState extends State<NoiseCheckScreen>
    with WidgetsBindingObserver {
  late final AmbientNoiseService _noise;
  double? _db;
  double _progress = 0;
  String _message = 'Requesting microphone access...';
  AmbientInputDevice? _activeInput, _preferredInput;
  AmbientInputDevice? _phoneInput;
  String? _inputNotice;
  bool _switchingToPhone = false;
  bool _choosingInput = false;
  bool _hasInputPacket = false;
  Timer? _tick, _navigation;
  int _ticksWithoutReading = 0, _generation = 0;
  bool _starting = false,
      _running = false,
      _complete = false,
      _canRetry = false;

  @override
  void initState() {
    super.initState();
    _noise = widget.noiseService ?? AmbientNoiseService();
    WidgetsBinding.instance.addObserver(this);
    _start();
  }

  void _fail(String message) {
    if (!mounted) return;
    ++_generation;
    _tick?.cancel();
    _navigation?.cancel();
    _stopNoise();
    setState(() {
      _running = false;
      _starting = false;
      _complete = false;
      _progress = 0;
      _db = null;
      _activeInput = null;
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
        _navigation?.cancel();
        setState(() {
          _running = false;
          _starting = false;
          _complete = false;
          _progress = 0;
          _db = null;
          _canRetry = true;
          _message = 'Unable to release the microphone. Exit the assessment and check the device.';
        });
      }),
    );
  }

  Future<void> _start() async {
    final generation = ++_generation;
    _tick?.cancel();
    _navigation?.cancel();
    setState(() {
      _starting = true;
      _running = false;
      _complete = false;
      _canRetry = false;
      _db = null;
      _activeInput = null;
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
            'No phone microphone is available. Connect a microphone and choose an input.',
          );
          return;
        }
        _preferredInput = _phoneInput;
        _inputNotice = 'Using the phone microphone for room noise. Earphones can stay connected for playback.';
      } catch (_) {
        if (mounted && generation == _generation) {
          _fail(
            'Unable to find the phone microphone. Retry or choose an input.',
          );
        }
        return;
      }
    }
    final started = await _noise.startListening(
      (value) {
        if (!mounted || generation != _generation || _complete) return;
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
          _activeInput = device;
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
        setState(() {
          _hasInputPacket = true;
          _ticksWithoutReading = 0;
          _db = null;
          _progress = 0;
          _message = 'Microphone connected. Ambient audio is suppressed or muted. Readings resume automatically when sound returns. Use the phone microphone to check room noise.';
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
      setState(
        () => _message = 'Noise check complete. Preparing assessment...',
      );
      _navigation = Timer(const Duration(milliseconds: 800), () async {
        try {
          await _noise.stopListening();
        } catch (_) {
          if (mounted && generation == _generation) {
            _fail('Unable to release microphone routing. Exit and retry.');
          }
          return;
        }
        if (!mounted || !_complete || generation != _generation) return;
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(
            builder:
                widget.assessmentBuilder ??
                (_) => UnifiedAudiometryScreen(
                  mode: widget.mode,
                  participant: widget.participant,
                ),
          ),
        );
      });
    });
  }

  Future<void> _usePhoneForAmbient(String reason) async {
    if (_switchingToPhone || _phoneInput == null) return;
    _switchingToPhone = true;
    final generation = ++_generation;
    _tick?.cancel();
    _navigation?.cancel();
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
      _inputNotice =
          '$reason Switched to the phone microphone and restarted the check. Earphones remain connected.';
      await _start();
    } catch (_) {
      if (mounted && generation == _generation) {
        _fail('Unable to switch to the phone microphone. Exit and retry.');
      }
    } finally {
      _switchingToPhone = false;
    }
  }

  Future<void> _changeInput() async {
    if (_choosingInput) return;
    final previousActiveId = _activeInput?.id;
    _fail('Noise check paused while choosing a microphone.');
    setState(() => _choosingInput = true);
    try {
      await _noise.stopListening();
      final devices = await _noise.inputs();
      if (!mounted) return;
      final choice = await showModalBottomSheet<String>(
        context: context,
        showDragHandle: true,
        isScrollControlled: true,
        builder: (sheetContext) => SafeArea(
          child: SizedBox(
            height: MediaQuery.sizeOf(sheetContext).height * 0.65,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(24, 0, 24, 12),
                  child: Text(
                    'Microphone input',
                    style: Theme.of(sheetContext).textTheme.titleLarge,
                  ),
                ),
                const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 24),
                  child: Text(
                    'Choose a device to use its microphone. The quiet check restarts after a change. Bluetooth may take up to 10 seconds to connect.',
                  ),
                ),
                Expanded(
                  child: ListView(
                    children: [
                      if (devices.isEmpty)
                        const ListTile(
                          title: Text(
                            'No microphone devices available. Reconnect the device and retry.',
                          ),
                        ),
                      for (final device in devices)
                        ListTile(
                          leading: Icon(
                            device.kind.startsWith('Phone')
                                ? Icons.phone_android
                                : Icons.headset_mic,
                          ),
                          title: Text(device.name),
                          subtitle: Text(device.kind),
                          trailing:
                              (_preferredInput?.id ?? previousActiveId) ==
                                  device.id
                              ? const Icon(Icons.check)
                              : null,
                          onTap: () => Navigator.pop(sheetContext, device.id),
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      );
      if (!mounted) return;
      if (choice != null) {
        _preferredInput = devices.firstWhere((device) => device.id == choice);
        _phoneInput = devices
            .where((device) => device.kind.startsWith('Phone'))
            .firstOrNull;
        _inputNotice = _preferredInput!.kind.startsWith('Phone')
            ? 'Using the phone microphone for room noise. Earphones can stay connected for playback.'
            : 'If this microphone filters room sound, the check will switch to the phone microphone.';
      }
      // Dismissal keeps the previous preference and leaves an explicit retry.
      if (choice != null) await _start();
    } catch (_) {
      if (mounted) {
        _fail(
          'Unable to select the microphone. Check connected devices and retry.',
        );
      }
    } finally {
      if (mounted) setState(() => _choosingInput = false);
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // Native permission dialogs can make the app temporarily inactive.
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
    _navigation?.cancel();
    _stopNoise(reportFailure: false);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final loud = _db != null && _db! > AmbientNoiseService.maxAcceptableNoiseDb;
    return Scaffold(
      appBar: AppBar(title: const Text('Ambient noise check')),
      backgroundColor: loud ? Colors.red.shade50 : Colors.white,
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.mic, size: 80, color: Colors.blue),
              if (_inputNotice != null)
                Padding(
                  padding: const EdgeInsets.only(top: 16),
                  child: Text(_inputNotice!, textAlign: TextAlign.center),
                ),
              const SizedBox(height: 16),
              Card.filled(
                child: ListTile(
                  leading: const Icon(Icons.mic_none),
                  title: Text(
                    _activeInput?.name ??
                        (_noise.supportsInputSelection
                            ? (_starting || _running
                                  ? 'Connecting microphone...'
                                  : 'Microphone not active')
                            : 'System-selected microphone'),
                  ),
                  subtitle: Text(
                    _activeInput?.kind ??
                        (_noise.supportsInputSelection
                            ? 'Input is confirmed when recording starts (up to 10 seconds).'
                            : 'This platform does not report the active input.'),
                  ),
                ),
              ),
              if (_preferredInput != null &&
                  _activeInput?.id != _preferredInput?.id)
                Text(
                  'Requested: ${_preferredInput!.kind} · ${_preferredInput!.name}',
                  textAlign: TextAlign.center,
                ),
              if (_noise.supportsInputSelection)
                TextButton.icon(
                  onPressed: _starting || _complete || _choosingInput
                      ? null
                      : _changeInput,
                  icon: const Icon(Icons.swap_horiz),
                  label: Text(
                    _choosingInput
                        ? 'Choosing microphone...'
                        : 'Change microphone',
                  ),
                ),
              const SizedBox(height: 30),
              Text(
                _db == null ? '— dB' : '${_db!.toStringAsFixed(1)} dB',
                style: TextStyle(
                  fontSize: 48,
                  color: loud ? Colors.red : Colors.blue,
                ),
              ),
              Text(_message, textAlign: TextAlign.center),
              const SizedBox(height: 24),
              LinearProgressIndicator(value: _progress, minHeight: 20),
              const SizedBox(height: 16),
              const Text(
                'Microphone levels are uncalibrated. Passing this check does not establish clinical test conditions.',
                textAlign: TextAlign.center,
              ),
              if (_canRetry) ...[
                const SizedBox(height: 20),
                ElevatedButton(
                  onPressed: _choosingInput ? null : _start,
                  child: const Text('Retry noise check'),
                ),
                TextButton(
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
                  child: const Text('Open app settings'),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
