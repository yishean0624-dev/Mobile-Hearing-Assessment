import 'package:flutter/material.dart';
import 'package:mobile_hearing_app/pages/developer/calibration_history_page.dart';
import 'package:mobile_hearing_app/app/theme/app_theme.dart';
import 'package:mobile_hearing_app/data/calibration/calibration_history_storage.dart';
import 'package:mobile_hearing_app/data/calibration/calibration_storage.dart';
import 'package:mobile_hearing_app/logic/calibration/calibration_history.dart';
import 'package:mobile_hearing_app/logic/calibration/calibration_run.dart';
import 'package:mobile_hearing_app/pages/developer/calibration_page.dart';
import 'package:mobile_hearing_app/core/developer_settings.dart';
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
  CalibrationHistory? _calibrationHistory;

  static String _formatLimit(double value) =>
      value == value.roundToDouble() ? value.toInt().toString() : '$value';

  bool get _isAtDefaults =>
      !DeveloperSettings.simulation.value &&
      DeveloperSettings.showFs.value &&
      DeveloperSettings.noiseLimit.value == 45.0;

  @override
  void initState() {
    super.initState();
    _loadCalibrationSummary();
  }

  Future<void> _loadCalibrationSummary() async {
    try {
      final run = await CalibrationStorage.load();
      CalibrationHistory? history;
      try {
        history = await CalibrationHistoryStorage.load();
      } catch (_) {
        // Non-critical summary badge; full error is surfaced on the history page.
      }
      if (mounted) {
        setState(() {
          _calibrationDraft = run;
          _calibrationHistory = history;
        });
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

  Widget _buildCalibrationCard(
    ThemeData theme,
    ColorScheme scheme,
    ClinicalPalette clinical,
  ) {
    final draft = _calibrationDraft;
    final count = draft?.readings.length ?? 0;
    final total = draft?.totalCount ?? CalibrationRun.count;
    final isComplete = draft != null && count >= total;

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
      statusLabel = 'Complete · $count/$total';
      statusIcon = Icons.check_circle_rounded;
      statusBg = clinical.standardModeContainer;
      statusFg = clinical.onStandardModeContainer;
    } else {
      final inMasking =
          draft.includesMasking && CalibrationRun.isMasking(draft.nextIndex);
      final phase = inMasking ? 'Masking' : 'Pure tone';
      statusLabel = '$phase · $count/$total';
      statusIcon = inMasking ? Icons.blur_on_rounded : Icons.graphic_eq_rounded;
      statusBg = inMasking
          ? clinical.fsModeContainer
          : clinical.standardModeContainer;
      statusFg = inMasking
          ? clinical.onFsModeContainer
          : clinical.onStandardModeContainer;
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

  Widget _buildCalibrationHistoryCard(
    ThemeData theme,
    ColorScheme scheme,
    ClinicalPalette clinical,
  ) {
    final history = _calibrationHistory;
    final runCount = history?.runs.length ?? 0;
    final hasDefault = history?.defaultId != null;

    final String statusLabel;
    final IconData statusIcon;
    final Color statusBg;
    final Color statusFg;

    if (runCount == 0) {
      statusLabel = 'No saved runs';
      statusIcon = Icons.folder_open_rounded;
      statusBg = scheme.surfaceContainerLow;
      statusFg = scheme.onSurfaceVariant;
    } else if (hasDefault) {
      statusLabel = '$runCount ${runCount == 1 ? 'run' : 'runs'} · Default set';
      statusIcon = Icons.verified_rounded;
      statusBg = clinical.fsModeContainer;
      statusFg = clinical.onFsModeContainer;
    } else {
      statusLabel = '$runCount ${runCount == 1 ? 'saved run' : 'saved runs'}';
      statusIcon = Icons.history_rounded;
      statusBg = clinical.standardModeContainer;
      statusFg = clinical.onStandardModeContainer;
    }

    return AccentCard(
      padding: EdgeInsets.zero,
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          onTap: () async {
            await Navigator.push(
              context,
              MaterialPageRoute<void>(
                builder: (_) => const CalibrationHistoryPage(),
              ),
            );
            await _loadCalibrationSummary();
          },
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Row(
              children: [
                DeveloperIconBadge(
                  icon: Icons.history_rounded,
                  iconColor: clinical.fsMode,
                  backgroundColor: clinical.fsModeContainer,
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
                        'Calibration history',
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w800,
                          color: scheme.onSurface,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        'Inspect saved runs, choose a default dataset, or import Excel',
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
                // Section 1: Lab Tone Calibration
                DeveloperSectionHeader(
                  title: 'Acoustic Calibration',
                  accentColor: clinical.standardMode,
                ),
                const SizedBox(height: 10),
                _buildCalibrationCard(theme, scheme, clinical),
                const SizedBox(height: 12),
                _buildCalibrationHistoryCard(theme, scheme, clinical),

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
                          errorText: _error,
                          prefixIcon: Icon(
                            Icons.mic_none_rounded,
                            color: clinical.standardMode,
                          ),
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text.rich(
                        TextSpan(
                          children: [
                            const TextSpan(
                              text:
                                  'The default limit is 45 dB. Current limit: ',
                            ),
                            TextSpan(
                              text: '$activeLimit dB',
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ],
                        ),
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: scheme.onSurfaceVariant,
                        ),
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
