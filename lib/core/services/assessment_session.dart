import 'package:flutter/foundation.dart';
import 'package:mobile_hearing_app/domain/participants/participant_profile.dart';
import 'package:mobile_hearing_app/core/services/developer_settings.dart';

class AssessmentSession {
  static final participant = ValueNotifier<ParticipantProfile?>(null);
  static bool ready = false;
  static bool simulation = false;
  static void select(ParticipantProfile value) {
    ready = false;
    simulation = DeveloperSettings.simulation.value;
    participant.value = value;
  }

  static void clear() {
    ready = false;
    simulation = false;
    participant.value = null;
  }
}
