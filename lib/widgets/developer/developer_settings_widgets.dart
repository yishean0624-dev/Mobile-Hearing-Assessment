import 'package:flutter/material.dart';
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
