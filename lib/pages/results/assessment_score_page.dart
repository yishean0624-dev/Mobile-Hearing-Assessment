import 'package:mobile_hearing_app/logic/assessment_shared/assessment_score.dart';
import 'package:flutter/material.dart';
import 'package:mobile_hearing_app/app/theme/app_theme.dart';
import 'package:mobile_hearing_app/pages/results/assessment_report_page.dart';
import 'package:mobile_hearing_app/core/utils/app_translations.dart';
import 'package:mobile_hearing_app/core/utils/record_time.dart';
import 'package:mobile_hearing_app/widgets/results/gauge_painter.dart';
import 'package:mobile_hearing_app/widgets/results/participant_summary.dart';
import 'package:mobile_hearing_app/widgets/shared/clinical_ui_components.dart';

class ScoreGaugeScreen extends StatelessWidget {
  final Map<String, dynamic> data;

  const ScoreGaugeScreen({super.key, required this.data});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final palette = theme.extension<ClinicalPalette>() ?? ClinicalPalette.light;

    final score = assessmentScore(data);
    final bool isFsTest = data['type'] == 'fs_test';
    final scoreColor = palette.standardMode;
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
                      message:
                          'Simulation — example data. Not saved to history.',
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
                            allowWrap: true,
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
                          if (score != null)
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
                                          gradientColors: [
                                            palette.fsMode,
                                            palette.standardMode,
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
                            score == null
                                ? 'Score unavailable'
                                : 'Relative score',
                            textAlign: TextAlign.center,
                            style: theme.textTheme.titleMedium?.copyWith(
                              color: palette.onStandardModeContainer,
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
                                    label: 'Left average: $ptaLeft',
                                    allowWrap: true,
                                  ),
                                if (ptaRight != null)
                                  MetaTag(
                                    icon: Icons.hearing_rounded,
                                    label: 'Right average: $ptaRight',
                                    allowWrap: true,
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
                            'The two-phase assessment is complete.',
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
                            color: scheme.outlineVariant.withValues(
                              alpha: 0.55,
                            ),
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

                  if (!isFsTest && score != null) ...[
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
                          Text(
                            'Each ear’s average uses the app’s 0–100 scale for the tones tested. The app subtracts the higher average from 100. A higher score means a lower average tone level.\n\nThis score is in relative units. It cannot be read as dB SPL, dB HL or a percentage of hearing.',
                            style: theme.textTheme.bodyMedium?.copyWith(
                              color: scheme.onSurfaceVariant,
                              height: 1.45,
                            ),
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
