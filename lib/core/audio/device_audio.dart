import 'package:flutter/services.dart';

class DeviceAudio {
  static const _channel = MethodChannel('auricheck/device_audio');
  static Future<void> guardVolume(bool enabled) async {
    try {
      await _channel.invokeMethod<void>('guardVolume', enabled);
    } on MissingPluginException {
      // Older builds still verify volume during the test.
    } on PlatformException {
      // Key handling is supplementary to readback.
    }
  }

  static Future<List<ParticipantOutput>> participantOutputs() async {
    final devices =
        await _channel.invokeListMethod<dynamic>('outputs', 'participant') ??
        [];
    final outputs = devices
        .whereType<Map>()
        .map(ParticipantOutput.fromMap)
        .toList();
    return [
      ...outputs.where((output) => !output.bluetooth),
      ...outputs.where((output) => output.bluetooth),
    ];
  }

  static Future<String> phoneModel() async =>
      await _channel.invokeMethod<String>('phoneModel') ?? 'Not detected';
  static Future<bool> connected({bool participant = false}) async =>
      await _channel.invokeMethod<bool>(
        'connected',
        participant ? 'participant' : null,
      ) ??
      false;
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

/// Android IDs distinguish connected devices, but can change on reconnect.
class ParticipantOutput {
  const ParticipantOutput(
    this.label,
    this.identity,
    this.id, {
    this.canRoute = false,
  });
  final String label, identity;
  final int? id;
  final bool canRoute;
  bool get genericUsb => label.endsWith(' · USB audio');
  bool get bluetooth =>
      label.endsWith(' · Bluetooth') || label.endsWith(' · Bluetooth LE');

  factory ParticipantOutput.fromMap(Map device) {
    final label = "${device['name']} · ${device['kind']}";
    final address = device['address']?.toString() ?? '';
    return ParticipantOutput(
      label,
      address.isEmpty ? label : "${device['kind']}:$address",
      device['id'] as int?,
      canRoute: device['canRoute'] == true,
    );
  }

  static ParticipantOutput? resolve(
    List<ParticipantOutput> devices,
    String? label,
    String? identity,
    int? id,
  ) {
    final result = match(devices, label, identity, id);
    if (result == null || (!result.canRoute && devices.length > 1)) {
      return null;
    }
    return result;
  }

  String displayIn(List<ParticipantOutput> devices) =>
      devices.where((d) => d.label == label).length > 1
      ? '$label (#$id)'
      : label;

  static ParticipantOutput? match(
    List<ParticipantOutput> devices,
    String? label,
    String? identity,
    int? id,
  ) {
    final matches = devices.where(
      (d) => d.label == label && (identity == null || d.identity == identity),
    );
    for (final candidate in matches) {
      if (id != null && candidate.id == id) return candidate;
    }
    if (matches.length != 1) return null;
    // An indistinguishable device cannot take over an active selection.
    if (id != null && identity == label && devices.length > 1) return null;
    return matches.single;
  }
}
