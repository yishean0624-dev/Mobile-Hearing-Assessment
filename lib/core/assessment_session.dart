import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:mobile_hearing_app/core/audio/device_audio.dart';
import 'package:mobile_hearing_app/logic/participants/participant_profile.dart';
import 'package:mobile_hearing_app/core/developer_settings.dart';

class AssessmentSession {
  static final participant = ValueNotifier<ParticipantProfile?>(null);
  static bool _ready = false;
  static bool get ready => _ready;
  static set ready(bool value) {
    _ready = value;
    _syncGuard();
  }

  static void _syncGuard() {
    unawaited(
      DeviceAudio.guardVolume(
        ready && hasSetup && !simulation && !labCalibrationOpen,
      ),
    );
  }

  static int? outputId;
  static ParticipantOutput? matchOutput(List<ParticipantOutput> devices) =>
      ParticipantOutput.resolve(
        devices,
        headphones,
        headphoneIdentity,
        outputId,
      );

  static Future<ParticipantOutput?> resolveOutput() async {
    if (simulation) return null;
    if (!hasSetup) throw StateError('Headphone setup is incomplete');
    final device = matchOutput(await DeviceAudio.participantOutputs());
    if (device == null || device.id != outputId || !device.canRoute) {
      throw StateError('Selected output unavailable');
    }
    return device;
  }

  static void selectOutput(ParticipantOutput device) {
    headphones = device.label;
    headphoneIdentity = device.identity;
    outputId = device.id;
  }

  static String? headphones;
  static String? headphoneIdentity;
  static double? mediaVolume;
  static bool _labCalibrationOpen = false;
  static bool get labCalibrationOpen => _labCalibrationOpen;
  static set labCalibrationOpen(bool value) {
    _labCalibrationOpen = value;
    _syncGuard();
  }

  static bool returnCheckRequired = false;
  static bool get hasSetup => headphones != null && mediaVolume != null;
  static void recordSetup(String device, double volume) {
    headphones = device;
    mediaVolume = volume;
  }

  static bool simulation = false;
  static void select(ParticipantProfile value) {
    ready = false;
    simulation = DeveloperSettings.simulation.value;
    participant.value = value;
  }

  static void clear() {
    ready = false;
    simulation = false;
    headphones = null;
    headphoneIdentity = null;
    outputId = null;
    mediaVolume = null;
    returnCheckRequired = false;
    participant.value = null;
  }
}
