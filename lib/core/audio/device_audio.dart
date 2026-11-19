import 'package:flutter/services.dart';

class DeviceAudio {
  static const _channel = MethodChannel('auricheck/device_audio');
  static Future<bool> connected() async =>
      await _channel.invokeMethod<bool>('connected') ?? false;
  static Future<double> volume() async =>
      (await _channel.invokeMethod<num>('volume'))?.toDouble() ?? 0;
  static Future<void> setVolume(double value) =>
      _channel.invokeMethod<void>('setVolume', value);
  static Future<List<String>> outputs() async {
    final devices = await _channel.invokeListMethod<dynamic>('outputs') ?? [];
    return devices
        .whereType<Map>()
        .map((d) => '${d['name']} · ${d['kind']}')
        .toList();
  }
}
