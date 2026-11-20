import 'package:flutter/material.dart';
import 'package:mobile_hearing_app/app/theme/app_theme.dart';
import 'package:mobile_hearing_app/services/assessment_session.dart';
import 'package:mobile_hearing_app/pages/developer/developer_settings_page.dart';
import 'package:mobile_hearing_app/pages/setup/participant_page.dart';
import 'package:mobile_hearing_app/pages/results/test_history_page.dart';

class WelcomePage extends StatefulWidget {
  const WelcomePage({super.key});

  @override
  State<WelcomePage> createState() => _WelcomePageState();
}

class _WelcomePageState extends State<WelcomePage> {
  int _taps = 0;
  DateTime? _firstTap;

  void _logoTap() {
    final now = DateTime.now();
    if (_firstTap == null ||
        now.difference(_firstTap!) > const Duration(seconds: 5)) {
      _taps = 0;
      _firstTap = now;
    }
    if (++_taps == 5) {
      _taps = 0;
      _firstTap = null;
      Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => const DeveloperScreen()),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final palette = theme.extension<ClinicalPalette>() ?? ClinicalPalette.light;
    final gradientColors = palette.brandGradient.colors;

    return Scaffold(
      body: Stack(
        children: [
          Positioned(
            top: -100,
            left: -70,
            child: _AmbientGlow(
              color: gradientColors.first.withValues(alpha: 0.16),
              size: 320,
            ),
          ),
          Positioned(
            top: 50,
            right: -90,
            child: _AmbientGlow(
              color: gradientColors.last.withValues(alpha: 0.16),
              size: 300,
            ),
          ),
          SafeArea(
            child: LayoutBuilder(
              builder: (context, constraints) => SingleChildScrollView(
                child: Center(
                  child: ConstrainedBox(
                    constraints: BoxConstraints(
                      minHeight: constraints.maxHeight,
                      maxWidth: 420,
                    ),
                    child: IntrinsicHeight(
                      child: SizedBox(
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(28, 20, 28, 28),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              const Spacer(flex: 3),

                              // Circular Hero Logo
                              Center(
                                child: GestureDetector(
                                  onTap: _logoTap,
                                  child: Container(
                                    width: 120,
                                    height: 120,
                                    decoration: BoxDecoration(
                                      shape: BoxShape.circle,
                                      color: scheme.surfaceContainerLowest,
                                      boxShadow: [
                                        BoxShadow(
                                          color: scheme.primary.withValues(
                                            alpha: 0.20,
                                          ),
                                          blurRadius: 28,
                                          offset: const Offset(0, 10),
                                        ),
                                      ],
                                    ),
                                    child: ClipOval(
                                      child: Transform.scale(
                                        scale: 1.08,
                                        child: Image.asset(
                                          'assets/images/auricheck_circle_logo.png',
                                          width: 120,
                                          height: 120,
                                          fit: BoxFit.cover,
                                          semanticLabel: 'Auricheck logo',
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(height: 24),

                              // Eyebrow Badge
                              Center(
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 14,
                                    vertical: 5,
                                  ),
                                  decoration: BoxDecoration(
                                    color: palette.standardModeContainer,
                                    borderRadius: BorderRadius.circular(20),
                                  ),
                                  child: Text(
                                    'LISTENING & HEARING ASSESSMENT',
                                    style: theme.textTheme.labelSmall?.copyWith(
                                      color: palette.onStandardModeContainer,
                                      fontWeight: FontWeight.w700,
                                      letterSpacing: 1.1,
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(height: 14),

                              // App Name & Gradient Divider
                              Text(
                                'Auricheck',
                                textAlign: TextAlign.center,
                                style: theme.textTheme.displaySmall?.copyWith(
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: -0.6,
                                  color: scheme.onSurface,
                                ),
                              ),
                              const SizedBox(height: 14),
                              Center(
                                child: Container(
                                  width: 64,
                                  height: 4,
                                  decoration: BoxDecoration(
                                    gradient: palette.brandGradient,
                                    borderRadius: BorderRadius.circular(4),
                                  ),
                                ),
                              ),
                              const SizedBox(height: 22),

                              // Concise Value Proposition
                              Text(
                                'Test and understand how clearly you listen.',
                                textAlign: TextAlign.center,
                                style: theme.textTheme.titleLarge?.copyWith(
                                  fontWeight: FontWeight.w700,
                                  height: 1.3,
                                  color: scheme.onSurface,
                                ),
                              ),
                              const SizedBox(height: 10),
                              Text(
                                'Evaluate your hearing with guided pure-tone and digit-in-noise tests, and track your results over time.',
                                textAlign: TextAlign.center,
                                style: theme.textTheme.bodyLarge?.copyWith(
                                  height: 1.45,
                                  color: scheme.onSurfaceVariant,
                                ),
                              ),

                              const Spacer(flex: 4),

                              // Primary Gradient CTA Button
                              DecoratedBox(
                                decoration: BoxDecoration(
                                  gradient: palette.brandGradient,
                                  borderRadius: BorderRadius.circular(14),
                                  boxShadow: [
                                    BoxShadow(
                                      color: scheme.primary.withValues(
                                        alpha: 0.28,
                                      ),
                                      blurRadius: 16,
                                      offset: const Offset(0, 6),
                                    ),
                                  ],
                                ),
                                child: FilledButton(
                                  onPressed: () {
                                    AssessmentSession.clear();
                                    Navigator.push(
                                      context,
                                      MaterialPageRoute(
                                        builder: (_) => const ParticipantPage(),
                                      ),
                                    );
                                  },
                                  style: FilledButton.styleFrom(
                                    backgroundColor: Colors.transparent,
                                    shadowColor: Colors.transparent,
                                    minimumSize: const Size.fromHeight(54),
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(14),
                                    ),
                                  ),
                                  child: Row(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      Flexible(
                                        child: Text(
                                          'Start listening test',
                                          textAlign: TextAlign.center,
                                          style: theme.textTheme.titleMedium
                                              ?.copyWith(
                                                color: Colors.white,
                                                fontWeight: FontWeight.w700,
                                              ),
                                        ),
                                      ),
                                      const SizedBox(width: 8),
                                      const Icon(
                                        Icons.arrow_forward_rounded,
                                        color: Colors.white,
                                        size: 20,
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                              const SizedBox(height: 12),

                              // Secondary History Button
                              OutlinedButton.icon(
                                onPressed: () => Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (_) =>
                                        const HistoryTab(grouped: true),
                                  ),
                                ),
                                style: OutlinedButton.styleFrom(
                                  backgroundColor:
                                      scheme.surfaceContainerLowest,
                                  minimumSize: const Size.fromHeight(52),
                                  side: BorderSide(
                                    color: scheme.outlineVariant,
                                  ),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(14),
                                  ),
                                ),
                                icon: Icon(
                                  Icons.history_rounded,
                                  color: scheme.primary,
                                  size: 20,
                                ),
                                label: Text(
                                  'View history',
                                  style: theme.textTheme.titleSmall?.copyWith(
                                    color: scheme.onSurface,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _AmbientGlow extends StatelessWidget {
  const _AmbientGlow({required this.color, required this.size});

  final Color color;
  final double size;

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: RadialGradient(
            colors: [color, color.withValues(alpha: 0.0)],
          ),
        ),
      ),
    );
  }
}
