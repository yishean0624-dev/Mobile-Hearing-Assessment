import 'package:mobile_hearing_app/widgets/developer_settings_widgets.dart';
import 'package:flutter/material.dart';

import 'package:mobile_hearing_app/core/services/developer_settings.dart';
import 'package:mobile_hearing_app/app/theme/app_theme.dart';
import 'package:mobile_hearing_app/domain/test_mode.dart';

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
          const DeveloperSectionHeader(title: 'Assessment Modes'),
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
          const DeveloperSectionHeader(title: 'Environment Check Threshold'),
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
          const DeveloperSectionHeader(
            title: 'Simulated Results — Example Data',
          ),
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
                  SimulationModeTile(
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
