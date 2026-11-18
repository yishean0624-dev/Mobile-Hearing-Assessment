import 'package:flutter/material.dart';
import 'package:mobile_hearing_app/app/theme/app_theme.dart';
import 'package:mobile_hearing_app/domain/assessment_shared/test_mode.dart';
import 'package:mobile_hearing_app/pages/developer_tools/simulation_page.dart';

class DeveloperSectionHeader extends StatelessWidget {
  final String title;
  const DeveloperSectionHeader({super.key, required this.title});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4),
      child: Text(
        title.toUpperCase(),
        style: theme.textTheme.labelMedium?.copyWith(
          fontWeight: FontWeight.w700,
          letterSpacing: 0.8,
          color: theme.colorScheme.primary,
        ),
      ),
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
    final isStandard = mode == TestMode.standard;
    final accentColor = isStandard ? clinical.standardMode : clinical.fsMode;
    final containerColor = isStandard
        ? clinical.standardModeContainer
        : clinical.fsModeContainer;

    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      leading: Container(
        width: 42,
        height: 42,
        decoration: BoxDecoration(
          color: containerColor,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Icon(
          isStandard ? Icons.hearing_rounded : Icons.waves_rounded,
          color: accentColor,
        ),
      ),
      title: Text(
        isStandard ? 'Standard Audiometry Example' : 'FS Test Battery Example',
        style: const TextStyle(fontWeight: FontWeight.w600),
      ),
      subtitle: Text(
        isStandard
            ? 'Pure-tone threshold response & left/right summary'
            : 'Phase-difference check & bilateral response summary',
      ),
      trailing: const Icon(Icons.chevron_right_rounded),
      onTap: () => Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => SimulationScreen(mode: mode)),
      ),
    );
  }
}
