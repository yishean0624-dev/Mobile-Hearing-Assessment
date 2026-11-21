import 'package:flutter/services.dart';

class DeviceAudio {
  static const _channel = MethodChannel('auricheck/device_audio');
  static Future<String> phoneModel() async =>
      await _channel.invokeMethod<String>('phoneModel') ?? 'Not detected';
  static Future<bool> connected() async =>
      await _channel.invokeMethod<bool>('connected') ?? false;
  static Future<double> volume() async =>
      (await _channel.invokeMethod<num>('volume'))?.toDouble() ?? 0;

  /// Optional capability: older installed native builds may not expose this.
  static Future<int?> volumeSteps() async {
    try {
      final steps = await _channel.invokeMethod<int>('volumeSteps');
      return steps != null && steps > 0 ? steps : null;
    } on MissingPluginException {
      return null;
    } on PlatformException {
      return null;
    }
  }

  static Future<void> setVolume(double value) =>
      _channel.invokeMethod<void>('setVolume', value);

  /// Uses a transport address where Android exposes one. Generic wired outputs
  /// still need the participant to confirm the physical pair.
  static Future<String?> identity(String label) async {
    final devices = await _channel.invokeListMethod<dynamic>('outputs') ?? [];
    for (final device in devices.whereType<Map>()) {
      if ('${device['name']} · ${device['kind']}' == label) {
        final address = device['address']?.toString();
        return address == null || address.isEmpty
            ? label
            : '${device['kind']}:$address';
      }
    }
    return null;
  }

  static Future<List<String>> outputs() async {
    final devices = await _channel.invokeListMethod<dynamic>('outputs') ?? [];
    return devices
        .whereType<Map>()
        .map((d) => '${d['name']} · ${d['kind']}')
        .toList();
  }
}
