import 'package:flutter/material.dart';
import 'package:mobile_hearing_app/app/theme/app_theme.dart';
import 'package:mobile_hearing_app/data/calibration/calibration_storage.dart';
import 'package:mobile_hearing_app/logic/assessment_shared/test_mode.dart';
import 'package:mobile_hearing_app/logic/calibration/calibration_run.dart';
import 'package:mobile_hearing_app/pages/developer/calibration_page.dart';
import 'package:mobile_hearing_app/services/developer_settings.dart';
import 'package:mobile_hearing_app/widgets/developer/developer_settings_widgets.dart';
import 'package:mobile_hearing_app/widgets/shared/clinical_ui_components.dart';

class DeveloperScreen extends StatefulWidget {
  const DeveloperScreen({super.key});

  @override
  State<DeveloperScreen> createState() => _DeveloperScreenState();
}

class _DeveloperScreenState extends State<DeveloperScreen> {
  late final TextEditingController _limitController = TextEditingController(
    text: _formatLimit(DeveloperSettings.noiseLimit.value),
  );
  String? _error;
  final Map<String, String> _saveErrors = {};

  Widget _saveFailure(String target) => _saveErrors[target] == null
      ? const SizedBox.shrink()
      : Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
          child: TextButton(
            onPressed: () => _save(target),
            child: Text(
              '${_saveErrors[target]} Tap to retry.',
              style: TextStyle(color: Theme.of(context).colorScheme.error),
            ),
          ),
        );
  CalibrationRun? _calibrationDraft;

  static String _formatLimit(double value) =>
      value == value.roundToDouble() ? value.toInt().toString() : '$value';

  bool get _isAtDefaults =>
      !DeveloperSettings.simulation.value &&
      DeveloperSettings.showFs.value &&
      DeveloperSettings.noiseLimit.value == 45.0;

  double? get _draftLimit => double.tryParse(_limitController.text.trim());

  bool get _hasUnsavedLimit =>
      _draftLimit != DeveloperSettings.noiseLimit.value;

  @override
  void initState() {
    super.initState();
    _loadCalibrationSummary();
  }

  Future<void> _loadCalibrationSummary() async {
    try {
      final run = await CalibrationStorage.load();
      if (mounted) {
        setState(() => _calibrationDraft = run);
      }
    } catch (_) {
      // Non-critical summary badge; ignore read errors on developer menu.
    }
  }

  Future<void> _openCalibration() async {
    await Navigator.push(
      context,
      MaterialPageRoute<void>(builder: (_) => const CalibrationPage()),
    );
    await _loadCalibrationSummary();
  }

  Future<void> _save([String target = 'noise']) async {
    setState(() {
      _saveErrors.remove(target);
      if (target == 'noise') _error = null;
    });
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
        setState(() {
          if (target == 'noise') {
            _error = 'Unable to save noise limit. Please retry.';
          } else {
            _saveErrors[target] = 'Unable to save this setting.';
          }
        });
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
      _limitController.text = _formatLimit(value);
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
      _limitController.text = '45';
      _error = null;
    });
    await _save('restore');
  }

  @override
  void dispose() {
    _limitController.dispose();
    super.dispose();
  }

  Widget _buildHeroCard(
    ThemeData theme,
    ColorScheme scheme,
    ClinicalPalette clinical,
  ) {
    final isSimActive = DeveloperSettings.simulation.value;
    final showFs = DeveloperSettings.showFs.value;
    final activeLimit = _formatLimit(DeveloperSettings.noiseLimit.value);

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: clinical.brandGradient,
        borderRadius: BorderRadius.circular(22),
        boxShadow: [
          BoxShadow(
            color: scheme.primary.withValues(alpha: 0.22),
            blurRadius: 18,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 46,
                height: 46,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.2),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: const Icon(
                  Icons.tune_rounded,
                  color: Colors.white,
                  size: 24,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Calibration & Diagnostics',
                      style: theme.textTheme.titleMedium?.copyWith(
                        color: Colors.white,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Local device overrides for testing and acoustic thresholds.',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: Colors.white.withValues(alpha: 0.92),
                        height: 1.35,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              _HeroChip(
                icon: isSimActive
                    ? Icons.science_rounded
                    : Icons.check_circle_outline_rounded,
                label: isSimActive ? 'Simulation ON' : 'Live mode',
              ),
              _HeroChip(
                icon: Icons.mic_none_rounded,
                label: 'Noise ≤ $activeLimit dB',
              ),
              _HeroChip(
                icon: Icons.graphic_eq_rounded,
                label: showFs ? 'FS Battery ON' : 'FS Battery hidden',
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildCalibrationCard(
    ThemeData theme,
    ColorScheme scheme,
    ClinicalPalette clinical,
  ) {
    final draft = _calibrationDraft;
    final count = draft?.readings.length ?? 0;
    final isComplete = draft != null && count >= CalibrationRun.count;

    final String statusLabel;
    final IconData statusIcon;
    final Color statusBg;
    final Color statusFg;

    if (draft == null) {
      statusLabel = 'No active draft';
      statusIcon = Icons.add_circle_outline_rounded;
      statusBg = scheme.surfaceContainerLow;
      statusFg = scheme.onSurfaceVariant;
    } else if (isComplete) {
      statusLabel = 'Complete · $count/${CalibrationRun.count}';
      statusIcon = Icons.check_circle_rounded;
      statusBg = clinical.standardModeContainer;
      statusFg = clinical.onStandardModeContainer;
    } else {
      statusLabel = 'Draft · $count/${CalibrationRun.count}';
      statusIcon = Icons.pending_actions_rounded;
      statusBg = clinical.fsModeContainer;
      statusFg = clinical.onFsModeContainer;
    }

    return AccentCard(
      accentGradient: clinical.brandGradient,
      padding: EdgeInsets.zero,
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          onTap: _openCalibration,
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Row(
              children: [
                DeveloperIconBadge(
                  icon: Icons.graphic_eq_rounded,
                  iconColor: clinical.standardMode,
                  backgroundColor: clinical.standardModeContainer,
                  size: 46,
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      StatusTag(
                        label: statusLabel,
                        icon: statusIcon,
                        bg: statusBg,
                        fg: statusFg,
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Lab tone calibration',
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w800,
                          color: scheme.onSurface,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        'Start calibrating, resume readings, or export Excel',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: scheme.onSurfaceVariant,
                          height: 1.35,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Icon(
                  Icons.chevron_right_rounded,
                  color: scheme.onSurfaceVariant,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final clinical =
        theme.extension<ClinicalPalette>() ?? ClinicalPalette.light;
    final isSimActive = DeveloperSettings.simulation.value;
    final activeLimit = _formatLimit(DeveloperSettings.noiseLimit.value);

    return Scaffold(
      backgroundColor: scheme.surface,
      appBar: AppBar(
        leadingWidth: 64,
        leading: const CircleBackButton(),
        backgroundColor: Colors.transparent,
        elevation: 0,
        title: const Text(
          'Developer Settings',
          style: TextStyle(fontWeight: FontWeight.w700),
        ),
      ),
      body: SafeArea(
        child: Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 520),
            child: ListView(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 36),
              children: [
                _buildHeroCard(theme, scheme, clinical),

                if (isSimActive) ...[
                  const SizedBox(height: 14),
                  const SimulationBanner(
                    message: 'Simulation mode is active. Assessments use the normal screens with Skip buttons and do not save records.',
                  ),
                ],

                const SizedBox(height: 24),

                // Section 1: Lab Tone Calibration
                DeveloperSectionHeader(
                  title: 'Acoustic Calibration',
                  accentColor: clinical.standardMode,
                ),
                const SizedBox(height: 10),
                _buildCalibrationCard(theme, scheme, clinical),

                const SizedBox(height: 24),

                // Section 2: Modes & Feature Flags
                DeveloperSectionHeader(
                  title: 'Assessment Modes',
                  accentColor: clinical.fsMode,
                ),
                const SizedBox(height: 10),
                AccentCard(
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  child: Material(
                    type: MaterialType.transparency,
                    child: Column(
                      children: [
                        SwitchListTile(
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 6,
                          ),
                          secondary: DeveloperIconBadge(
                            icon: Icons.play_circle_outline_rounded,
                            iconColor: clinical.standardMode,
                            backgroundColor: clinical.standardModeContainer,
                          ),
                          title: const Text(
                            'Simulation mode',
                            style: TextStyle(fontWeight: FontWeight.w700),
                          ),
                          subtitle: const Text(
                            'Use normal assessment screens with Skip controls. Available audio and microphone checks still work. Records are not saved.',
                          ),
                          value: DeveloperSettings.simulation.value,
                          onChanged: (value) async {
                            setState(
                              () => DeveloperSettings.simulation.value = value,
                            );
                            await _save('simulation');
                          },
                        ),
                        _saveFailure('simulation'),
                        Divider(
                          height: 1,
                          indent: 16,
                          endIndent: 16,
                          color: scheme.outlineVariant.withValues(alpha: 0.6),
                        ),
                        SwitchListTile(
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 6,
                          ),
                          secondary: DeveloperIconBadge(
                            icon: Icons.graphic_eq_rounded,
                            iconColor: clinical.fsMode,
                            backgroundColor: clinical.fsModeContainer,
                          ),
                          title: const Text(
                            'Show FS Test Battery',
                            style: TextStyle(fontWeight: FontWeight.w700),
                          ),
                          subtitle: const Text(
                            'Display Frequency-Specific assessment option on the main dashboard.',
                          ),
                          activeThumbColor: clinical.fsMode,
                          activeTrackColor: clinical.fsModeContainer,
                          value: DeveloperSettings.showFs.value,
                          onChanged: (value) async {
                            setState(
                              () => DeveloperSettings.showFs.value = value,
                            );
                            await _save('fs');
                          },
                        ),
                        _saveFailure('fs'),
                      ],
                    ),
                  ),
                ),

                const SizedBox(height: 24),

                // Section 3: Ambient Noise Calibration
                DeveloperSectionHeader(
                  title: 'Environment Check Threshold',
                  accentColor: clinical.standardMode,
                ),
                const SizedBox(height: 10),
                AccentCard(
                  padding: const EdgeInsets.all(18),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Wrap(
                        spacing: 8,
                        runSpacing: 6,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          StatusTag(
                            label: 'Active: $activeLimit dB',
                            icon: Icons.mic_none_rounded,
                            bg: clinical.standardModeContainer,
                            fg: clinical.onStandardModeContainer,
                          ),
                          if (_hasUnsavedLimit)
                            StatusTag(
                              label: 'Unsaved change',
                              icon: Icons.edit_rounded,
                              bg: clinical.simulationBanner,
                              fg: clinical.onSimulationBanner,
                            ),
                        ],
                      ),
                      const SizedBox(height: 14),
                      TextField(
                        controller: _limitController,
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        onChanged: (_) => setState(() => _error = null),
                        onSubmitted: (_) => _applyNoiseLimit(),
                        decoration: InputDecoration(
                          labelText: 'Accepted surrounding-noise limit',
                          suffixText: 'dB',
                          helperText: 'Default: 45 dB. Quiet duration remains 5 seconds.',
                          helperMaxLines: 3,
                          errorText: _error,
                          prefixIcon: Icon(
                            Icons.mic_none_rounded,
                            color: clinical.standardMode,
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [35.0, 45.0, 55.0].map((preset) {
                          final selected = _draftLimit == preset;
                          return ChoiceChip(
                            label: Text(
                              preset == 45.0
                                  ? '${preset.toInt()} dB (Default)'
                                  : '${preset.toInt()} dB',
                            ),
                            selected: selected,
                            selectedColor: clinical.standardModeContainer,
                            labelStyle: TextStyle(
                              color: selected
                                  ? clinical.onStandardModeContainer
                                  : scheme.onSurface,
                              fontWeight: selected
                                  ? FontWeight.w700
                                  : FontWeight.w500,
                            ),
                            onSelected: (_) {
                              setState(() {
                                _limitController.text = _formatLimit(preset);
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

                const SizedBox(height: 24),

                // Section 4: Simulated Examples
                DeveloperSectionHeader(
                  title: 'Simulated Results — Example Data',
                  accentColor: clinical.fsMode,
                ),
                const SizedBox(height: 6),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 2),
                  child: Text(
                    'Interactive walkthroughs stay here and are never saved to assessment history.',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                AccentCard(
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  child: Material(
                    type: MaterialType.transparency,
                    child: Column(
                      children: [
                        for (int i = 0; i < TestMode.values.length; i++) ...[
                          if (i > 0)
                            Divider(
                              height: 1,
                              indent: 16,
                              endIndent: 16,
                              color: scheme.outlineVariant.withValues(
                                alpha: 0.6,
                              ),
                            ),
                          SimulationModeTile(
                            mode: TestMode.values[i],
                            clinical: clinical,
                          ),
                        ],
                      ],
                    ),
                  ),
                ),

                const SizedBox(height: 28),

                // Single Restore Defaults Button (automatically disabled if already default)
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton.icon(
                    onPressed: _isAtDefaults ? null : _confirmRestoreDefaults,
                    icon: const Icon(Icons.restore_rounded, size: 20),
                    label: Text(
                      _isAtDefaults
                          ? 'Defaults active'
                          : 'Restore default settings',
                    ),
                  ),
                ),
                _saveFailure('restore'),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _HeroChip extends StatelessWidget {
  final IconData icon;
  final String label;

  const _HeroChip({required this.icon, required this.label});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.18),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: Colors.white.withValues(alpha: 0.25)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: Colors.white),
          const SizedBox(width: 5),
          Text(
            label,
            style: Theme.of(context).textTheme.labelSmall
                ?.copyWith(color: Colors.white, fontWeight: FontWeight.w700),
          ),
        ],
      ),
    );
  }
}
