import 'package:flutter/material.dart';
import 'package:mobile_hearing_app/core/utils/app_translations.dart';

import 'package:mobile_hearing_app/domain/assessment_shared/test_mode.dart';
import 'package:mobile_hearing_app/pages/take_assessment/shared/participant_details_page.dart';
import 'package:mobile_hearing_app/core/services/developer_settings.dart';
import 'package:mobile_hearing_app/app/theme/app_theme.dart';

class HomeTab extends StatelessWidget {
  const HomeTab({super.key});
  @override
  Widget build(BuildContext context) {
    final palette =
        Theme.of(context).extension<ClinicalPalette>() ?? ClinicalPalette.light;
    final scheme = Theme.of(context).colorScheme;
    return AnimatedBuilder(
      animation: Listenable.merge([
        DeveloperSettings.showFs,
        DeveloperSettings.simulation,
      ]),
      builder: (context, _) => Scaffold(
        backgroundColor: scheme.surface,
        appBar: AppBar(
          title: Text(
            t('dashboard'),
            style: const TextStyle(fontWeight: FontWeight.w700),
          ),
          automaticallyImplyLeading: false,
          backgroundColor: Colors.transparent,
          elevation: 0,
        ),
        body: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(
              horizontal: 24.0,
              vertical: 10.0,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(16),
                      child: Image.asset(
                        'assets/images/auricheck_logo.png',
                        width: 56,
                        height: 56,
                        fit: BoxFit.cover,
                        semanticLabel: 'Auricheck logo',
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Auricheck',
                            style: TextStyle(
                              fontSize: 18,
                              color: scheme.primary,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 4),
                          const Text(
                            "Ready for your checkup?",
                            style: TextStyle(
                              fontSize: 22,
                              fontWeight: FontWeight.bold,
                              color: Colors.black87,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 40),
                const Text(
                  "Select an Assessment",
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: Colors.black87,
                  ),
                ),
                const SizedBox(height: 16),
                _buildPremiumCard(
                  context: context,
                  title: "Standard Audiometry",
                  subtitle: "Prototype tone assessment in a quiet environment",
                  icon: Icons.speed,
                  colors: [palette.standardMode, palette.standardMode],
                  mode: TestMode.standard,
                ),
                const SizedBox(height: 16),
                if (DeveloperSettings.showFs.value)
                  _buildPremiumCard(
                    context: context,
                    title: "FS Test Battery",
                    subtitle: "Reserved for future development",
                    icon: Icons.analytics,
                    colors: [palette.fsMode, palette.fsMode],
                    mode: TestMode.fsTest,
                    statusLabel: "Under development",
                    onTap: () => _showFsDevelopmentNotice(context),
                  ),
                const SizedBox(height: 30),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildPremiumCard({
    required BuildContext context,
    required String title,
    required String subtitle,
    required IconData icon,
    required List<Color> colors,
    required TestMode mode,
    String? statusLabel,
    VoidCallback? onTap,
  }) {
    return GestureDetector(
      onTap:
          onTap ??
          () => Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => ParticipantDetailsScreen(
                mode: mode,
                simulation: DeveloperSettings.simulation.value,
              ),
            ),
          ),
      child: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: colors,
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(20),
          boxShadow: [
            BoxShadow(
              color: colors[1].withValues(alpha: 0.4),
              blurRadius: 12,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        padding: const EdgeInsets.all(20),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.2),
                shape: BoxShape.circle,
              ),
              child: Icon(icon, color: Colors.white, size: 28),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (statusLabel != null) ...[
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 9,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.18),
                        borderRadius: BorderRadius.circular(999),
                        border: Border.all(
                          color: Colors.white.withValues(alpha: 0.38),
                        ),
                      ),
                      child: Text(
                        statusLabel,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                  ],
                  Text(
                    title,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    subtitle,
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.9),
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ),
            const Icon(Icons.arrow_forward_ios, color: Colors.white, size: 16),
          ],
        ),
      ),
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
