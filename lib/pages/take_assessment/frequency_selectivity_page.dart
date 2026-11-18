import 'package:flutter/material.dart';

import 'package:mobile_hearing_app/core/audio/assessment/assessment_audio.dart';
import 'package:mobile_hearing_app/domain/assessment_shared/test_mode.dart';
import 'package:mobile_hearing_app/domain/participants/participant_profile.dart';
import 'package:mobile_hearing_app/pages/take_assessment/shared/unified_audiometry_page.dart';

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
