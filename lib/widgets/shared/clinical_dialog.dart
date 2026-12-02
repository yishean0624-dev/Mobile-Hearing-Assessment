import 'package:flutter/material.dart';
import 'package:mobile_hearing_app/app/theme/app_theme.dart';

enum ClinicalDialogTone { primary, secondary, danger }

/// Clean, consistent modal dialog container used across the app.
class ClinicalDialog extends StatelessWidget {
  const ClinicalDialog({
    super.key,
    required this.title,
    this.subtitle,
    this.icon,
    this.tone = ClinicalDialogTone.primary,
    this.centered = false,
    this.showCloseButton = false,
    this.content,
    this.actions = const [],
    this.stackActions = false,
    this.maxWidth = 400,
  });

  final String title;
  final String? subtitle;
  final IconData? icon;
  final ClinicalDialogTone tone;
  final bool centered;
  final bool showCloseButton;
  final Widget? content;
  final List<Widget> actions;
  final bool stackActions;
  final double maxWidth;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final clinical =
        theme.extension<ClinicalPalette>() ?? ClinicalPalette.light;

    final (iconColor, iconBg, topGradient) = switch (tone) {
      ClinicalDialogTone.primary => (
        clinical.standardMode,
        clinical.standardModeContainer,
        clinical.brandGradient,
      ),
      ClinicalDialogTone.secondary => (
        clinical.fsMode,
        clinical.fsModeContainer,
        LinearGradient(
          colors: [
            clinical.fsMode,
            Color.lerp(clinical.fsMode, clinical.standardMode, 0.45)!,
          ],
        ),
      ),
      ClinicalDialogTone.danger => (
        scheme.error,
        scheme.errorContainer,
        LinearGradient(
          colors: [scheme.error, scheme.error.withValues(alpha: 0.72)],
        ),
      ),
    };

