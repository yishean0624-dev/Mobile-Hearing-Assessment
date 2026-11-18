import 'package:flutter/material.dart';

import '../../../core/services/developer_settings.dart';
import '../../../app/theme/app_theme.dart';
import '../../pta/domain/test_mode.dart';

class DeveloperScreen extends StatefulWidget {
  const DeveloperScreen({super.key});

  @override
  State<DeveloperScreen> createState() => _DeveloperScreenState();
}

class _DeveloperScreenState extends State<DeveloperScreen> {
  late final TextEditingController _limitController = TextEditingController(
    text: DeveloperSettings.noiseLimit.value.toString(),
  );
  String? _error;

  Future<void> _save() async {
    try {
      await DeveloperSettings.save();
      if (mounted) {
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(
            const SnackBar(
              content: Text('Settings saved on this device'),
              behavior: SnackBarBehavior.floating,
            ),
          );
      }
    } catch (_) {
      if (mounted) {
        setState(() => _error = 'Unable to save settings. Please retry.');
      }
    }
  }

  Future<void> _applyNoiseLimit() async {
    FocusScope.of(context).unfocus();
    final value = double.tryParse(_limitController.text.trim());
    if (value == null || !value.isFinite || value < 0 || value > 120) {
      setState(() => _error = 'Enter a number from 0 to 120.');
      return;
    }
    setState(() {
      _error = null;
      DeveloperSettings.noiseLimit.value = value;
    });
    await _save();
  }

  Future<void> _confirmRestoreDefaults() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Restore default settings?'),
        content: const Text(
          'This will disable Simulation mode, show the FS Test Battery, and reset the surrounding-noise limit to 45.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Restore'),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    setState(() {
      DeveloperSettings.simulation.value = false;
      DeveloperSettings.showFs.value = true;
      DeveloperSettings.noiseLimit.value = 45;
      _limitController.text = '45.0';
      _error = null;
    });
    await _save();
  }

  @override
  void dispose() {
    _limitController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final clinical =
        theme.extension<ClinicalPalette>() ?? ClinicalPalette.light;
    final isSimActive = DeveloperSettings.simulation.value;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Developer Settings'),
        actions: [
          IconButton(
            tooltip: 'Restore defaults',
            onPressed: _confirmRestoreDefaults,
            icon: const Icon(Icons.restart_alt_rounded),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 32),
        children: [
          if (isSimActive) ...[
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: clinical.simulationBanner,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: clinical.onSimulationBanner.withValues(alpha: 0.3),
                ),
              ),
              child: Row(
                children: [
                  Icon(
                    Icons.science_rounded,
                    color: clinical.onSimulationBanner,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      'Simulation mode is active. Assessments use the normal screens with Skip buttons and do not save records.',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: clinical.onSimulationBanner,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),
          ],

          // Section 1: Modes & Feature Flags
          const _SectionHeader(title: 'Assessment Modes'),
          const SizedBox(height: 8),
          Card(
            child: Column(
              children: [
                SwitchListTile(
                  secondary: Icon(
                    Icons.play_circle_outline_rounded,
                    color: scheme.primary,
                  ),
                  title: const Text(
                    'Simulation mode',
                    style: TextStyle(fontWeight: FontWeight.w600),
                  ),
                  subtitle: const Text(
                    'Use normal assessment screens with Skip controls. Available audio and microphone checks still work. Records are not saved.',
                  ),
                  value: DeveloperSettings.simulation.value,
                  onChanged: (value) async {
                    setState(() => DeveloperSettings.simulation.value = value);
                    await _save();
                  },
                ),
                const Divider(height: 1, indent: 16, endIndent: 16),
                SwitchListTile(
                  secondary: Icon(
                    Icons.graphic_eq_rounded,
                    color: clinical.fsMode,
                  ),
                  title: const Text(
                    'Show FS Test Battery',
                    style: TextStyle(fontWeight: FontWeight.w600),
                  ),
                  subtitle: const Text(
                    'Display Frequency-Specific assessment option on the main dashboard.',
                  ),
                  value: DeveloperSettings.showFs.value,
                  onChanged: (value) async {
                    setState(() => DeveloperSettings.showFs.value = value);
                    await _save();
                  },
                ),
              ],
            ),
          ),

          const SizedBox(height: 24),

          // Section 2: Ambient Noise Calibration
          const _SectionHeader(title: 'Environment Check Threshold'),
          const SizedBox(height: 8),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  TextField(
                    controller: _limitController,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    onSubmitted: (_) => _applyNoiseLimit(),
                    decoration: InputDecoration(
                      labelText: 'Accepted surrounding-noise limit',
                      suffixText: 'rel. units',
                      helperText: 'Uncalibrated software level. Default: 45. Quiet duration remains 5 seconds.',
                      helperMaxLines: 3,
                      errorText: _error,
                      prefixIcon: const Icon(Icons.mic_none_rounded),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 8,
                    children: [35.0, 45.0, 55.0].map((preset) {
                      final selected =
                          DeveloperSettings.noiseLimit.value == preset;
                      return ChoiceChip(
                        label: Text(
                          preset == 45.0
                              ? '${preset.toInt()} (Default)'
                              : '${preset.toInt()}',
                        ),
                        selected: selected,
                        onSelected: (_) {
                          setState(() {
                            _limitController.text = preset.toString();
                            _error = null;
                          });
                        },
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 16),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton.icon(
                      onPressed: _applyNoiseLimit,
                      icon: const Icon(Icons.check_rounded, size: 20),
                      label: const Text('Save noise limit'),
                    ),
                  ),
                ],
              ),
            ),
          ),

          const SizedBox(height: 24),

          // Section 3: Simulated Examples
          const _SectionHeader(title: 'Simulated Results — Example Data'),
          const SizedBox(height: 4),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4),
            child: Text(
              'Interactive walkthroughs stay here and are never saved to assessment history.',
              style: theme.textTheme.bodySmall?.copyWith(
                color: scheme.onSurfaceVariant,
              ),
            ),
          ),
          const SizedBox(height: 10),
          Card(
            child: Column(
              children: [
                for (int i = 0; i < TestMode.values.length; i++) ...[
                  if (i > 0)
                    const Divider(height: 1, indent: 16, endIndent: 16),
                  _SimulationModeTile(
                    mode: TestMode.values[i],
                    clinical: clinical,
                  ),
                ],
              ],
            ),
          ),

          const SizedBox(height: 24),

          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              onPressed: _confirmRestoreDefaults,
              icon: const Icon(Icons.restore_rounded, size: 20),
              label: const Text('Restore defaults'),
            ),
          ),
        ],
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  final String title;
  const _SectionHeader({required this.title});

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

class _SimulationModeTile extends StatelessWidget {
  final TestMode mode;
  final ClinicalPalette clinical;

  const _SimulationModeTile({required this.mode, required this.clinical});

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
                                child: _EarResultBox(
                                  earLabel: 'Left Ear',
                                  value: '30',
                                  unit: 'rel. units',
                                  color: Colors.blue.shade700,
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: _EarResultBox(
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

class _EarResultBox extends StatelessWidget {
  final String earLabel;
  final String value;
  final String unit;
  final Color color;

  const _EarResultBox({
    required this.earLabel,
    required this.value,
    required this.unit,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: color.withValues(alpha: 0.25)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            earLabel,
            style: theme.textTheme.labelMedium?.copyWith(
              color: color,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            value,
            style: theme.textTheme.headlineMedium?.copyWith(
              fontWeight: FontWeight.w800,
              color: color,
            ),
          ),
          Text(
            unit,
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}
