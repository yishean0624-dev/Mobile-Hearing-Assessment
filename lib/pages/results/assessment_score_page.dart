import 'package:flutter/material.dart';
import 'package:mobile_hearing_app/app/theme/app_theme.dart';
import 'package:mobile_hearing_app/pages/results/assessment_report_page.dart';
import 'package:mobile_hearing_app/services/utils/app_translations.dart';
import 'package:mobile_hearing_app/services/utils/record_time.dart';
import 'package:mobile_hearing_app/widgets/results/gauge_painter.dart';
import 'package:mobile_hearing_app/widgets/results/participant_summary.dart';
import 'package:mobile_hearing_app/widgets/shared/clinical_ui_components.dart';

class ScoreGaugeScreen extends StatelessWidget {
  final Map<String, dynamic> data;

  const ScoreGaugeScreen({super.key, required this.data});

  Color _scoreAccent(int score, ClinicalPalette palette, ColorScheme scheme) {
    if (score >= 80) return palette.standardMode;
    if (score >= 65) return scheme.tertiary;
    if (score >= 50) return palette.onSimulationBanner;
    return scheme.error;
  }

  int _activeBandIndex(int score) {
    if (score >= 80) return 0;
    if (score >= 65) return 1;
    if (score >= 50) return 2;
    return 3;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final palette = theme.extension<ClinicalPalette>() ?? ClinicalPalette.light;

    final int score = (data['score'] as num?)?.toInt() ?? 0;
    final bool isFsTest = data['type'] == 'fs_test';
    String status = data['status']?.toString() ?? 'Completed';
    if (status == 'Completed' && !isFsTest) {
      status = 'Good Hearing';
    }

    final scoreColor = _scoreAccent(score, palette, scheme);
    final activeBand = _activeBandIndex(score);
    final accentGradient = isFsTest
        ? LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              palette.fsMode,
              Color.lerp(palette.fsMode, const Color(0xFF9D6FF3), 0.5)!,
            ],
          )
        : palette.brandGradient;

    final ptaLeft = data['ptaLeft'];
    final ptaRight = data['ptaRight'];
    final canGoBack = Navigator.canPop(context);

    return Scaffold(
      backgroundColor: scheme.surface,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        automaticallyImplyLeading: false,
        leadingWidth: canGoBack ? 64 : null,
        titleSpacing: canGoBack ? 8 : null,
        leading: canGoBack
            ? CircleBackButton(
                tooltip: MaterialLocalizations.of(context).backButtonTooltip,
              )
            : null,
        title: FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerLeft,
          child: Text(
            isFsTest ? 'FS Assessment' : 'Assessment Summary',
            maxLines: 1,
            style: TextStyle(
              color: scheme.onSurface,
              fontSize: 19,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ),
      body: SafeArea(
        child: Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 480),
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (data['simulation'] == true) ...[
                    const SimulationBanner(
                      message: 'Simulation — example data. Not saved to history.',
                    ),
                    const SizedBox(height: 12),
                  ],

                  ParticipantSummary(
                    result: data,
                    completedAtLabel:
                        'Completed: ${recordTime(data['completedAt'])}',
                  ),
                  const SizedBox(height: 12),

                  // Hero score / completion card with radial score ring
                  AccentCard(
                    accentGradient: accentGradient,
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Align(
                          alignment: Alignment.center,
                          child: StatusTag(
                            label: isFsTest
                                ? 'FS Test Battery'
                                : 'Standard Audiometry',
                            icon: isFsTest
                                ? Icons.analytics_outlined
                                : Icons.graphic_eq_rounded,
                            bg: isFsTest
                                ? palette.fsModeContainer
                                : palette.standardModeContainer,
                            fg: isFsTest
                                ? palette.onFsModeContainer
                                : palette.onStandardModeContainer,
                          ),
                        ),
                        const SizedBox(height: 18),
                        if (!isFsTest) ...[
                          Center(
                            child: SizedBox(
                              width: 152,
                              height: 152,
                              child: Stack(
                                alignment: Alignment.center,
                                children: [
                                  Positioned.fill(
                                    child: CustomPaint(
                                      painter: GaugePainter(
                                        score,
                                        small: false,
                                        activeColor: scoreColor,
                                        trackColor: scheme.outlineVariant,
                                        gradientColors: score >= 80
                                            ? [
                                                palette.fsMode,
                                                palette.standardMode,
                                              ]
                                            : [
                                                scoreColor.withValues(
                                                  alpha: 0.65,
                                                ),
                                                scoreColor,
                                              ],
                                        thumbSurfaceColor:
                                            scheme.surfaceContainerLowest,
                                      ),
                                    ),
                                  ),
                                  Column(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Text(
                                        '$score',
                                        style: theme.textTheme.displaySmall
                                            ?.copyWith(
                                              fontWeight: FontWeight.w800,
                                              color: scheme.onSurface,
                                              height: 1.05,
                                              letterSpacing: -1.0,
                                              fontFeatures: const [
                                                FontFeature.tabularFigures(),
                                              ],
                                            ),
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        'out of 100',
                                        style: theme.textTheme.labelSmall
                                            ?.copyWith(
                                              color: scheme.onSurfaceVariant,
                                              fontWeight: FontWeight.w600,
                                            ),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                          ),
                          const SizedBox(height: 12),
                          Text(
                            status,
                            textAlign: TextAlign.center,
                            style: theme.textTheme.titleMedium?.copyWith(
                              color: scoreColor,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          if (ptaLeft != null || ptaRight != null) ...[
                            const SizedBox(height: 10),
                            Wrap(
                              alignment: WrapAlignment.center,
                              spacing: 8,
                              runSpacing: 8,
                              children: [
                                if (ptaLeft != null)
                                  MetaTag(
                                    icon: Icons.hearing_rounded,
                                    label: 'Left avg: $ptaLeft rel.',
                                  ),
                                if (ptaRight != null)
                                  MetaTag(
                                    icon: Icons.hearing_rounded,
                                    label: 'Right avg: $ptaRight rel.',
                                  ),
                              ],
                            ),
                          ],
                        ] else ...[
                          Center(
                            child: Container(
                              width: 68,
                              height: 68,
                              decoration: BoxDecoration(
                                color: palette.fsModeContainer,
                                borderRadius: BorderRadius.circular(20),
                                border: Border.all(
                                  color: palette.fsMode.withValues(alpha: 0.2),
                                ),
                              ),
                              child: Icon(
                                Icons.analytics_rounded,
                                size: 34,
                                color: palette.fsMode,
                              ),
                            ),
                          ),
                          const SizedBox(height: 16),
                          Text(
                            'FS Battery Complete',
                            textAlign: TextAlign.center,
                            style: theme.textTheme.headlineSmall?.copyWith(
                              fontWeight: FontWeight.w800,
                              color: scheme.onSurface,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            'The two-phase assessment is complete. View the assessment report to compare recorded levels.',
                            textAlign: TextAlign.center,
                            style: theme.textTheme.bodyMedium?.copyWith(
                              color: scheme.onSurfaceVariant,
                              height: 1.45,
                            ),
                          ),
                        ],
                        Padding(
                          padding: const EdgeInsets.symmetric(vertical: 16),
                          child: Divider(
                            height: 1,
                            color: scheme.outlineVariant.withValues(alpha: 0.55),
                          ),
                        ),
                        GradientActionButton(
                          enabled: true,
                          label: 'View Assessment Report',
                          icon: Icons.show_chart_rounded,
                          onPressed: () => Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (context) =>
                                  ClinicalAudiogramScreen(data: data),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),

                  if (!isFsTest) ...[
                    const SizedBox(height: 22),
                    SectionHeader(
                      title: 'SCORE GUIDE',
                      accentColor: palette.standardMode,
                    ),
                    const SizedBox(height: 12),
                    AccentCard(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Text(
                            t('what_score_mean'),
                            style: theme.textTheme.titleSmall?.copyWith(
                              fontWeight: FontWeight.w800,
                              color: scheme.onSurface,
                            ),
                          ),
                          const SizedBox(height: 10),
                          _ScoreLegendRow(
                            color: palette.standardMode,
                            label: t('good_hearing'),
                            range: '80 - 100',
                            highlighted: activeBand == 0,
                          ),
                          _ScoreLegendRow(
                            color: scheme.tertiary,
                            label: t('mild'),
                            range: '65 - 79',
                            highlighted: activeBand == 1,
                          ),
                          _ScoreLegendRow(
                            color: palette.onSimulationBanner,
                            label: t('moderate'),
                            range: '50 - 64',
                            highlighted: activeBand == 2,
                          ),
                          _ScoreLegendRow(
                            color: scheme.error,
                            label: t('severe'),
                            range: '< 50',
                            highlighted: activeBand == 3,
                          ),
                        ],
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _ScoreLegendRow extends StatelessWidget {
  const _ScoreLegendRow({
    required this.color,
    required this.label,
    required this.range,
    required this.highlighted,
  });

  final Color color;
  final String label;
  final String range;
  final bool highlighted;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      margin: const EdgeInsets.symmetric(vertical: 2),
      decoration: BoxDecoration(
        color: highlighted ? color.withValues(alpha: 0.1) : Colors.transparent,
        borderRadius: BorderRadius.circular(12),
        border: highlighted
            ? Border.all(color: color.withValues(alpha: 0.35))
            : null,
      ),
      child: Row(
        children: [
          Container(
            width: 10,
            height: 10,
            decoration: BoxDecoration(color: color, shape: BoxShape.circle),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              label,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: scheme.onSurface,
                fontWeight: highlighted ? FontWeight.w800 : FontWeight.w600,
              ),
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: highlighted
                  ? color.withValues(alpha: 0.16)
                  : scheme.surfaceContainerLow,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Text(
              range,
              style: theme.textTheme.labelMedium?.copyWith(
                color: highlighted ? color : scheme.onSurfaceVariant,
                fontWeight: FontWeight.w700,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
