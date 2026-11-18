import 'package:flutter/material.dart';
import 'package:mobile_hearing_app/app/theme/app_theme.dart';
import 'package:mobile_hearing_app/domain/assessment_shared/test_mode.dart';
import 'package:mobile_hearing_app/widgets/developer_tools/ear_result_box.dart';

class SimulationScreen extends StatefulWidget {
  final TestMode mode;
  const SimulationScreen({super.key, required this.mode});

  @override
  State<SimulationScreen> createState() => _SimulationScreenState();
}

class _SimulationScreenState extends State<SimulationScreen> {
  int _step = 0;

  static const _stepTitles = [
    'Example environment check',
    'Example tone response',
    'Simulated result',
  ];

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final clinical =
        theme.extension<ClinicalPalette>() ?? ClinicalPalette.light;
    final isStandard = widget.mode == TestMode.standard;
    final accentColor = isStandard ? clinical.standardMode : clinical.fsMode;

    return Scaffold(
      appBar: AppBar(
        title: Text(isStandard ? 'Standard Simulation' : 'FS Simulation'),
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Non-clinical disclaimer banner
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 10,
                ),
                decoration: BoxDecoration(
                  color: scheme.surfaceContainerHigh,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  children: [
                    Icon(
                      Icons.info_outline_rounded,
                      size: 20,
                      color: scheme.onSurfaceVariant,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        'No audio, microphone capture, participant data, or history saving is used.',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 20),

              // 3-Step Visual Progress Bar
              Row(
                children: List.generate(3, (index) {
                  final isCompletedOrCurrent = index <= _step;
                  return Expanded(
                    child: Container(
                      height: 6,
                      margin: EdgeInsets.only(right: index < 2 ? 8 : 0),
                      decoration: BoxDecoration(
                        color: isCompletedOrCurrent
                            ? accentColor
                            : scheme.outlineVariant.withValues(alpha: 0.4),
                        borderRadius: BorderRadius.circular(99),
                      ),
                    ),
                  );
                }),
              ),
              const SizedBox(height: 8),
              Text(
                'Step ${_step + 1} of 3',
                style: theme.textTheme.labelMedium?.copyWith(
                  color: accentColor,
                  fontWeight: FontWeight.w700,
                ),
              ),

              const SizedBox(height: 16),

              // Main Interactive Card
              Expanded(
                child: Card(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: ListView(
                      children: [
                        CircleAvatar(
                          radius: 26,
                          backgroundColor: isStandard
                              ? clinical.standardModeContainer
                              : clinical.fsModeContainer,
                          child: Icon(
                            _step == 0
                                ? Icons.mic_off_rounded
                                : _step == 1
                                ? Icons.volume_up_rounded
                                : Icons.analytics_outlined,
                            color: accentColor,
                            size: 28,
                          ),
                        ),
                        const SizedBox(height: 20),
                        Text(
                          _stepTitles[_step],
                          style: theme.textTheme.headlineSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 12),
                        Text(
                          _step == 0
                              ? 'A real assessment checks surrounding noise for 5 quiet seconds before practice.'
                              : _step == 1
                              ? 'A real assessment adapts tone level according to Yes/No participant responses.'
                              : isStandard
                              ? '1000 Hz pure-tone example thresholds across both ears:'
                              : '1000 Hz example phase difference and bilateral thresholds:',
                          style: theme.textTheme.bodyLarge?.copyWith(
                            color: scheme.onSurfaceVariant,
                            height: 1.4,
                          ),
                        ),
                        if (_step == 2) ...[
                          const SizedBox(height: 24),
                          Row(
                            children: [
                              Expanded(
                                child: EarResultBox(
                                  earLabel: 'Left Ear',
                                  value: '30',
                                  unit: 'rel. units',
                                  color: Colors.blue.shade700,
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: EarResultBox(
                                  earLabel: 'Right Ear',
                                  value: isStandard ? '40' : '35',
                                  unit: 'rel. units',
                                  color: Colors.red.shade700,
                                ),
                              ),
                            ],
                          ),
                        ],
                        const SizedBox(height: 20),
                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: scheme.surfaceContainerLow,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Text(
                            'Illustrative values only. These are not calculated hearing results.',
                            style: theme.textTheme.bodySmall?.copyWith(
                              fontStyle: FontStyle.italic,
                              color: scheme.onSurfaceVariant,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),

              const SizedBox(height: 20),

              // Bottom Navigation Actions
              if (_step < 2)
                Row(
                  children: [
                    if (_step > 0) ...[
                      Expanded(
                        child: OutlinedButton(
                          onPressed: () => setState(() => _step--),
                          child: const Text('Back'),
                        ),
                      ),
                      const SizedBox(width: 12),
                    ],
                    Expanded(
                      flex: 2,
                      child: FilledButton(
                        style: FilledButton.styleFrom(
                          backgroundColor: accentColor,
                        ),
                        onPressed: () => setState(() => _step++),
                        child: const Text('Next example step'),
                      ),
                    ),
                  ],
                )
              else
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () => setState(() => _step = 0),
                        icon: const Icon(Icons.replay_rounded, size: 20),
                        label: const Text('Restart'),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: FilledButton(
                        style: FilledButton.styleFrom(
                          backgroundColor: accentColor,
                        ),
                        onPressed: () => Navigator.pop(context),
                        child: const Text('Done'),
                      ),
                    ),
                  ],
                ),
            ],
          ),
        ),
      ),
    );
  }
}
