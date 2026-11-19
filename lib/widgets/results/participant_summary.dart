import 'package:flutter/material.dart';

import 'package:mobile_hearing_app/domain/participants/participant_profile.dart';

class ParticipantSummary extends StatelessWidget {
  const ParticipantSummary({super.key, required this.result});
  final Map<String, dynamic> result;

  @override
  Widget build(BuildContext context) {
    final participant = ParticipantProfile.fromResult(result);
    if (participant == null) {
      return const Text(
        'Participant details were not recorded for this result.',
      );
    }
    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: const Icon(Icons.person_outline),
      title: Text(participant.name),
      subtitle: Text(
        '${participant.gender.label} · Age ${participant.age} at assessment',
      ),
    );
  }
}
