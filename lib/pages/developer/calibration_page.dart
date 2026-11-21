import 'package:flutter/material.dart';
import 'package:mobile_hearing_app/core/errors/user_message.dart';
import 'package:mobile_hearing_app/app/theme/app_theme.dart';
import 'package:mobile_hearing_app/core/calibration/calibration_export.dart';
import 'package:mobile_hearing_app/core/calibration/calibration_metadata.dart';
import 'package:mobile_hearing_app/core/calibration/calibration_session.dart';
import 'package:mobile_hearing_app/data/calibration/calibration_storage.dart';
import 'package:mobile_hearing_app/logic/calibration/calibration_run.dart';
import 'package:mobile_hearing_app/services/audio/device_audio.dart';
import 'package:mobile_hearing_app/services/audio/assessment/assessment_audio.dart';
import 'package:mobile_hearing_app/widgets/developer/calibration_widgets.dart';
import 'package:mobile_hearing_app/widgets/developer/developer_settings_widgets.dart';
import 'package:mobile_hearing_app/widgets/shared/clinical_dropdown.dart';
import 'package:mobile_hearing_app/widgets/shared/clinical_ui_components.dart';

class CalibrationPage extends StatefulWidget {
  const CalibrationPage({super.key, this.audio});
  final AssessmentAudio? audio;
  @override
  State<CalibrationPage> createState() => _CalibrationPageState();
}

