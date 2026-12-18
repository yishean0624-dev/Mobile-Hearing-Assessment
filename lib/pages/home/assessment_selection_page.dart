import 'package:flutter/material.dart';
import 'package:mobile_hearing_app/app/theme/app_theme.dart';
import 'package:mobile_hearing_app/core/assessment_session.dart';
import 'package:mobile_hearing_app/pages/setup/participant_page.dart';
import 'package:mobile_hearing_app/pages/setup/headphone_setup_page.dart';
import 'package:mobile_hearing_app/core/developer_settings.dart';
import 'package:mobile_hearing_app/pages/assessments/digits_in_noise/digits_in_noise_page.dart';
import 'package:mobile_hearing_app/pages/assessments/standard_audiometry/standard_audiometry_page.dart';
import 'package:mobile_hearing_app/widgets/shared/clinical_dialog.dart';
import 'package:mobile_hearing_app/widgets/shared/clinical_ui_components.dart';

class AssessmentSelectionPage extends StatelessWidget {
  const AssessmentSelectionPage({super.key});

  void _backToWelcome(BuildContext context) {
    AssessmentSession.clear();
    Navigator.pushNamedAndRemoveUntil(context, '/', (_) => false);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final palette = theme.extension<ClinicalPalette>() ?? ClinicalPalette.light;

    return AnimatedBuilder(
      animation: Listenable.merge([
        DeveloperSettings.showFs,
        DeveloperSettings.simulation,
      ]),
      builder: (context, _) {
        final participant = AssessmentSession.participant.value;
        final isSimulation = AssessmentSession.simulation;
        final showFs = DeveloperSettings.showFs.value;

        return Scaffold(
          backgroundColor: scheme.surface,
          appBar: AppBar(
            leadingWidth: 64,
            leading: CircleBackButton(
              tooltip: 'Back to welcome',
              onTap: () => _backToWelcome(context),
            ),
            title: const Text(
              'Home',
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
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (participant != null) ...[
                        Material(
                          color: scheme.surfaceContainerLowest,
                          borderRadius: BorderRadius.circular(20),
                          child: ListTile(
                            leading: Icon(
                              Icons.person_outline_rounded,
                              color: scheme.primary,
                            ),
                            title: Text(
                              participant.name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: theme.textTheme.titleSmall?.copyWith(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            subtitle: Text(participant.shortId),
                            trailing: TextButton(
                              onPressed: () => Navigator.push(
                                context,
                                MaterialPageRoute<void>(
                                  builder: (_) => const ParticipantPage(),
                                ),
                              ),
                              child: const Text('Change'),
                            ),
                          ),
                        ),
                        const SizedBox(height: 16),
                      ],
                      if (isSimulation) ...[
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 11,
                          ),
                          decoration: BoxDecoration(
                            color: palette.simulationBanner,
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: Row(
                            children: [
                              Icon(
                                Icons.science_outlined,
                                size: 18,
                                color: palette.onSimulationBanner,
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Text(
                                  'Simulation — example assessment data. Nothing is saved to history.',
                                  style: theme.textTheme.bodySmall?.copyWith(
                                    color: palette.onSimulationBanner,
                                    fontWeight: FontWeight.w600,
                                    height: 1.35,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 16),
                      ],

                      _AssessmentOptionCard(
                        title: 'Standard Audiometry',
                        subtitle: 'Listen to tones and answer Yes or No.',
                        icon: Icons.graphic_eq_rounded,
                        accentGradient: palette.brandGradient,
                        iconBg: palette.standardModeContainer,
                        iconColor: palette.standardMode,
                        onTap: () => _startStandard(context),
                      ),

                      const SizedBox(height: 16),
                      _AssessmentOptionCard(
                        title: 'Digits-in-Noise (DIN)',
                        subtitle: 'Practise entering three digits in order.',
                        icon: Icons.dialpad_rounded,
                        accentGradient: palette.brandGradient,
                        iconBg: scheme.secondaryContainer,
                        iconColor: scheme.secondary,
                        badgeLabel: 'Silent preview',
                        badgeIcon: Icons.volume_off_rounded,
                        badgeBg: scheme.secondaryContainer,
                        badgeFg: scheme.onSecondaryContainer,
                        actionLabel: 'Preview DIN',
                        onTap: () => Navigator.push(
                          context,
                          MaterialPageRoute<void>(
                            builder: (_) => const DigitsInNoisePage(),
                          ),
                        ),
                      ),

                      if (showFs) ...[
                        const SizedBox(height: 28),
                        SectionHeader(
                          title: 'IN DEVELOPMENT',
                          accentColor: palette.fsMode,
                        ),
                        const SizedBox(height: 12),
                        _AssessmentOptionCard(
                          title: 'FS Test Battery',
                          subtitle: 'Frequency selectivity module reserved for future release',
                          icon: Icons.analytics_outlined,
                          accentGradient: LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: [
                              palette.fsMode,
                              Color.lerp(
                                palette.fsMode,
                                const Color(0xFF9D6FF3),
                                0.5,
                              )!,
                            ],
                          ),
                          iconBg: palette.fsModeContainer,
                          iconColor: palette.fsMode,
                          badgeLabel: 'Under development',
                          badgeBg: palette.fsModeContainer,
                          badgeFg: palette.onFsModeContainer,
                          badgeIcon: Icons.construction_rounded,
                          isUpcoming: true,
                          onTap: () => _showFsDevelopmentNotice(context),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Future<void> _startStandard(BuildContext context) async {
    final participant = AssessmentSession.participant.value;
    final simulation = AssessmentSession.simulation;
    if (AssessmentSession.returnCheckRequired) return;
    if (participant == null ||
        !AssessmentSession.ready ||
        (!simulation && !AssessmentSession.hasSetup)) {
      final restart = await showDialog<bool>(
        context: context,
        builder: (dialogContext) => ClinicalDialog(
          title: 'Setup incomplete',
          subtitle: participant == null
              ? 'Select a participant before starting an assessment.'
              : 'Confirm your headphones and listening volume before starting an assessment.',
          icon: Icons.headphones_rounded,
          actions: [
            ClinicalDialogButton.primary(
              context: dialogContext,
              label: 'Continue setup',
              onPressed: () => Navigator.pop(dialogContext, true),
            ),
          ],
        ),
      );
      if (restart == true && context.mounted) {
        // Recover through the normal setup stack. Back must not expose an
        // incomplete Home session or accidentally start a different assessment.
        final navigator = Navigator.of(context);
        AssessmentSession.clear();
        navigator.pushNamedAndRemoveUntil('/', (_) => false);
        navigator.push(
          MaterialPageRoute<void>(builder: (_) => const ParticipantPage()),
        );
        if (participant != null) {
          AssessmentSession.select(participant);
          navigator.push(
            MaterialPageRoute<void>(
              builder: (_) => HeadphoneSetupPage.roomCheck(),
            ),
          );
        }
      }
      return;
    }
    await Navigator.push(
      context,
      MaterialPageRoute<void>(
        builder: (_) => StandardAudiometryPage(
          participant: participant,
          simulation: simulation,
        ),
      ),
    );
  }

  Future<void> _showFsDevelopmentNotice(BuildContext context) {
    return showDialog<void>(
      context: context,
      builder: (dialogContext) => ClinicalDialog(
        centered: true,
        tone: ClinicalDialogTone.secondary,
        icon: Icons.construction_rounded,
        title: 'FS Test Battery is under development',
        subtitle: 'This assessment is being kept in the app for future work, but it is not available to start right now.',
        actions: [
          ClinicalDialogButton.primary(
            context: dialogContext,
            label: 'Got it',
            tone: ClinicalDialogTone.secondary,
            onPressed: () => Navigator.pop(dialogContext),
          ),
        ],
      ),
    );
  }
}

class _AssessmentOptionCard extends StatelessWidget {
  const _AssessmentOptionCard({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.accentGradient,
    required this.iconBg,
    required this.iconColor,
    this.actionLabel = 'Start Assessment',
    required this.onTap,
    this.badgeLabel,
    this.badgeBg,
    this.badgeFg,
    this.badgeIcon,
    this.isUpcoming = false,
  });

  final String title;
  final String subtitle;
  final IconData icon;
  final LinearGradient accentGradient;
  final Color iconBg;
  final Color iconColor;
  final String? badgeLabel;
  final Color? badgeBg;
  final Color? badgeFg;
  final IconData? badgeIcon;
  final String actionLabel;
  final bool isUpcoming;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return AccentCard(
      accentGradient: accentGradient,
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 56,
                height: 56,
                decoration: BoxDecoration(
                  color: iconBg,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: iconColor.withValues(alpha: 0.18)),
                ),
                child: Icon(icon, color: iconColor, size: 28),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (badgeLabel != null) ...[
                      StatusTag(
                        label: badgeLabel!,
                        bg: badgeBg ?? scheme.surfaceContainerHigh,
                        fg: badgeFg ?? scheme.onSurfaceVariant,
                        icon: badgeIcon,
                      ),
                      const SizedBox(height: 8),
                    ],
                    Text(
                      title,
                      style: theme.textTheme.titleMedium?.copyWith(
                        color: scheme.onSurface,
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.25,
                      ),
                    ),
                    const SizedBox(height: 5),
                    Text(
                      subtitle,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: scheme.onSurfaceVariant,
                        fontWeight: FontWeight.w500,
                        height: 1.4,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 16),
            child: Divider(
              height: 1,
              color: scheme.outlineVariant.withValues(alpha: 0.55),
            ),
          ),
          if (isUpcoming)
            OutlinedButton.icon(
              onPressed: onTap,
              style: OutlinedButton.styleFrom(
                minimumSize: const Size.fromHeight(48),
                foregroundColor: iconColor,
                side: BorderSide(color: iconColor.withValues(alpha: 0.45)),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              icon: const Icon(Icons.info_outline_rounded, size: 18),
              label: const Text(
                'View Details',
                style: TextStyle(fontWeight: FontWeight.w700),
              ),
            )
          else
            GradientActionButton(
              enabled: true,
              label: actionLabel,
              icon: Icons.play_arrow_rounded,
              onPressed: onTap,
            ),
        ],
      ),
    );
  }
}
