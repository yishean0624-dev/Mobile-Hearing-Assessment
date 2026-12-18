import 'package:flutter/material.dart';
import 'package:flutter_math_fork/flutter_math.dart';
import 'package:mobile_hearing_app/app/theme/app_theme.dart';
import 'package:mobile_hearing_app/core/developer_settings.dart';
import 'package:mobile_hearing_app/logic/assessment_shared/assessment_score.dart';
import 'package:mobile_hearing_app/widgets/shared/clinical_ui_components.dart';

/// Typeset locally so the reference remains available without a connection.
class FormulaEquation extends StatelessWidget {
  const FormulaEquation(this.tex, this.spoken, {super.key, this.size = 19});
  final String tex, spoken;
  final double size;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Semantics(
      label: spoken,
      excludeSemantics: true,
      child: Center(
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Math.tex(
            tex,
            mathStyle: MathStyle.display,
            textStyle: TextStyle(
              fontSize: size,
              color: theme.colorScheme.onSurface,
            ),
            onErrorFallback: (_) =>
                Text(spoken, key: const ValueKey('equation-error')),
          ),
        ),
      ),
    );
  }
}

class AssessmentFormulas extends StatelessWidget {
  const AssessmentFormulas({super.key});

  @override
  Widget build(BuildContext context) {
    final palette =
        Theme.of(context).extension<ClinicalPalette>() ?? ClinicalPalette.light;
    final limit = DeveloperSettings.noiseLimit.value;
    final db = limit == limit.truncateToDouble()
        ? limit.toInt().toString()
        : limit.toString();
    return ListView(
      key: const PageStorageKey('assessment-formulas'),
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
      children: [
        SectionHeader(
          title: 'ASSESSMENT FORMULAS',
          accentColor: palette.fsMode,
        ),
        const SizedBox(height: 10),
        const _FormulaCard(
          title: 'Relative score',
          icon: Icons.speed_rounded,
          equation: FormulaEquation(
            r'S=\max(0,\,100-\max(L,R))',
            'Score is 100 minus the higher ear average, with a minimum of zero.',
          ),
          details: [
            _Symbols({
              'S': 'Relative score, from 0 to 100',
              'L, R': 'Left and right ear averages',
            }),
            _Step(
              'Adjusted level for each tested frequency',
              FormulaEquation(
                r'a_i=\min(1,\max(0,v_i+o_i))',
                'Add the frequency offset to the raw level and limit the result to zero through one.',
              ),
            ),
            _Symbols({
              'v_i': 'Raw app level',
              'o_i': 'Offset at this frequency',
            }),
            _Step(
              'Average for one ear',
              FormulaEquation(
                r'A=\left\lfloor\frac{100}{n}\sum_{i=1}^{n} a_i\right\rfloor',
                'Multiply the average adjusted level by 100 and round down.',
              ),
            ),
            _Symbols({
              'A': 'Use this value for L or R',
              'n': 'Frequencies tested in this ear',
            }),
            _Step(
              'Example',
              FormulaEquation(
                r'L=24,\ R=31\quad\Rightarrow\quad S=69',
                'Left 24 and right 31 give a score of 69.',
              ),
            ),
            _Offsets(),
          ],
        ),
        const _FormulaCard(
          title: 'Tone level',
          icon: Icons.graphic_eq_rounded,
          equation: FormulaEquation(
            r'v_{t+1}=\begin{cases}\max(0,v_t-0.10)&\text{Yes}\\\min(1,v_t+0.05)&\text{No}\end{cases}',
            'Yes lowers the level by 0.10. No raises it by 0.05. The level stays between zero and one.',
          ),
          details: [
            _Symbols({'v_t': 'Current app level', 'v_{t+1}': 'Next app level'}),
            _Step(
              'Example',
              FormulaEquation(
                r'0.40 \xrightarrow{\text{Yes}} 0.30 \xrightarrow{\text{No}} 0.35',
                'At 0.40, Yes gives 0.30. No then gives 0.35.',
              ),
            ),
            Text(
              'After the first Yes, the second No finishes the frequency at the raised level. A Yes at the minimum or a No at the maximum also ends it.',
            ),
          ],
        ),
        const _FormulaCard(
          title: 'Standard masking',
          icon: Icons.blur_on_rounded,
          equation: FormulaEquation(
            r'v_R-\bar{v}_L>0.40',
            'Mask when the right level exceeds the left mean by more than 0.40.',
          ),
          details: [
            _Symbols({
              'v_R': 'Current right-ear level',
              r'\bar{v}_L': 'Mean raw level for the left ear',
            }),
            _Step(
              'Left-ear mean',
              FormulaEquation(
                r'\bar{v}_L=\frac{1}{n}\sum_{i=1}^{n} v_{L,i}',
                'Sum the raw left-ear thresholds and divide by the number tested.',
              ),
            ),
            Text(
              'With masking enabled, this condition adds noise to the left ear. The comparison uses app levels before offsets.',
            ),
            _Step(
              'Example with masking',
              FormulaEquation(
                r'0.75-0.30=0.45>0.40',
                'A difference of 0.45 triggers masking.',
              ),
            ),
          ],
        ),
        const _FormulaCard(
          title: 'Frequency selection',
          icon: Icons.multiline_chart_rounded,
          equation: FormulaEquation(
            r'f_{\mathrm{next}}=\underset{f\in U}{\arg\max}\;\sigma^2(f)',
            'Choose the untested frequency with the highest predicted variance.',
          ),
          details: [
            _Symbols({
              'U': 'Frequencies still untested',
              r'\sigma^2(f)': 'Predicted variance at frequency f',
            }),
            _Step(
              'Frequency similarity',
              FormulaEquation(
                r'K(f,g)=\exp\!\left(-\frac{(f-g)^2}{2\cdot1000^2}\right)',
                'Similarity falls as the distance between two frequencies in hertz increases.',
              ),
            ),
            _Step(
              'Predicted variance',
              FormulaEquation(
                r'\sigma^2(f)=1-k^\mathsf{T}(K+0.01I)^{-1}k',
                'One minus k transpose times the inverse of K plus 0.01 times the identity matrix times k.',
              ),
            ),
            _Symbols({
              'K': 'Similarity between tested frequencies',
              'k': 'Similarity of f to each tested frequency',
              'I': 'Identity matrix',
            }),
            _Step(
              'Stopping rule',
              FormulaEquation(
                r'C=1-\max_{f\in U}\sigma^2(f)',
                'Confidence equals one minus the largest remaining variance.',
              ),
            ),
            FormulaEquation(
              r'U=\varnothing\quad\text{or}\quad(n\ge4\ \land\ C\ge0.95)',
              'Stop once all frequencies have been tested or after at least four with confidence at least 0.95.',
              size: 17,
            ),
            _Symbols({
              'n': 'Frequencies tested in this ear',
              'C': 'Model confidence',
            }),
          ],
        ),
        const SizedBox(height: 12),
        SectionHeader(
          title: 'SETUP AND CALIBRATION',
          accentColor: palette.standardMode,
        ),
        const SizedBox(height: 10),
        _FormulaCard(
          title: 'Room noise',
          icon: Icons.mic_none_rounded,
          equation: FormulaEquation(
            'D \\le T = $db\\,\\mathrm{dB}',
            'The room reading must stay at or below $db decibels.',
          ),
          details: const [
            _Symbols({
              'D': 'Latest microphone reading',
              'T': 'Saved room-noise limit',
            }),
            _Step(
              'Progress every 100 milliseconds',
              FormulaEquation(
                r'p_{t+1}=\begin{cases}\min(1,p_t+0.02)&D\le T\\0&D>T\end{cases}',
                'Add two percent while the room is quiet. Reset to zero when it is too loud.',
              ),
            ),
            _Symbols({'p_t': 'Current progress, from 0 to 1'}),
            FormulaEquation(
              r'50\times100\,\mathrm{ms}=5\,\mathrm{s}',
              'Fifty quiet checks take five seconds.',
            ),
          ],
        ),
        const _FormulaCard(
          title: 'Lab tone calibration',
          icon: Icons.tune_rounded,
          equation: FormulaEquation(
            r'v_j=\frac{j}{10},\quad j=1,\ldots,10',
            'App level is the step number divided by ten, for steps one through ten.',
          ),
          details: [
            _Symbols({
              'j': 'Step at the selected frequency',
              'v_j': 'App level from 0.10 to 1.00',
            }),
            _Step(
              'Total readings',
              FormulaEquation(
                r'N=7\times2\times10=140',
                'Seven frequencies times two ears times ten levels gives 140 readings.',
              ),
            ),
            Text('The lab instrument measures dB SPL at each step.'),
          ],
        ),
      ],
    );
  }
}