class _CalibrationPageState extends State<CalibrationPage>
    with WidgetsBindingObserver {
  late final _session = CalibrationSession(audio: widget.audio);
  final _value = TextEditingController();
  final _fields = {
    for (final key in [
      'Phone model',
      'Headphones and connection',
      'Measuring equipment',
      'Audio pack identifier',
      'Masking audio pack identifier',
    ])
      key: TextEditingController(),
  };
  CalibrationRun? _run;
  int _index = 0;
  bool _busy = true;
  bool get _playing => _session.playing;
  bool get _played => _session.played;
  set _played(bool value) => _session.played = value;
  String? _error;
  String? _headphoneError;
  String? _readingError;
  String? _audioError;
  final _headphoneFieldKey = GlobalKey();
  final _readingFieldKey = GlobalKey();

  void _reveal(GlobalKey key) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final fieldContext = key.currentContext;
      if (mounted && fieldContext != null) {
        Scrollable.ensureVisible(
          fieldContext,
          duration: const Duration(milliseconds: 200),
          alignment: .3,
        );
      }
    });
  }

  List<String> _headphones = [];
  String? _selectedHeadphones;

  Future<List<String>> _connectedHeadphones() async {
    try {
      return (await DeviceAudio.outputs()).toSet().toList();
    } catch (_) {
      return [];
    }
  }

  void _updateHeadphones(List<String> devices) {
    _headphones = devices;
    if (!devices.contains(_selectedHeadphones)) {
      _selectedHeadphones = devices.length == 1 ? devices.first : null;
    }
    _fields['Headphones and connection']!.text = _selectedHeadphones ?? '';
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _session.addListener(_onSessionChanged);
    _load();
  }

  void _onSessionChanged() {
    if (mounted) setState(() => _audioError = _session.error);
  }

  Future<void> _load() async {
    try {
      final run = await CalibrationStorage.load();
      final metadata = await CalibrationMetadata.detect();
      final headphones = await _connectedHeadphones();
      if (mounted) {
        setState(() {
          for (final entry in (run?.equipment ?? metadata).entries) {
            _fields[entry.key]?.text = entry.value;
          }
          _run = run;
          if (run == null) _updateHeadphones(headphones);
          _session.mediaVolume = run?.mediaVolume;
          _index = run?.nextIndex ?? 0;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() => _error = 'Unable to restore the saved draft.');
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _stop() async {
    await _session.stop();
  }

  Future<void> _refreshEquipment() async {
    setState(() => _busy = true);
    try {
      final metadata = await CalibrationMetadata.detect();
      final headphones = await _connectedHeadphones();
      if (!mounted) return;
      setState(() {
        for (final entry in metadata.entries) {
          // Lab equipment is entered manually; detection must not erase it.
          if (entry.key != 'Measuring equipment') {
            _fields[entry.key]?.text = entry.value;
          }
        }
        _updateHeadphones(headphones);
        if (_selectedHeadphones != null) _headphoneError = null;
      });
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _validSetup() => _session.validateSetup();

  Future<void> _start() async {
    if (_selectedHeadphones == null) {
      setState(
        () =>
            _headphoneError = 'Connect and select the measurement headphones.',
      );
      _reveal(_headphoneFieldKey);
      return;
    }
    setState(() => _busy = true);
    try {
      final headphones = await _connectedHeadphones();
      if (!mounted) return;
      if (!headphones.contains(_selectedHeadphones)) {
        setState(() {
          _updateHeadphones(headphones);
          _headphoneError = 'Selected headphones disconnected. Refresh and select a connected device.';
        });
        _reveal(_headphoneFieldKey);
        return;
      }
      await _validSetup();
      final volume = await DeviceAudio.volume();
      if (volume <= 0) {
        throw const UserMessage('Turn up the phone media volume.');
      }
      final run = CalibrationRun(
        equipment: _fields.map((k, v) => MapEntry(k, v.text.trim())),
        mediaVolume: volume,
      );
      await CalibrationStorage.save(run);
      if (!mounted) return;
      setState(() {
        _run = run;
        _session.mediaVolume = run.mediaVolume;
        _index = 0;
        _error = null;
      });
      await _play();
    } catch (e) {
      if (mounted) {
        setState(
          () => _error = errorMessage(
            e,
            fallback: 'The calibration run could not be saved. Try again.',
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _play() async {
    setState(() {
      _busy = true;
      _error = null;
      _played = false;
    });
    try {
      await _session.play(_index);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _next() async {
    FocusScope.of(context).unfocus();
    final value = double.tryParse(_value.text.trim());
    if (value == null || !value.isFinite) {
      setState(
        () => _readingError = 'Enter the measured dB SPL as a finite number.',
      );
      _reveal(_readingFieldKey);
      return;
    }
    setState(() => _busy = true);
    await _stop();
    try {
      await _validSetup();
      final updated = CalibrationRun.fromJson(_run!.toJson())
        ..record(_index, value);
      await CalibrationStorage.save(updated);
      if (!mounted) return;
      setState(() {
        _run = updated;
        _index = updated.nextIndex;
        _value.clear();
        _readingError = null;
        _played = false;
        _error = null;
      });
      if (_index < updated.totalCount && _index % 90 != 0) await _play();
    } catch (e) {
      if (mounted) {
        setState(
          () => _error = errorMessage(
            e,
            fallback: 'Your reading could not be saved. Try again.',
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _edit() async {
    await _stop();
    if (!mounted) return;
    final selected = await showModalBottomSheet<int>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Theme.of(context).colorScheme.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) =>
          CalibrationReadingsSheet(run: _run!, currentIndex: _index),
    );
    if (selected != null && mounted) {
      setState(() {
        _index = selected;
        _readingError = null;
        _value.text = '${_run!.readings[selected]}';
        _played = true;
        _error = null;
      });
    }
  }

  Future<void> _export() async {
    setState(() => _busy = true);
    await _stop();
    try {
      final saved = await CalibrationExport.save(_run!);
      if (mounted && saved) {
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(
            const SnackBar(
              content: Text('Excel workbook saved'),
              behavior: SnackBarBehavior.floating,
            ),
          );
      }
    } catch (_) {
      if (mounted) {
        setState(
          () => _error = 'Export failed. Your saved readings remain available. Retry export.',
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _newRun() async {
    await _stop();
    if (!mounted) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Start a new measurement run?'),
        content: const Text(
          'Export the current readings first if you need them. Confirming will discard the saved draft and return to measurement setup.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('New run'),
          ),
        ],
      ),
    );
    if (confirmed == true && mounted) {
      setState(() => _busy = true);
      try {
        await CalibrationStorage.clearDraft();
      } catch (_) {
        if (mounted) {
          setState(() {
            _busy = false;
            _error = 'Unable to clear the saved run. Your current readings are retained. Retry starting a new run.';
          });
        }
        return;
      }
      if (!mounted) return;
      setState(() {
        _run = null;
        _headphoneError = null;
        _readingError = null;
        _audioError = null;
        _session.mediaVolume = null;
        _index = 0;
        _played = false;
        _value.clear();
        _error = null;
      });
      await _refreshEquipment();
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _session.setForeground(state == AppLifecycleState.resumed);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _session.removeListener(_onSessionChanged);
    _session.dispose();
    _value.dispose();
    for (final c in _fields.values) {
      c.dispose();
    }
    super.dispose();
  }

  Widget _buildSetupField(
    BuildContext context,
    MapEntry<String, TextEditingController> entry,
    ClinicalPalette clinical,
  ) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final key = entry.key;

    if (key == 'Headphones and connection') {
      final helperText = _headphones.isEmpty
          ? 'Connect headphones, then press Refresh.'
          : 'Choose the device used for measurement. Android controls the audio output.';

      return Column(
        key: _headphoneFieldKey,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ClinicalDropdown<String>(
            key: ValueKey('${_headphones.join('|')}:$_selectedHeadphones'),
            items: _headphones,
            selected: _selectedHeadphones,
            titleBuilder: (device) => device,
            enableSearch: false,
            labelText: key,
            placeholderTitle: _headphones.isEmpty
                ? 'No headphones connected'
                : 'Select headphones',
            showLeadingIcon: false,
            sheetTitle: key,
            itemsHeader: 'CONNECTED OUTPUTS',
            emptyMessage: 'Connect headphones, then press Refresh.',
            enabled: !_busy && _headphones.isNotEmpty,
            hasError: _headphoneError != null,
            onChanged: (device) => setState(() {
              _selectedHeadphones = device;
              _headphoneError = null;
              entry.value.text = device ?? '';
            }),
          ),
          if (_headphoneError != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 6, 12, 0),
              child: Text(
                _headphoneError!,
                style: theme.textTheme.bodySmall?.copyWith(color: scheme.error),
              ),
            ),
          const SizedBox(height: 6),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: Text(
              helperText,
              style: theme.textTheme.bodySmall?.copyWith(
                color: scheme.onSurfaceVariant,
              ),
            ),
          ),
        ],
      );
    }

    final isManual = key == 'Measuring equipment';

    return TextField(
      readOnly: !isManual,
      controller: entry.value,
      decoration: InputDecoration(
        labelText: isManual ? 'Measuring equipment (optional)' : key,
        hintText: isManual ? 'Enter the lab instrument name or model' : null,
        fillColor: isManual
            ? scheme.surfaceContainerLow
            : scheme.surfaceContainer,
      ),
    );
  }

  List<Widget> _buildSetupBody(
    BuildContext context,
    ThemeData theme,
    ColorScheme scheme,
    ClinicalPalette clinical,
  ) {
    return [
      DeveloperSectionHeader(
        title: 'Measurement Setup',
        accentColor: clinical.standardMode,
      ),
      const SizedBox(height: 10),
      AccentCard(
        accentGradient: clinical.brandGradient,
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                DeveloperIconBadge(
                  icon: Icons.devices_other_rounded,
                  iconColor: clinical.standardMode,
                  backgroundColor: clinical.standardModeContainer,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Hardware & Audio Pack',
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'Verify connected device details before starting.',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            OutlinedButton.icon(
              onPressed: _busy ? null : _refreshEquipment,
              icon: const Icon(Icons.refresh_rounded, size: 19),
              label: const Text('Refresh device and audio details'),
            ),
            const SizedBox(height: 16),
            for (final entry in _fields.entries) ...[
              _buildSetupField(context, entry, clinical),
              const SizedBox(height: 12),
            ],
          ],
        ),
      ),
      const SizedBox(height: 18),
      const CalibrationOverviewCard(),
      const SizedBox(height: 20),
      GradientActionButton(
        enabled: !_busy,
        loading: _busy,
        label: 'Start calibrating',
        icon: Icons.play_arrow_rounded,
        onPressed: _start,
      ),
    ];
  }

  List<Widget> _buildRunBody(
    BuildContext context,
    ThemeData theme,
    ColorScheme scheme,
    ClinicalPalette clinical,
    bool complete,
  ) {
    final isLeft = CalibrationRun.ear(_index) == 'Left';
    final isMasking = CalibrationRun.isMasking(_index);
    final phaseAccent = isMasking ? clinical.fsMode : clinical.standardMode;
    final phaseContainer = isMasking
        ? clinical.fsModeContainer
        : clinical.standardModeContainer;
    final onPhaseContainer = isMasking
        ? clinical.onFsModeContainer
        : clinical.onStandardModeContainer;
    final earContainer = isLeft
        ? clinical.standardModeContainer
        : clinical.fsModeContainer;
    final onEarContainer = isLeft
        ? clinical.onStandardModeContainer
        : clinical.onFsModeContainer;
    final isEditingExisting = !complete && _run!.readings.containsKey(_index);
    final showSwitchHint =
        !complete && _index > 0 && _index % 90 == 0 && !_played;
    final phaseStep = (_index % 180) + 1;
    final testBadgeLabel = _run!.includesMasking
        ? (isMasking ? 'Test 2 of 2 · Masking' : 'Test 1 of 2 · Pure tone')
        : 'Pure tone';

    return [
      CalibrationProgressCard(run: _run!, currentIndex: _index),
      const SizedBox(height: 20),
      if (!complete) ...[
        DeveloperSectionHeader(
          title: CalibrationRun.stimulus(_index),
          accentColor: phaseAccent,
        ),
        const SizedBox(height: 10),
        AccentCard(
          accentGradient: isMasking
              ? LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [clinical.fsMode, clinical.standardMode],
                )
              : clinical.brandGradient,
          padding: const EdgeInsets.all(18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Wrap(
                spacing: 8,
                runSpacing: 8,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  StatusTag(
                    label: testBadgeLabel,
                    icon: isMasking
                        ? Icons.blur_on_rounded
                        : Icons.graphic_eq_rounded,
                    bg: phaseContainer,
                    fg: onPhaseContainer,
                  ),
                  StatusTag(
                    label: isLeft ? 'Left Ear' : 'Right Ear',
                    icon: Icons.hearing_rounded,
                    bg: earContainer,
                    fg: onEarContainer,
                  ),
                  StatusTag(
                    label: _run!.includesMasking
                        ? 'Point $phaseStep / 180'
                        : 'Step ${_index + 1} / ${_run!.totalCount}',
                    bg: scheme.surfaceContainerLow,
                    fg: scheme.onSurfaceVariant,
                  ),
                  if (isEditingExisting)
                    StatusTag(
                      label: 'Editing saved reading',
                      icon: Icons.edit_rounded,
                      bg: clinical.simulationBanner,
                      fg: clinical.onSimulationBanner,
                    ),
                ],
              ),
              const SizedBox(height: 14),
              Text(
                '${CalibrationRun.ear(_index)} earphone · ${CalibrationRun.frequency(_index)} Hz',
                style: theme.textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.3,
                  color: scheme.onSurface,
                ),
              ),
              const SizedBox(height: 12),
              CalibrationVolumeLevelBar(
                stepIndex: _index,
                accentColor: phaseAccent,
              ),
              if (showSwitchHint) ...[
                const SizedBox(height: 12),
                CalibrationTransitionCallout(
                  title: _index == 180
                      ? 'Next: Test 2 · Masking Noise'
                      : 'Switch to Right Earphone',
                  message: _index == 180
                      ? 'Tone measurements complete. Next: masking noise alone. Fit the left earphone to the simulator, then press Play.'
                      : 'Left ear complete. Fit the right earphone to the simulator, then press Play.',
                  icon: _index == 180
                      ? Icons.blur_on_rounded
                      : Icons.swap_horiz_rounded,
                  accentColor: phaseAccent,
                  containerColor: phaseContainer,
                  onContainerColor: onPhaseContainer,
                ),
              ],
              const SizedBox(height: 14),
              Text(
                'Fit the indicated earphone to the simulator and measure the displayed audio alone. Each file plays once to the end.',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: scheme.onSurfaceVariant,
                  height: 1.4,
                ),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Flexible(
                    child: StatusTag(
                      label: _playing
                          ? 'Playing ${CalibrationRun.stimulus(_index).toLowerCase()}…'
                          : (_played
                                ? 'Audio played · ready to record'
                                : 'Press Play before recording'),
                      icon: _playing
                          ? Icons.graphic_eq_rounded
                          : (_played
                                ? Icons.check_circle_outline_rounded
                                : Icons.play_circle_outline_rounded),
                      bg: _playing
                          ? phaseContainer
                          : (_played
                                ? clinical.standardModeContainer
                                : scheme.surfaceContainerLow),
                      fg: _playing
                          ? onPhaseContainer
                          : (_played
                                ? clinical.onStandardModeContainer
                                : scheme.onSurfaceVariant),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    flex: 3,
                    child: FilledButton.icon(
                      onPressed: _busy ? null : _play,
                      icon: Icon(
                        _played
                            ? Icons.replay_rounded
                            : Icons.play_arrow_rounded,
                        size: 20,
                      ),
                      label: Text(_played ? 'Retry' : 'Play'),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    flex: 2,
                    child: OutlinedButton.icon(
                      onPressed: _stop,
                      icon: const Icon(Icons.stop_rounded, size: 20),
                      label: const Text('Stop'),
                    ),
                  ),
                ],
              ),
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 16),
                child: _audioError != null
                    ? CalibrationErrorBanner(
                        message: _audioError!,
                        onDismiss: () => setState(() => _audioError = null),
                      )
                    : Divider(
                        height: 1,
                        color: scheme.outlineVariant.withValues(alpha: 0.6),
                      ),
              ),
              TextField(
                key: _readingFieldKey,
                controller: _value,
                onChanged: (_) {
                  if (_readingError != null) {
                    setState(() => _readingError = null);
                  }
                },
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                  signed: true,
                ),
                textInputAction: TextInputAction.done,
                onSubmitted: (_) {
                  if (!_busy && _played) _next();
                },
                decoration: InputDecoration(
                  labelText: 'Measured sound level',
                  hintText: 'e.g. 74.5',
                  suffixText: 'dB SPL',
                  errorText: _readingError,
                  errorMaxLines: 3,
                  prefixIcon: Icon(Icons.speed_rounded, color: phaseAccent),
                ),
              ),
              const SizedBox(height: 14),
              GradientActionButton(
                enabled: !_busy && _played,
                label: 'Save and next',
                icon: Icons.arrow_forward_rounded,
                onPressed: _next,
              ),
            ],
          ),
        ),
      ] else ...[
        AccentCard(
          accentGradient: clinical.brandGradient,
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  DeveloperIconBadge(
                    icon: Icons.verified_rounded,
                    iconColor: clinical.standardMode,
                    backgroundColor: clinical.standardModeContainer,
                    size: 48,
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'All ${_run!.totalCount} Readings Recorded',
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          'Measurements complete. Review or export your readings.',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: scheme.onSurfaceVariant,
                            height: 1.35,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 18),
              GradientActionButton(
                enabled: !_busy,
                label: 'Download Excel (.xlsx)',
                icon: Icons.download_rounded,
                onPressed: _export,
              ),
            ],
          ),
        ),
      ],
      const SizedBox(height: 22),
      DeveloperSectionHeader(title: 'Run Actions', accentColor: scheme.primary),
      const SizedBox(height: 10),
      AccentCard(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            OutlinedButton.icon(
              onPressed: _busy ? null : _edit,
              icon: const Icon(Icons.edit_note_rounded, size: 20),
              label: const Text('View / edit readings'),
            ),
            if (!complete) ...[
              const SizedBox(height: 10),
              OutlinedButton.icon(
                onPressed: _busy ? null : _export,
                icon: const Icon(Icons.download_rounded, size: 20),
                label: const Text('Download Excel (.xlsx)'),
              ),
            ],
            const SizedBox(height: 8),
            TextButton.icon(
              onPressed: _busy ? null : _newRun,
              style: TextButton.styleFrom(foregroundColor: scheme.error),
              icon: const Icon(Icons.restart_alt_rounded, size: 19),
              label: const Text('Start a new run'),
            ),
          ],
        ),
      ),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final clinical =
        theme.extension<ClinicalPalette>() ?? ClinicalPalette.light;
    final complete = _run != null && _index >= _run!.totalCount;

    return Scaffold(
      backgroundColor: scheme.surface,
      appBar: AppBar(
        leadingWidth: 64,
        leading: const CircleBackButton(),
        backgroundColor: Colors.transparent,
        elevation: 0,
        title: const Text(
          'Lab tone calibration',
          style: TextStyle(fontWeight: FontWeight.w700),
        ),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(3),
          child: _busy
              ? const LinearProgressIndicator(minHeight: 3)
              : const SizedBox.shrink(),
        ),
      ),
      body: SafeArea(
        child: Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 520),
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 36),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (_run == null)
                    ..._buildSetupBody(context, theme, scheme, clinical)
                  else
                    ..._buildRunBody(
                      context,
                      theme,
                      scheme,
                      clinical,
                      complete,
                    ),
                  if (_error != null)
                    Padding(
                      padding: const EdgeInsets.only(top: 12),
                      child: CalibrationErrorBanner(
                        message: _error!,
                        onDismiss: () => setState(() => _error = null),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
