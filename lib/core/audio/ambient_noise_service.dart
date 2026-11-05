import 'dart:async';

import 'package:noise_meter/noise_meter.dart';

class AmbientNoiseService {
  static const double maxAcceptableNoiseDb = 45.0;
  bool _isChecking = false;
  NoiseMeter? _noiseMeter;
  StreamSubscription<NoiseReading>? _noiseSubscription;

  Future<bool> startListening(
    Function(double) onDataUpdate,
    Function(String) onError,
  ) async {
    try {
      _noiseMeter = NoiseMeter();
      _isChecking = true;
      _noiseSubscription = _noiseMeter?.noise.listen(
        (NoiseReading noiseReading) {
          if (_isChecking) {
            onDataUpdate(noiseReading.meanDecibel);
          }
        },
        onError: (Object error) {
          onError(error.toString());
          _isChecking = false;
        },
      );
      return true;
    } catch (err) {
      onError(err.toString());
      return false;
    }
  }

  void stopListening() {
    _isChecking = false;
    _noiseSubscription?.cancel();
  }
}
