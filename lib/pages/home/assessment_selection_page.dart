import 'package:flutter/material.dart';
import 'package:mobile_hearing_app/app/theme/app_theme.dart';
import 'package:mobile_hearing_app/core/services/assessment_session.dart';
import 'package:mobile_hearing_app/core/services/developer_settings.dart';
import 'package:mobile_hearing_app/domain/assessment_shared/test_mode.dart';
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
        AssessmentSession.participant,
      ]),
      builder: (context, _) {
        final participant = AssessmentSession.participant.value;
        final isSimulation = AssessmentSession.simulation;
        final showFs = DeveloperSettings.showFs.value;
        final displayName = (participant?.name.trim().isNotEmpty ?? false)
            ? participant!.name.trim()
            : 'there';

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

                      // Participant Welcome Card
                      AccentCard(
                        padding: const EdgeInsets.all(22),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Container(
                                  padding: const EdgeInsets.all(2),
                                  decoration: BoxDecoration(
                                    gradient: palette.brandGradient,
                                    borderRadius: BorderRadius.circular(16),
                                  ),
                                  child: ClipRRect(
                                    borderRadius: BorderRadius.circular(14),
                                    child: Image.asset(
                                      'assets/images/auricheck_logo.png',
                                      width: 44,
                                      height: 44,
                                      fit: BoxFit.cover,
                                      semanticLabel: 'Auricheck logo',
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        'AURICHECK',
                                        style: theme.textTheme.labelSmall
                                            ?.copyWith(
                                              color: scheme.primary,
                                              fontWeight: FontWeight.w800,
                                              letterSpacing: 1.2,
                                            ),
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        'Clinical Hearing Suite',
                                        style: theme.textTheme.bodySmall
                                            ?.copyWith(
                                              color: scheme.onSurfaceVariant,
                                              fontWeight: FontWeight.w500,
                                            ),
                                      ),
                                    ],
                                  ),
                                ),
                                if (participant != null)
                                  StatusTag(
                                    label: 'Ready',
                                    icon: Icons.verified_rounded,
                                    bg: palette.standardModeContainer,
                                    fg: palette.onStandardModeContainer,
                                  ),
                              ],
                            ),

                            Padding(
                              padding: const EdgeInsets.symmetric(vertical: 16),
                              child: Divider(
                                height: 1,
                                color: scheme.outlineVariant.withValues(
                                  alpha: 0.55,
                                ),
                              ),
                            ),

                            Text(
                              'Hello,',
                              style: theme.textTheme.bodyMedium?.copyWith(
                                color: scheme.onSurfaceVariant,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              displayName,
                              maxLines: 3,
                              overflow: TextOverflow.fade,
                              style: theme.textTheme.headlineSmall?.copyWith(
                                fontWeight: FontWeight.w800,
                                letterSpacing: -0.4,
                                height: 1.2,
                                color: scheme.onSurface,
                              ),
                            ),
                            if (participant != null) ...[
                              const SizedBox(height: 12),
                              Wrap(
                                spacing: 8,
                                runSpacing: 6,
                                children: [
                                  _MetaTag(
                                    icon: Icons.person_outline_rounded,
                                    label: participant.gender.label,
                                  ),
                                  _MetaTag(
                                    icon: Icons.cake_outlined,
                                    label: 'Age ${participant.age}',
                                  ),
                                ],
                              ),
                            ],
                          ],
                        ),
                      ),

                      const SizedBox(height: 28),

                      // Category 1: Available Assessments
                      SectionHeader(
                        title: showFs
                            ? 'AVAILABLE ASSESSMENTS'
                            : 'YOUR ASSESSMENTS',
                        accentColor: palette.standardMode,
                      ),
                      const SizedBox(height: 12),

                      _AssessmentOptionCard(
                        title: 'Standard Audiometry',
                        subtitle: 'Pure-tone hearing threshold screening in a quiet environment',
                        icon: Icons.graphic_eq_rounded,
                        accentGradient: palette.brandGradient,
                        iconBg: palette.standardModeContainer,
                        iconColor: palette.standardMode,
                        badgeLabel: 'Available',
                        badgeBg: palette.standardModeContainer,
                        badgeFg: palette.onStandardModeContainer,
                        badgeIcon: Icons.play_circle_outline_rounded,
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

class _MetaTag extends StatelessWidget {
  const _MetaTag({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: scheme.surfaceContainerLow,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: scheme.onSurfaceVariant),
          const SizedBox(width: 5),
          Text(
            label,
            style: theme.textTheme.labelMedium?.copyWith(
              color: scheme.onSurfaceVariant,
              fontWeight: FontWeight.w600,
            ),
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
    required this.badgeLabel,
    required this.badgeBg,
    required this.badgeFg,
    required this.mode,
    required this.onTap,
    this.badgeIcon,
    this.isUpcoming = false,
  });

  final String title;
  final String subtitle;
  final IconData icon;
  final LinearGradient accentGradient;
  final Color iconBg;
  final Color iconColor;
  final String badgeLabel;
  final Color badgeBg;
  final Color badgeFg;
  final IconData? badgeIcon;
  final TestMode mode;
  final bool isUpcoming;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(22),
        onTap: onTap,
        child: AccentCard(
          accentGradient: accentGradient,
          padding: const EdgeInsets.all(18),
          child: Row(
            children: [
              Container(
                width: 54,
                height: 54,
                decoration: BoxDecoration(
                  color: iconBg,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: iconColor.withValues(alpha: 0.16)),
                ),
                child: Icon(icon, color: iconColor, size: 26),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    StatusTag(
                      label: badgeLabel,
                      bg: badgeBg,
                      fg: badgeFg,
                      icon: badgeIcon,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      title,
                      style: theme.textTheme.titleMedium?.copyWith(
                        color: scheme.onSurface,
                        fontSize: 17.5,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.2,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      subtitle,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: scheme.onSurfaceVariant,
                        fontWeight: FontWeight.w500,
                        height: 1.38,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  color: scheme.surfaceContainerLow,
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: scheme.outlineVariant.withValues(alpha: 0.6),
                  ),
                ),
                child: Icon(
                  isUpcoming
                      ? Icons.info_outline_rounded
                      : Icons.arrow_forward_rounded,
                  color: isUpcoming ? iconColor : scheme.onSurface,
                  size: 17,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
