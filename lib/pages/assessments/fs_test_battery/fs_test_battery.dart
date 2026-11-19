import 'package:flutter/material.dart';

import 'package:mobile_hearing_app/services/audio/assessment/assessment_audio.dart';
import 'package:mobile_hearing_app/logic/assessment_shared/test_mode.dart';
import 'package:mobile_hearing_app/logic/participants/participant_profile.dart';
import 'package:mobile_hearing_app/pages/assessments/shared/unified_audiometry_page.dart';

class FrequencySelectivityPage extends StatelessWidget {
  const FrequencySelectivityPage({
    super.key,
    this.participant,
    this.audio,
    this.checkAssets,
    this.simulation = false,
  });

  final ParticipantProfile? participant;
  final AssessmentAudio? audio;
  final Future<List<String>> Function(TestMode)? checkAssets;
  final bool simulation;

  @override
  Widget build(BuildContext context) {
    return UnifiedAudiometryScreen(
      mode: TestMode.fsTest,
      participant: participant,
      audio: audio,
      checkAssets: checkAssets,
      simulation: simulation,
    );
  }
}
