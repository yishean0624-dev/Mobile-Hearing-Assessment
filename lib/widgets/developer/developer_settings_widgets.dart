import 'package:flutter/material.dart';
import 'package:mobile_hearing_app/app/theme/app_theme.dart';
import 'package:mobile_hearing_app/logic/assessment_shared/test_mode.dart';
import 'package:mobile_hearing_app/pages/developer/simulation_page.dart';
import 'package:mobile_hearing_app/widgets/shared/clinical_ui_components.dart';

class DeveloperSectionHeader extends StatelessWidget {
  final String title;
  final Color? accentColor;

  const DeveloperSectionHeader({
    super.key,
    required this.title,
    this.accentColor,
  });

  @override
  Widget build(BuildContext context) {
    return SectionHeader(
      title: title.toUpperCase(),
      accentColor: accentColor ?? Theme.of(context).colorScheme.primary,
    );
  }
}

class DeveloperIconBadge extends StatelessWidget {
  final IconData icon;
  final Color iconColor;
  final Color backgroundColor;
  final double size;

  const DeveloperIconBadge({
    super.key,
    required this.icon,
    required this.iconColor,
    required this.backgroundColor,
    this.size = 42,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Icon(icon, color: iconColor, size: size * 0.52),
    );
  }
}

class SimulationModeTile extends StatelessWidget {
  final TestMode mode;
  final ClinicalPalette clinical;

  const SimulationModeTile({
    super.key,
    required this.mode,
    required this.clinical,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final isStandard = mode == TestMode.standard;
    final accentColor = isStandard ? clinical.standardMode : clinical.fsMode;
    final containerColor = isStandard
        ? clinical.standardModeContainer
        : clinical.fsModeContainer;

    return InkWell(
      onTap: () => Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => SimulationScreen(mode: mode)),
      ),
      borderRadius: BorderRadius.circular(14),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        child: Row(
          children: [
            DeveloperIconBadge(
              icon: isStandard ? Icons.hearing_rounded : Icons.waves_rounded,
              iconColor: accentColor,
              backgroundColor: containerColor,
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    isStandard
                        ? 'Standard Audiometry Example'
                        : 'FS Test Battery Example',
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                      color: scheme.onSurface,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    isStandard
                        ? 'Pure-tone threshold response & left/right summary'
                        : 'Phase-difference check & bilateral response summary',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: scheme.onSurfaceVariant,
                      height: 1.35,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Icon(
              Icons.chevron_right_rounded,
              color: scheme.onSurfaceVariant,
            ),
          ],
        ),
      ),
    );
  }
}