    Widget buildHeader() {
      if (centered) {
        return Column(
          children: [
            if (icon != null) ...[
              Container(
                width: 54,
                height: 54,
                decoration: BoxDecoration(
                  color: iconBg,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Icon(icon, size: 26, color: iconColor),
              ),
              const SizedBox(height: 16),
            ],
            Text(
              title,
              textAlign: TextAlign.center,
              style: theme.textTheme.titleLarge?.copyWith(
                fontSize: 19,
                fontWeight: FontWeight.w800,
                letterSpacing: -0.3,
                color: scheme.onSurface,
              ),
            ),
            if (subtitle != null) ...[
              const SizedBox(height: 8),
              Text(
                subtitle!,
                textAlign: TextAlign.center,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: scheme.onSurfaceVariant,
                  height: 1.45,
                ),
              ),
            ],
          ],
        );
      }

      return Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (icon != null) ...[
            Container(
              width: 42,
              height: 42,
              decoration: BoxDecoration(
                color: iconBg,
                borderRadius: BorderRadius.circular(13),
              ),
              child: Icon(icon, size: 21, color: iconColor),
            ),
            const SizedBox(width: 12),
          ],
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.25,
                    color: scheme.onSurface,
                  ),
                ),
                if (subtitle != null) ...[
                  const SizedBox(height: 3),
                  Text(
                    subtitle!,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: scheme.onSurfaceVariant,
                      height: 1.38,
                    ),
                  ),
                ],
              ],
            ),
          ),
          if (showCloseButton)
            IconButton(
              onPressed: () => Navigator.pop(context),
              visualDensity: VisualDensity.compact,
              tooltip: 'Close',
              style: IconButton.styleFrom(
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
              icon: Icon(
                Icons.close_rounded,
                size: 20,
                color: scheme.onSurfaceVariant,
              ),
            ),
        ],
      );
    }

    Widget buildActions() {
      if (actions.isEmpty) return const SizedBox.shrink();
      if (stackActions || actions.length > 2) {
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (var i = 0; i < actions.length; i++) ...[
              if (i > 0) const SizedBox(height: 8),
              actions[i],
            ],
          ],
        );
      }
      if (actions.length == 1) {
        return SizedBox(width: double.infinity, child: actions.single);
      }
      return Row(
        children: [
          Expanded(child: actions[0]),
          const SizedBox(width: 10),
          Expanded(child: actions[1]),
        ],
      );
    }

    return Dialog(
      backgroundColor: Colors.transparent,
      elevation: 0,
      insetPadding: const EdgeInsets.symmetric(horizontal: 22, vertical: 24),
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: maxWidth),
        child: Container(
          decoration: BoxDecoration(
            color: scheme.surfaceContainerLowest,
            borderRadius: BorderRadius.circular(24),
            border: Border.all(
              color: scheme.outlineVariant.withValues(alpha: 0.65),
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.14),
                blurRadius: 28,
                offset: const Offset(0, 12),
              ),
            ],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(23),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Container(
                  height: 3.5,
                  decoration: BoxDecoration(gradient: topGradient),
                ),
                Padding(
                  padding: EdgeInsets.fromLTRB(
                    22,
                    20,
                    22,
                    content == null && actions.isEmpty ? 18 : 0,
                  ),
                  child: buildHeader(),
                ),
                if (content != null)
                  Flexible(
                    child: SingleChildScrollView(
                      padding: EdgeInsets.fromLTRB(
                        22,
                        14,
                        22,
                        actions.isEmpty ? 18 : 4,
                      ),
                      child: content!,
                    ),
                  ),
                if (actions.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(22, 14, 22, 18),
                    child: buildActions(),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Clean button styles for use inside [ClinicalDialog.actions].
class ClinicalDialogButton {
  static Widget primary({
    required BuildContext context,
    required String label,
    required VoidCallback? onPressed,
    ClinicalDialogTone tone = ClinicalDialogTone.primary,
  }) {
    final scheme = Theme.of(context).colorScheme;
    final clinical =
        Theme.of(context).extension<ClinicalPalette>() ?? ClinicalPalette.light;
    final (bg, fg) = switch (tone) {
      ClinicalDialogTone.primary => (clinical.standardMode, scheme.onPrimary),
      ClinicalDialogTone.secondary => (clinical.fsMode, scheme.onSecondary),
      ClinicalDialogTone.danger => (scheme.error, scheme.onError),
    };
    return FilledButton(
      onPressed: onPressed,
      style: FilledButton.styleFrom(
        backgroundColor: bg,
        foregroundColor: fg,
        minimumSize: const Size(0, 46),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(13)),
      ),
      child: Text(label, style: const TextStyle(fontWeight: FontWeight.w700)),
    );
  }

  static Widget secondary({
    required BuildContext context,
    required String label,
    required VoidCallback? onPressed,
    bool danger = false,
  }) {
    final scheme = Theme.of(context).colorScheme;
    return OutlinedButton(
      onPressed: onPressed,
      style: OutlinedButton.styleFrom(
        foregroundColor: danger ? scheme.error : scheme.onSurface,
        side: BorderSide(
          color: danger
              ? scheme.error.withValues(alpha: 0.45)
              : scheme.outlineVariant,
        ),
        minimumSize: const Size(0, 46),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(13)),
      ),
      child: Text(label, style: const TextStyle(fontWeight: FontWeight.w700)),
    );
  }

  static Widget subtle({
    required BuildContext context,
    required String label,
    required VoidCallback? onPressed,
  }) {
    final scheme = Theme.of(context).colorScheme;
    return TextButton(
      onPressed: onPressed,
      style: TextButton.styleFrom(
        foregroundColor: scheme.onSurfaceVariant,
        minimumSize: const Size(0, 42),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
      child: Text(label, style: const TextStyle(fontWeight: FontWeight.w600)),
    );
  }
}

/// Airy, minimal grouped metadata list for dialogs (no heavy nested boxes).
class ClinicalDialogInfoCard extends StatelessWidget {
  const ClinicalDialogInfoCard({super.key, required this.rows});

  final List<ClinicalDialogInfoRow> rows;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      decoration: BoxDecoration(
        color: scheme.surfaceContainerLow,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        children: [
          for (var i = 0; i < rows.length; i++) ...[
            if (i > 0)
              Divider(
                height: 1,
                indent: 14,
                endIndent: 14,
                color: scheme.outlineVariant.withValues(alpha: 0.55),
              ),
            rows[i],
          ],
        ],
      ),
    );
  }
}

class ClinicalDialogInfoRow extends StatelessWidget {
  const ClinicalDialogInfoRow({
    super.key,
    required this.label,
    required this.value,
    this.highlight = false,
  });

  final String label;
  final String value;
  final bool highlight;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final clinical =
        theme.extension<ClinicalPalette>() ?? ClinicalPalette.light;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            flex: 2,
            child: Text(
              label,
              style: theme.textTheme.bodySmall?.copyWith(
                color: scheme.onSurfaceVariant,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            flex: 3,
            child: Text(
              value,
              textAlign: TextAlign.right,
              style: theme.textTheme.bodySmall?.copyWith(
                color: highlight ? clinical.standardMode : scheme.onSurface,
                fontWeight: FontWeight.w700,
                height: 1.35,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
