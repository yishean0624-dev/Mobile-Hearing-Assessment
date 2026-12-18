import 'package:flutter/material.dart';
import 'package:mobile_hearing_app/pages/developer/formulas_page.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:mobile_hearing_app/app/theme/app_theme.dart';
import 'package:mobile_hearing_app/data/calibration/calibration_storage.dart';
import 'package:mobile_hearing_app/data/participants/participant_repository.dart';
import 'package:mobile_hearing_app/logic/calibration/calibration_run.dart';
import 'package:mobile_hearing_app/pages/developer/calibration/calibration_page.dart';
import 'package:mobile_hearing_app/pages/developer/developer_participants_page.dart';
import 'package:mobile_hearing_app/core/developer_settings.dart';
import 'package:mobile_hearing_app/widgets/developer/developer_settings_widgets.dart';
import 'package:mobile_hearing_app/widgets/shared/clinical_dialog.dart';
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
  int _assessmentParticipantCount = 0;

  static String _formatLimit(double value) =>
      value == value.roundToDouble() ? value.toInt().toString() : '$value';

  bool get _isAtDefaults =>
      !DeveloperSettings.simulation.value &&
      DeveloperSettings.standardMaskingEnabled.value &&
      DeveloperSettings.showFs.value &&
      DeveloperSettings.noiseLimit.value == 45.0;

  @override
  void initState() {
    super.initState();
    _loadCalibrationSummary();
  }

  Future<void> _loadCalibrationSummary() async {
    try {
      final run = await CalibrationStorage.current();
      var assessmentCount = 0;
      try {
        final prefs = await SharedPreferences.getInstance();
        assessmentCount = (await ParticipantRepository(prefs).load()).length;
      } catch (_) {
        // Non-critical summary badge; full error is surfaced on the participant page.
      }
      if (mounted) {
        setState(() {
          _calibrationDraft = run;
          _assessmentParticipantCount = assessmentCount;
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
      builder: (ctx) => ClinicalDialog(
        centered: true,
        icon: Icons.restore_rounded,
        title: 'Restore default settings?',
        subtitle: 'This will turn off Simulation mode, turn on Standard Audiometry masking, show the FS Test Battery, and reset the surrounding-noise limit to 45.',
        actions: [
          ClinicalDialogButton.secondary(
            context: ctx,
            label: 'Cancel',
            onPressed: () => Navigator.pop(ctx, false),
          ),
          ClinicalDialogButton.primary(
            context: ctx,
            label: 'Restore',
            onPressed: () => Navigator.pop(ctx, true),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    setState(() {
      DeveloperSettings.simulation.value = false;
      DeveloperSettings.standardMaskingEnabled.value = true;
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
    final total = draft?.totalCount ?? CalibrationLayout.current.toneCount;
    final isComplete = draft != null && count >= total;

    final String statusLabel;
    final IconData statusIcon;
    final Color statusBg;
    final Color statusFg;

    if (draft == null) {
      statusLabel = 'No calibration';
      statusIcon = Icons.add_circle_outline_rounded;
      statusBg = scheme.surfaceContainerLow;
      statusFg = scheme.onSurfaceVariant;
    } else if (isComplete) {
      statusLabel = 'Complete · $count/$total';
      statusIcon = Icons.check_circle_rounded;
      statusBg = clinical.standardModeContainer;
      statusFg = clinical.onStandardModeContainer;
    } else {
      statusLabel = 'Pure tone · $count/$total';
      statusIcon = Icons.graphic_eq_rounded;
      statusBg = clinical.standardModeContainer;
      statusFg = clinical.onStandardModeContainer;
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
                        'Record or edit readings, import and export Excel',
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

  Widget _buildFormulasCard(
    ThemeData theme,
    ColorScheme scheme,
    ClinicalPalette clinical,
  ) {
    return AccentCard(
      padding: EdgeInsets.zero,
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          onTap: () => Navigator.push(
            context,
            MaterialPageRoute<void>(builder: (_) => const FormulasPage()),
          ),
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Row(
              children: [
                DeveloperIconBadge(
                  icon: Icons.functions_rounded,
                  iconColor: clinical.fsMode,
                  backgroundColor: clinical.fsModeContainer,
                  size: 46,
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Formulas',
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        'SPL to HL calculator, reference values and assessment calculations',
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

  Widget _buildParticipantCard({
    required ThemeData theme,
    required ColorScheme scheme,
    required ClinicalPalette clinical,
    required int count,
  }) {
    final hasProfiles = count > 0;
    final iconColor = clinical.standardMode;
    final bgColor = clinical.standardModeContainer;
    final fgColor = clinical.onStandardModeContainer;
    final statusLabel = !hasProfiles
        ? 'No saved profiles'
        : '$count ${count == 1 ? 'profile' : 'profiles'}';

    return AccentCard(
      padding: EdgeInsets.zero,
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          onTap: () async {
            await Navigator.push(
              context,
              MaterialPageRoute<void>(
                builder: (_) => const DeveloperParticipantsPage(
                  scope: DeveloperParticipantScope.assessment,
                ),
              ),
            );
            await _loadCalibrationSummary();
          },
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Row(
              children: [
                DeveloperIconBadge(
                  icon: Icons.people_outline_rounded,
                  iconColor: iconColor,
                  backgroundColor: bgColor,
                  size: 46,
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      StatusTag(
                        label: statusLabel,
                        icon: hasProfiles
                            ? Icons.person_outline_rounded
                            : Icons.folder_open_rounded,
                        bg: hasProfiles ? bgColor : scheme.surfaceContainerLow,
                        fg: hasProfiles ? fgColor : scheme.onSurfaceVariant,
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Assessment participants',
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w800,
                          color: scheme.onSurface,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        'View, add, edit, or delete regular assessment profiles',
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
                DeveloperSectionHeader(
                  title: 'Acoustic Calibration',
                  accentColor: clinical.standardMode,
                ),
                const SizedBox(height: 10),
                _buildCalibrationCard(theme, scheme, clinical),
                const SizedBox(height: 12),
                _buildFormulasCard(theme, scheme, clinical),
                const SizedBox(height: 24),
                DeveloperSectionHeader(
                  title: 'Participant Settings',
                  accentColor: clinical.standardMode,
                ),
                const SizedBox(height: 10),
                _buildParticipantCard(
                  theme: theme,
                  scheme: scheme,
                  clinical: clinical,
                  count: _assessmentParticipantCount,
                ),
                const SizedBox(height: 24),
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
                        DeveloperSwitchTile(
                          icon: Icons.play_circle_outline_rounded,
                          title: 'Simulation mode',
                          description: 'Simulation enables skipping and leaves results unsaved.',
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
                        DeveloperSwitchTile(
                          icon: Icons.blur_on_rounded,
                          title: 'Standard masking',
                          description: 'Allow noise in the left ear during some right-ear tones in new Standard tests.',
                          value: DeveloperSettings.standardMaskingEnabled.value,
                          onChanged: (value) async {
                            setState(
                              () =>
                                  DeveloperSettings
                                          .standardMaskingEnabled
                                          .value =
                                      value,
                            );
                            await _save('masking');
                          },
                        ),
                        _saveFailure('masking'),
                        Divider(
                          height: 1,
                          indent: 16,
                          endIndent: 16,
                          color: scheme.outlineVariant.withValues(alpha: 0.6),
                        ),
                        DeveloperSwitchTile(
                          icon: Icons.graphic_eq_rounded,
                          title: 'Show FS Test Battery',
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
                      GradientActionButton(
                        enabled: true,
                        onPressed: _applyNoiseLimit,
                        icon: Icons.check_rounded,
                        label: 'Save noise limit',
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
