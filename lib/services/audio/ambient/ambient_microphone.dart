import 'package:flutter/services.dart';
import 'package:noise_meter/noise_meter.dart';

class AmbientInputDevice {
  const AmbientInputDevice({
    required this.id,
    required this.name,
    required this.kind,
  });
  final String id;
  final String name;
  final String kind;

  factory AmbientInputDevice.fromMap(Map<Object?, Object?> map) =>
      AmbientInputDevice(
        id: '${map['id']}',
        name: map['name'] as String,
        kind: map['kind'] as String,
      );
}

class AmbientInputReading {
  const AmbientInputReading(this.level, this.device, {this.suppressed = false});
  final double level;
  final AmbientInputDevice? device;
  final bool suppressed;
}

abstract class AmbientMicrophone {
  Future<List<AmbientInputDevice>> inputs();
  Stream<AmbientInputReading> readings(String? preferredId);
  Future<void> stop();
}

/// Android-only capture. Uses the same NoiseReading conversion as NoiseMeter.
class AndroidAmbientMicrophone implements AmbientMicrophone {
  static const methods = MethodChannel('mobile_hearing/ambient_microphone');
  static const events = EventChannel(
    'mobile_hearing/ambient_microphone/readings',
  );

  @override
  Future<List<AmbientInputDevice>> inputs() async {
    final devices = await methods.invokeListMethod<dynamic>('inputs') ?? [];
    return devices
        .map(
          (item) => AmbientInputDevice.fromMap(
            Map<Object?, Object?>.from(item as Map),
          ),
        )
        .toList();
  }

  @override
  Stream<AmbientInputReading> readings(String? preferredId) => events
      .receiveBroadcastStream({'preferredId': preferredId})
      .map<AmbientInputReading?>((event) {
        final packet = Map<Object?, Object?>.from(event as Map);
        final samples = (packet['samples'] as List)
            .map((v) => (v as num).toDouble())
            .toList();
        final route = packet['device'];
        if (samples.isEmpty) {
          return null;
        }
        final suppressed = samples.every((sample) => sample == 0);
        return AmbientInputReading(
          // Zero is a placeholder only; suppressed packets never reach the
          // level/quiet-check callback. Preserve the existing nonzero formula.
          suppressed ? 0 : NoiseReading(samples).meanDecibel,
          route is Map
              ? AmbientInputDevice.fromMap(Map<Object?, Object?>.from(route))
              : null,
          suppressed: suppressed,
        );
      })
      .where((reading) => reading != null)
      .cast<AmbientInputReading>();

  @override
  Future<void> stop() => methods.invokeMethod<void>('stop');
}
