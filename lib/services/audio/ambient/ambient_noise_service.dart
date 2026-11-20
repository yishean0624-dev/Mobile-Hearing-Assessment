import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:noise_meter/noise_meter.dart';
import 'package:permission_handler/permission_handler.dart';

import 'package:mobile_hearing_app/services/audio/ambient/ambient_microphone.dart';
import 'package:mobile_hearing_app/services/developer_settings.dart';

class AmbientNoiseService {
  AmbientNoiseService({
    Future<bool> Function()? requestPermission,
    Stream<double> Function()? readings,
    AmbientMicrophone? microphone,
    Future<bool> Function()? requestBluetoothPermission,
  }) : _requestPermission = requestPermission ?? _requestMicrophone,
       _readings = readings ?? _microphoneReadings,
       _requestBluetoothPermission =
           requestBluetoothPermission ?? _requestBluetooth,
       _microphone =
           microphone ??
           (readings == null &&
                   !kIsWeb &&
                   defaultTargetPlatform == TargetPlatform.android
               ? AndroidAmbientMicrophone()
               : null);

  static double get maxAcceptableNoiseDb => DeveloperSettings.noiseLimit.value;
  final Future<bool> Function() _requestPermission;
  final Future<bool> Function() _requestBluetoothPermission;
  final Stream<double> Function() _readings;
  final AmbientMicrophone? _microphone;
  bool get supportsInputSelection => _microphone != null;
  Future<List<AmbientInputDevice>> inputs() async =>
      await _microphone?.inputs() ?? [];
  StreamSubscription<double>? _subscription;
  bool _isChecking = false;
  int _generation = 0;
  Future<void> _stopping = Future<void>.value();

  static Future<bool> _requestMicrophone() async =>
      (await Permission.microphone.request()).isGranted;
  static Future<bool> _requestBluetooth() async =>
      (await Permission.bluetoothConnect.request()).isGranted;
  static Stream<double> _microphoneReadings() =>
      NoiseMeter().noise.map((reading) => reading.meanDecibel);

  Future<bool> startListening(
    void Function(double) onDataUpdate,
    void Function(String) onError, {
    String? preferredInputId,
    void Function(AmbientInputDevice?)? onInputChanged,
    void Function()? onSuppressed,
  }) async {
    final generation = ++_generation;
    _isChecking = false;
    final previous = _subscription;
    _subscription = null;
    try {
      await previous?.cancel();
      await _stopping;
      if (generation != _generation) return false;
      if (!await _requestPermission()) {
        if (generation == _generation) {
          onError(
            'Microphone permission is required. Enable it in app settings, then retry.',
          );
        }
        return false;
      }
      if (generation != _generation) return false;
      if (preferredInputId?.startsWith('bt:') == true) {
        if (!await _requestBluetoothPermission()) {
          if (generation == _generation) {
            onError(
              'Nearby devices permission is required for the Bluetooth microphone. Allow it in app settings or choose this phone.',
            );
          }
          return false;
        }
        if (generation != _generation) return false;
      }
      _isChecking = true;
      void fail(String message) {
        if (!_isChecking || generation != _generation) return;
        _isChecking = false;
        onError(message);
      }

      String? routedId;
      final stream =
          _microphone
              ?.readings(preferredInputId)
              .map((reading) {
                final deviceId = reading.device?.id;
                if (deviceId == null ||
                    (preferredInputId != null &&
                        deviceId != preferredInputId) ||
                    (routedId != null && deviceId != routedId)) {
                  throw PlatformException(
                    code: 'INPUT_CHANGED',
                    message: 'Microphone input could not be confirmed or changed. Choose an input and retry.',
                  );
                }
                if (generation == _generation &&
                    _isChecking &&
                    reading.device?.id != routedId) {
                  routedId = reading.device?.id;
                  onInputChanged?.call(reading.device);
                }
                if (reading.suppressed) {
                  if (generation == _generation && _isChecking) {
                    onSuppressed?.call();
                  }
                  return null;
                }
                return reading.level;
              })
              .where((level) => level != null)
              .cast<double>() ??
          _readings();
      _subscription = stream.listen(
        (value) {
          if (!_isChecking || generation != _generation) return;
          if (!value.isFinite) {
            fail('The microphone returned an invalid reading. Please retry.');
          } else {
            onDataUpdate(value);
          }
        },
        onError: (Object error) => fail(
          error is PlatformException && error.code == 'INPUT_CHANGED'
              ? 'The microphone could not be confirmed. Select it again and retry.'
              : 'Microphone unavailable. Check permission and retry.',
        ),
        onDone: () => fail('The microphone stopped. Please retry.'),
        cancelOnError: true,
      );
      return _isChecking;
    } catch (_) {
      if (generation == _generation) {
        _isChecking = false;
        onError('Unable to start the microphone. Check permission and retry.');
      }
      return false;
    }
  }

  Future<void> stopListening() {
    _isChecking = false;
    ++_generation;
    final subscription = _subscription;
    _subscription = null;
    final previousStop = _stopping;
    return _stopping = () async {
      await previousStop;
      try {
        await subscription?.cancel();
      } finally {
        await _microphone?.stop();
      }
    }();
  }
}
