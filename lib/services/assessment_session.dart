import 'package:flutter/foundation.dart';
import 'package:mobile_hearing_app/logic/participants/participant_profile.dart';
import 'package:mobile_hearing_app/services/developer_settings.dart';

class AssessmentSession {
  static final participant = ValueNotifier<ParticipantProfile?>(null);
  static bool ready = false;
  static String? headphones;
  static String? headphoneIdentity;
  static double? mediaVolume;
  static bool labCalibrationOpen = false;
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
    mediaVolume = null;
    returnCheckRequired = false;
    participant.value = null;
  }
}