class _FormulaCard extends StatelessWidget {
  const _FormulaCard({
    required this.title,
    required this.icon,
    required this.equation,
    required this.details,
  });
  final String title;
  final IconData icon;
  final FormulaEquation equation;
  final List<Widget> details;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final palette = theme.extension<ClinicalPalette>() ?? ClinicalPalette.light;
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: AccentCard(
        padding: EdgeInsets.zero,
        child: Material(
          type: MaterialType.transparency,
          child: ExpansionTile(
            key: PageStorageKey(title),
            shape: const Border(),
            collapsedShape: const Border(),
            showTrailingIcon: false,
            tilePadding: const EdgeInsets.symmetric(
              horizontal: 16,
              vertical: 8,
            ),
            title: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Icon(icon, size: 20, color: palette.standardMode),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        title,
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    Builder(
                      builder: (ctx) {
                        final controller = ExpansibleController.of(ctx);
                        return ListenableBuilder(
                          listenable: controller,
                          builder: (_, child) => AnimatedRotation(
                            turns: controller.isExpanded ? .5 : 0,
                            duration: const Duration(milliseconds: 180),
                            child: child,
                          ),
                          child: Icon(
                            Icons.expand_more_rounded,
                            color: scheme.onSurfaceVariant,
                          ),
                        );
                      },
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                DecoratedBox(
                  decoration: BoxDecoration(
                    color: scheme.surfaceContainerLow,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      vertical: 15,
                      horizontal: 10,
                    ),
                    child: equation,
                  ),
                ),
              ],
            ),
            expandedCrossAxisAlignment: CrossAxisAlignment.stretch,
            childrenPadding: const EdgeInsets.fromLTRB(16, 2, 16, 18),
            children: [
              for (final detail in details)
                Padding(
                  padding: const EdgeInsets.only(top: 10),
                  child: DefaultTextStyle(
                    style: theme.textTheme.bodySmall!.copyWith(
                      color: scheme.onSurfaceVariant,
                      height: 1.5,
                    ),
                    child: detail,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Symbols extends StatelessWidget {
  const _Symbols(this.labels);
  final Map<String, String> labels;
  @override
  Widget build(BuildContext context) => Column(
    children: [
      for (final entry in labels.entries)
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 3),
          child: Row(
            children: [
              SizedBox(
                width: 48,
                child: FormulaEquation(entry.key, entry.key, size: 16),
              ),
              const SizedBox(width: 8),
              Expanded(child: Text(entry.value)),
            ],
          ),
        ),
    ],
  );
}

class _Step extends StatelessWidget {
  const _Step(this.label, this.equation);
  final String label;
  final FormulaEquation equation;
  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Text(
        label,
        style: Theme.of(context).textTheme.labelLarge
            ?.copyWith(fontWeight: FontWeight.w700),
      ),
      const SizedBox(height: 10),
      equation,
    ],
  );
}

class _Offsets extends StatelessWidget {
  const _Offsets();
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'Offsets by frequency',
          style: theme.textTheme.labelLarge?.copyWith(
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 6),
        for (final entry in relativeLevelOffsets.entries)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: Row(
              children: [
                Expanded(child: Text('${entry.key} Hz')),
                Text(
                  '+${entry.value.toStringAsFixed(2)}',
                  style: theme.textTheme.labelLarge?.copyWith(
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}
