import 'package:flutter/material.dart';
import 'package:mobile_hearing_app/core/services/assessment_session.dart';
import 'package:mobile_hearing_app/core/utils/record_time.dart';
import 'package:mobile_hearing_app/pages/setup/participant_page.dart';

class ProfilePage extends StatelessWidget {
  const ProfilePage({super.key});
  @override
  Widget build(BuildContext context) => ValueListenableBuilder(
    valueListenable: AssessmentSession.participant,
    builder: (context, p, _) => Scaffold(
      appBar: AppBar(title: const Text('Profile')),
      body: ListView(
        padding: const EdgeInsets.all(24),
        children: [
          const Icon(Icons.account_circle_outlined, size: 80),
          const SizedBox(height: 20),
          Text(
            p?.name ?? 'No participant',
            style: Theme.of(context).textTheme.headlineSmall,
          ),
          if (p != null) ...[
            Text('${p.gender.label} · Age ${p.age}'),
            const SizedBox(height: 16),
            Text('Registered: ${recordTime(p.createdAt)}'),
            Text('Last updated: ${recordTime(p.updatedAt)}'),
          ],
          const SizedBox(height: 24),
          FilledButton.icon(
            onPressed: p == null
                ? null
                : () => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => const ParticipantPage(editing: true),
                    ),
                  ),
            icon: const Icon(Icons.edit_outlined),
            label: const Text('Edit profile'),
          ),
          const SizedBox(height: 12),
          OutlinedButton(
            onPressed: () {
              AssessmentSession.clear();
              Navigator.pushNamedAndRemoveUntil(context, '/', (_) => false);
            },
            child: const Text('Change participant'),
          ),
        ],
      ),
    ),
  );
}
