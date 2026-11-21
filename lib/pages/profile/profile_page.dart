import 'package:flutter/material.dart';
import 'package:mobile_hearing_app/app/theme/app_theme.dart';
import 'package:mobile_hearing_app/logic/participants/participant_profile.dart';
import 'package:mobile_hearing_app/pages/setup/participant_page.dart';
import 'package:mobile_hearing_app/services/assessment_session.dart';
import 'package:mobile_hearing_app/services/storage/storage_manager.dart';
import 'package:mobile_hearing_app/widgets/shared/clinical_ui_components.dart';

class ProfilePage extends StatelessWidget {
  const ProfilePage({super.key});

  int _testCountFor(String participantId) {
    var count = 0;
    for (final result in globalTestHistory) {
      if (ParticipantProfile.fromResult(result)?.id == participantId) {
        count++;
      }
    }
    return count;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final palette = theme.extension<ClinicalPalette>() ?? ClinicalPalette.light;

    return ValueListenableBuilder<ParticipantProfile?>(
      valueListenable: AssessmentSession.participant,
      builder: (context, p, _) {
        final isSimulation = AssessmentSession.simulation;
        final testCount = p == null ? 0 : _testCountFor(p.id);

        return Scaffold(
          backgroundColor: scheme.surface,
          appBar: AppBar(
            automaticallyImplyLeading: false,
            title: const Text(
              'Profile',
              style: TextStyle(fontWeight: FontWeight.w700),
            ),
            backgroundColor: Colors.transparent,
            elevation: 0,
          ),
          body: SafeArea(
            child: Align(
              alignment: Alignment.topCenter,
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 480),
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
                  children: [
                    if (isSimulation) ...[
                      const SimulationBanner(
                        message: 'Simulation mode — profile changes will not be saved.',
                      ),
                      const SizedBox(height: 16),
                    ],

                    // Hero Participant Card
                    AccentCard(
                      accentGradient: p != null ? palette.brandGradient : null,
                      padding: const EdgeInsets.all(22),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              InitialsAvatar(
                                name: p?.name,
                                size: 64,
                                borderRadius: 18,
                              ),
                              const SizedBox(width: 16),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    StatusTag(
                                      label: p == null
                                          ? 'No active profile'
                                          : (isSimulation
                                                ? 'Simulation session'
                                                : 'Active participant'),
                                      icon: p == null
                                          ? Icons.person_off_outlined
                                          : (isSimulation
                                                ? Icons.science_outlined
                                                : Icons.verified_rounded),
                                      bg: p == null
                                          ? scheme.surfaceContainerLow
                                          : (isSimulation
                                                ? palette.simulationBanner
                                                : palette
                                                      .standardModeContainer),
                                      fg: p == null
                                          ? scheme.onSurfaceVariant
                                          : (isSimulation
                                                ? palette.onSimulationBanner
                                                : palette
                                                      .onStandardModeContainer),
                                    ),
                                    const SizedBox(height: 8),
                                    Text(
                                      p?.name ?? 'No participant',
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                      style: theme.textTheme.headlineSmall
                                          ?.copyWith(
                                            fontWeight: FontWeight.w800,
                                            letterSpacing: -0.4,
                                            color: scheme.onSurface,
                                          ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                          if (p != null) ...[
                            Padding(
                              padding: const EdgeInsets.symmetric(vertical: 16),
                              child: Divider(
                                height: 1,
                                color: scheme.outlineVariant.withValues(
                                  alpha: 0.55,
                                ),
                              ),
                            ),
                            Wrap(
                              spacing: 8,
                              runSpacing: 8,
                              children: [
                                MetaTag(
                                  icon: Icons.person_outline_rounded,
                                  label: p.gender.label,
                                ),
                                MetaTag(
                                  icon: Icons.cake_outlined,
                                  label: 'Age ${p.age}',
                                ),
                                MetaTag(
                                  icon: Icons.assessment_outlined,
                                  label:
                                      '$testCount ${testCount == 1 ? 'test' : 'tests'}',
                                ),
                              ],
                            ),
                          ],
                        ],
                      ),
                    ),

                    const SizedBox(height: 24),
                    SectionHeader(
                      title: 'SESSION ACTIONS',
                      accentColor: scheme.primary,
                    ),
                    const SizedBox(height: 12),

                    GradientActionButton(
                      enabled: p != null,
                      label: 'Edit profile',
                      icon: Icons.edit_outlined,
                      onPressed: () {
                        if (p == null) return;
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) =>
                                const ParticipantPage(editing: true),
                          ),
                        );
                      },
                    ),
                    const SizedBox(height: 12),
                    OutlinedButton.icon(
                      onPressed: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => const ParticipantPage(),
                          ),
                        );
                      },
                      style: OutlinedButton.styleFrom(
                        backgroundColor: scheme.surfaceContainerLowest,
                        minimumSize: const Size.fromHeight(52),
                        side: BorderSide(color: scheme.outlineVariant),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      icon: Icon(
                        Icons.swap_horiz_rounded,
                        color: scheme.primary,
                        size: 20,
                      ),
                      label: Text(
                        'Change participant',
                        style: theme.textTheme.titleSmall?.copyWith(
                          color: scheme.onSurface,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
