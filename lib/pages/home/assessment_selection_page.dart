import 'package:flutter/material.dart';
import 'package:mobile_hearing_app/app/theme/app_theme.dart';
import 'package:mobile_hearing_app/services/assessment_session.dart';
import 'package:mobile_hearing_app/services/developer_settings.dart';
import 'package:mobile_hearing_app/logic/assessment_shared/test_mode.dart';
import 'package:mobile_hearing_app/pages/assessments/standard_audiometry/standard_audiometry_page.dart';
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
                        subtitle: 'Pure-tone hearing threshold screening in a quiet environment',
                        icon: Icons.graphic_eq_rounded,
                        accentGradient: palette.brandGradient,
                        iconBg: palette.standardModeContainer,
                        iconColor: palette.standardMode,
                        mode: TestMode.standard,
                        onTap: () => Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) => StandardAudiometryPage(
                              participant: AssessmentSession.participant.value,
                              simulation: AssessmentSession.simulation,
                            ),
                          ),
                        ),
                      ),

                      // Category 2: In Development (shown only when FS is toggled on)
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
                          mode: TestMode.fsTest,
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

  Future<void> _showFsDevelopmentNotice(BuildContext context) {
    final palette =
        Theme.of(context).extension<ClinicalPalette>() ?? ClinicalPalette.light;
    final scheme = Theme.of(context).colorScheme;

    return showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        icon: Icon(Icons.construction_rounded, color: palette.fsMode, size: 36),
        title: const Text('FS Test Battery is under development'),
        content: const Text(
          'This assessment is being kept in the app for future work, but it is not available to start right now.',
        ),
        actions: [
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: scheme.secondary,
              foregroundColor: scheme.onSecondary,
            ),
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Got it'),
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
    required this.mode,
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
  final TestMode mode;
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
              label: 'Start Assessment',
              icon: Icons.play_arrow_rounded,
              onPressed: onTap,
            ),
        ],
      ),
    );
  }
}
