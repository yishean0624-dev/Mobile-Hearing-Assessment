import 'package:flutter/material.dart';
import 'package:mobile_hearing_app/services/assessment_session.dart';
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
import 'package:mobile_hearing_app/widgets/setup/setup_progress.dart';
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
  final _scrollController = ScrollController();
  int _setupStep = 0;
  double? _setupVolume;
  int? _volumeSteps;
  bool _outputConfirmed = false, _toneChecked = false, _maskChecked = false;
  bool? _previewMasking;
  int _checkFrequency = 1000;
  bool _checkRight = false;
  CalibrationRun? _run;
  int _index = 0;
  bool _busy = true;
  bool _startingPlay = false;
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
    AssessmentSession.labCalibrationOpen = true;
    WidgetsBinding.instance.addObserver(this);
    _session.addListener(_onSessionChanged);
    _load();
  }

  void _onSessionChanged() {
    if (mounted) {
      setState(() {
        _audioError = _session.error;
        if (_previewMasking != null &&
            !_session.playing &&
            _session.played &&
            _session.error == null) {
          if (_previewMasking!) {
            _maskChecked = true;
          } else {
            _toneChecked = true;
          }
          _previewMasking = null;
        }
      });
    }
  }

  Future<void> _load() async {
    try {
      final run = await CalibrationStorage.load();
      final metadata = await CalibrationMetadata.detect();
      final headphones = await _connectedHeadphones();
      final recordedMaskingPack =
          run?.equipment['Masking audio pack identifier'];
      if (run != null &&
          run.includesMasking &&
          recordedMaskingPack != null &&
          recordedMaskingPack != metadata['Masking audio pack identifier']) {
        _session.audioPackError = 'The masking audio files changed since this draft was created. Export these readings and start a new run for the installed audio pack.';
      }
      if (mounted) {
        setState(() {
          for (final entry in (run?.equipment ?? metadata).entries) {
            _fields[entry.key]?.text = entry.value;
          }
          _run = run;
          _audioError = _session.audioPackError;
          if (run == null) _updateHeadphones(headphones);
          _session.mediaVolume = run?.mediaVolume;
          _session.headphones = run?.equipment['Headphones and connection'];
          _index = run?.nextIndex ?? 0;
        });
      }
      final expected =
          run?.equipment['Headphones and connection'] ?? _selectedHeadphones;
      if (expected != null && headphones.contains(expected)) {
        await _initializeVolume(run?.mediaVolume ?? .5);
      }
    } catch (_) {
      if (mounted) {
        setState(
          () => _error = 'Unable to restore the saved draft or media volume. Reconnect the recorded headphones and retry.',
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _stop() async {
    _previewMasking = null;
    if (_startingPlay && mounted) {
      setState(() => _startingPlay = false);
    } else {
      _startingPlay = false;
    }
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

  Future<void> _initializeVolume(double target) async {
    await DeviceAudio.setVolume(target);
    final actual = await DeviceAudio.volume();
    final steps = await DeviceAudio.volumeSteps();
    if (mounted) {
      setState(() {
        _setupVolume = actual;
        _volumeSteps = steps;
      });
    }
  }

  void _scrollToTop() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && _scrollController.hasClients) {
        _scrollController.jumpTo(0);
      }
    });
  }

  Future<void> _back() async {
    if (_run == null && _setupStep == 1) {
      await _stop();
      if (!mounted) return;
      setState(() {
        _setupStep = 0;
        _audioError = null;
      });
      _scrollToTop();
      return;
    }
    if (mounted) Navigator.maybePop(context);
  }

  Future<void> _continueToOutputCheck() async {
    if (_busy) return;
    if (_selectedHeadphones == null) {
      setState(
        () =>
            _headphoneError = 'Connect and select the measurement headphones.',
      );
      _reveal(_headphoneFieldKey);
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
      _audioError = null;
    });
    try {
      final devices = await _connectedHeadphones();
      if (!mounted) return;
      if (!devices.contains(_selectedHeadphones)) {
        setState(() {
          _updateHeadphones(devices);
          _headphoneError =
              'Selected headphones disconnected. Refresh and select a connected device.';
        });
        _reveal(_headphoneFieldKey);
        return;
      }
      if (_setupVolume == null) {
        try {
          await _initializeVolume(.5);
        } catch (_) {
          if (mounted) {
            _audioError =
                'Unable to set the default volume. Retry the output check.';
          }
        }
      }
      if (!mounted) return;
      setState(() {
        _headphoneError = null;
        _setupStep = 1;
      });
      _scrollToTop();
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _preview(bool masking) async {
    if (_selectedHeadphones == null) {
      setState(
        () =>
            _headphoneError = 'Connect and select the measurement headphones.',
      );
      _reveal(_headphoneFieldKey);
      return;
    }
    setState(() {
      _busy = true;
      _startingPlay = true;
      _previewMasking = masking;
      _audioError = null;
    });
    try {
      final devices = await _connectedHeadphones();
      if (!mounted) return;
      if (!devices.contains(_selectedHeadphones)) {
        setState(() {
          _previewMasking = null;
          _headphoneError = 'Reconnect the selected headphones and retry.';
        });
        _reveal(_headphoneFieldKey);
        return;
      }
      await _session.stop();
      if (!mounted) return;
      if (_setupVolume == null) await _initializeVolume(.5);
      _session.mediaVolume = _setupVolume;
      _session.headphones = _selectedHeadphones;
      _previewMasking = masking;
      final index =
          (masking ? 180 : 0) +
          (_checkRight ? 90 : 0) +
          CalibrationRun.frequencies.indexOf(_checkFrequency) * 10 +
          9;
      await _session.play(index);
      if (mounted && _session.error != null) {
        setState(() => _previewMasking = null);
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _previewMasking = null;
          _audioError =
              'Unable to prepare the output check. Check the headphones and retry.';
        });
      }
    } finally {
      if (mounted) {
        setState(() {
          _busy = false;
          _startingPlay = false;
        });
      }
    }
  }

  Future<void> _start() async {
    if (!_outputConfirmed ||
        !_toneChecked ||
        !_maskChecked ||
        _setupVolume == null) {
      setState(
        () => _audioError = 'Play both output checks and confirm the measuring equipment can measure them before starting.',
      );
      return;
    }
    await _stop();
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
        _session.played = false;
        _index = 0;
        _error = null;
      });
      // The first point waits for an explicit Play.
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
      _startingPlay = true;
      _error = null;
      _played = false;
    });
    try {
      await _session.play(_index);
    } finally {
      if (mounted) {
        setState(() {
          _busy = false;
          _startingPlay = false;
        });
      }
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
        _setupStep = 0;
        _headphoneError = null;
        _readingError = null;
        _audioError = null;
        _session.mediaVolume = null;
        _session.audioPackError = null;
        _setupVolume = null;
        _outputConfirmed = false;
        _toneChecked = false;
        _maskChecked = false;
        _index = 0;
        _played = false;
        _value.clear();
        _error = null;
      });
      _scrollToTop();
      await _refreshEquipment();
      if (_selectedHeadphones != null) await _initializeVolume(.5);
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _session.setForeground(state == AppLifecycleState.resumed);
  }

  @override
  void dispose() {
    AssessmentSession.labCalibrationOpen = false;
    WidgetsBinding.instance.removeObserver(this);
    _session.removeListener(_onSessionChanged);
    _session.dispose();
    _scrollController.dispose();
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
            onChanged: (device) async {
              await _stop();
              if (!mounted) return;
              setState(() {
                _selectedHeadphones = device;
                _headphoneError = null;
                entry.value.text = device ?? '';
                _toneChecked = false;
                _maskChecked = false;
                _outputConfirmed = false;
              });
              if (device != null) {
                try {
                  await _initializeVolume(.5);
                } catch (_) {
                  if (mounted) {
                    setState(
                      () => _audioError = 'Unable to set the default volume. Retry the output check.',
                    );
                  }
                }
              }
            },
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
    if (_setupStep == 0) {
      return [
        const SetupProgress(
          step: 1,
          totalSteps: 2,
          label: 'Hardware & Audio Pack',
        ),
        const SizedBox(height: 16),
        SectionHeader(
          title: 'DEVICE & AUDIO SETUP',
          accentColor: clinical.standardMode,
        ),
        const SizedBox(height: 10),
        AccentCard(
          accentGradient: clinical.brandGradient,
          padding: const EdgeInsets.all(18),
          child: Material(
            type: MaterialType.transparency,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    DeveloperIconBadge(
                      icon: Icons.devices_other_rounded,
                      iconColor: clinical.standardMode,
                      backgroundColor: clinical.standardModeContainer,
                      size: 38,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        'Hardware & Audio Pack',
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    TextButton.icon(
                      onPressed: _busy ? null : _refreshEquipment,
                      style: TextButton.styleFrom(
                        visualDensity: VisualDensity.compact,
                        padding: const EdgeInsets.symmetric(horizontal: 10),
                      ),
                      icon: const Icon(Icons.refresh_rounded, size: 18),
                      label: const Text('Refresh'),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                for (final entry in _fields.entries) ...[
                  _buildSetupField(context, entry, clinical),
                  const SizedBox(height: 12),
                ],
              ],
            ),
          ),
        ),
        const SizedBox(height: 22),
        GradientActionButton(
          enabled: !_busy,
          loading: _busy,
          label: 'Continue',
          icon: Icons.arrow_forward_rounded,
          onPressed: _continueToOutputCheck,
        ),
      ];
    }

    return [
      const SetupProgress(step: 2, totalSteps: 2, label: 'Output Check'),
      const SizedBox(height: 16),
      SectionHeader(
        title: 'OUTPUT VERIFICATION',
        accentColor: clinical.standardMode,
      ),
      const SizedBox(height: 10),
      AccentCard(
        padding: const EdgeInsets.all(18),
        child: Material(
          type: MaterialType.transparency,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  DeveloperIconBadge(
                    icon: Icons.tune_rounded,
                    iconColor: clinical.standardMode,
                    backgroundColor: clinical.standardModeContainer,
                    size: 38,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      'Output Check',
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  StatusTag(
                    label:
                        '${(_toneChecked ? 1 : 0) + (_maskChecked ? 1 : 0)} / 2 checked',
                    icon: _toneChecked && _maskChecked
                        ? Icons.check_circle_rounded
                        : Icons.radio_button_unchecked_rounded,
                    bg: _toneChecked && _maskChecked
                        ? clinical.standardModeContainer
                        : scheme.surfaceContainerLow,
                    fg: _toneChecked && _maskChecked
                        ? clinical.onStandardModeContainer
                        : scheme.onSurfaceVariant,
                  ),
                ],
              ),
              if (_selectedHeadphones != null) ...[
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 9,
                  ),
                  decoration: BoxDecoration(
                    color: clinical.standardModeContainer.withValues(
                      alpha: 0.6,
                    ),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: clinical.standardMode.withValues(alpha: 0.2),
                    ),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        Icons.headphones_rounded,
                        size: 18,
                        color: clinical.standardMode,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          _selectedHeadphones!,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.labelLarge?.copyWith(
                            fontWeight: FontWeight.w700,
                            color: clinical.onStandardModeContainer,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
              const SizedBox(height: 12),
              Text(
                'Use the lab measurement setup. Play tones and masking separately at app level 1.00. This checks equipment range; it does not establish calibration. Check other frequencies and ears as needed.',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: scheme.onSurfaceVariant,
                  height: 1.4,
                ),
              ),
              const SizedBox(height: 14),
              Container(
                padding: const EdgeInsets.fromLTRB(14, 12, 14, 8),
                decoration: BoxDecoration(
                  color: scheme.surfaceContainerLow,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        Icon(
                          _setupVolume == null
                              ? Icons.headphones_outlined
                              : Icons.volume_up_rounded,
                          size: 18,
                          color: _setupVolume == null
                              ? scheme.onSurfaceVariant
                              : clinical.standardMode,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            _setupVolume == null
                                ? 'Connect and select headphones to initialize phone volume to 50%.'
                                : 'Phone media volume: ${(_setupVolume! * 100).round()}%',
                            style: theme.textTheme.labelMedium?.copyWith(
                              fontWeight: FontWeight.w700,
                              color: _setupVolume == null
                                  ? scheme.onSurfaceVariant
                                  : scheme.onSurface,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        Icon(
                          Icons.volume_mute_rounded,
                          size: 20,
                          color: scheme.onSurfaceVariant,
                        ),
                        Expanded(
                          child: Slider(
                            value: (_setupVolume ?? .5).clamp(0.0, 1.0),
                            divisions: _volumeSteps,
                            label: '${((_setupVolume ?? .5) * 100).round()}%',
                            onChanged:
                                _busy ||
                                    _playing ||
                                    _selectedHeadphones == null
                                ? null
                                : (value) => setState(() {
                                    _setupVolume = value;
                                    _outputConfirmed = false;
                                    _toneChecked = false;
                                    _maskChecked = false;
                                  }),
                            onChangeEnd:
                                _busy ||
                                    _playing ||
                                    _selectedHeadphones == null
                                ? null
                                : (value) async {
                                    setState(() => _busy = true);
                                    try {
                                      await _initializeVolume(value);
                                      _session.mediaVolume = _setupVolume;
                                    } catch (_) {
                                      if (mounted) {
                                        setState(
                                          () => _audioError =
                                              'Unable to adjust media volume. Retry.',
                                        );
                                      }
                                    } finally {
                                      if (mounted) {
                                        setState(() => _busy = false);
                                      }
                                    }
                                  },
                          ),
                        ),
                        Icon(
                          Icons.volume_up_rounded,
                          size: 20,
                          color: scheme.onSurfaceVariant,
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              ClinicalDropdown<int>(
                items: CalibrationRun.frequencies,
                selected: _checkFrequency,
                titleBuilder: (f) => '$f Hz',
                enableSearch: false,
                labelText: 'Check frequency',
                placeholderTitle: 'Select frequency',
                showLeadingIcon: false,
                sheetTitle: 'Check Frequency',
                itemsHeader: 'CALIBRATION FREQUENCIES',
                enabled: !_busy && !_playing,
                onChanged: (f) {
                  if (f == null) return;
                  setState(() {
                    _checkFrequency = f;
                    _outputConfirmed = false;
                  });
                },
              ),
              const SizedBox(height: 12),
              _EarToggleSelector(
                isRight: _checkRight,
                enabled: !_busy && !_playing,
                onChanged: (right) => setState(() {
                  _checkRight = right;
                  _outputConfirmed = false;
                }),
              ),
              const SizedBox(height: 12),
              Center(
                child: TonePlaybackEmblem(
                  playing: _playing || _startingPlay,
                  highlighted: _toneChecked && _maskChecked,
                  size: 124,
                  accentColor: _previewMasking == true
                      ? clinical.fsMode
                      : clinical.standardMode,
                  accentContainer: _previewMasking == true
                      ? clinical.fsModeContainer
                      : clinical.standardModeContainer,
                ),
              ),
              const SizedBox(height: 8),
              AnimatedSwitcher(
                duration: const Duration(milliseconds: 220),
                child: Text(
                  (_playing || _startingPlay)
                      ? (_previewMasking == true
                            ? 'Playing masking check...'
                            : 'Playing tone check...')
                      : (_toneChecked && _maskChecked)
                      ? 'Both checks completed. Confirm equipment range below.'
                      : 'Play both output checks at 100% to verify equipment range.',
                  key: ValueKey(
                    '${_playing || _startingPlay}:$_previewMasking:$_toneChecked:$_maskChecked',
                  ),
                  textAlign: TextAlign.center,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: (_playing || _startingPlay)
                        ? scheme.onSurface
                        : scheme.onSurfaceVariant,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              const SizedBox(height: 14),
              TonePlaybackButton(
                playing: (_playing || _startingPlay) && _previewMasking == false,
                enabled: !_busy && !_playing,
                playLabel: _toneChecked
                    ? 'Tone checked · Play again'
                    : 'Play tone check (100%)',
                stopLabel: 'Stop audio',
                playIcon: _toneChecked
                    ? Icons.check_circle_rounded
                    : Icons.graphic_eq_rounded,
                idleBackgroundColor: clinical.standardModeContainer,
                idleForegroundColor: clinical.onStandardModeContainer,
                onPlay: () => _preview(false),
                onStop: _stop,
              ),
              const SizedBox(height: 10),
              TonePlaybackButton(
                playing: (_playing || _startingPlay) && _previewMasking == true,
                enabled: !_busy && !_playing,
                playLabel: _maskChecked
                    ? 'Masking checked · Play again'
                    : 'Play masking check (100%)',
                stopLabel: 'Stop audio',
                playIcon: _maskChecked
                    ? Icons.check_circle_rounded
                    : Icons.blur_on_rounded,
                idleBackgroundColor: clinical.fsModeContainer,
                idleForegroundColor: clinical.onFsModeContainer,
                onPlay: () => _preview(true),
                onStop: _stop,
              ),
              if (_playing && _previewMasking == null) ...[
                const SizedBox(height: 10),
                OutlinedButton.icon(
                  onPressed: _stop,
                  icon: const Icon(Icons.stop_rounded),
                  label: const Text('Stop audio'),
                ),
              ],
              const SizedBox(height: 14),
              Material(
                color: _outputConfirmed
                    ? clinical.standardModeContainer.withValues(alpha: 0.45)
                    : scheme.surfaceContainerLow,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                  side: BorderSide(
                    color: _outputConfirmed
                        ? clinical.standardMode.withValues(alpha: 0.4)
                        : scheme.outlineVariant.withValues(alpha: 0.7),
                  ),
                ),
                clipBehavior: Clip.antiAlias,
                child: CheckboxListTile(
                  controlAffinity: ListTileControlAffinity.leading,
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  title: Text(
                    'The lab equipment can measure the output at this phone volume.',
                    style: theme.textTheme.bodySmall?.copyWith(
                      fontWeight: FontWeight.w600,
                      color: !_toneChecked || !_maskChecked
                          ? scheme.onSurfaceVariant
                          : scheme.onSurface,
                      height: 1.35,
                    ),
                  ),
                  subtitle: !_toneChecked || !_maskChecked
                      ? Padding(
                          padding: const EdgeInsets.only(top: 2),
                          child: Text(
                            'Play both output checks above to enable confirmation.',
                            style: theme.textTheme.labelSmall?.copyWith(
                              color: scheme.onSurfaceVariant,
                            ),
                          ),
                        )
                      : null,
                  value: _outputConfirmed,
                  onChanged: !_toneChecked || !_maskChecked || _playing || _busy
                      ? null
                      : (v) => setState(() => _outputConfirmed = v!),
                ),
              ),
              if (_audioError != null) ...[
                const SizedBox(height: 12),
                CalibrationErrorBanner(
                  message: _audioError!,
                  onDismiss: () => setState(() => _audioError = null),
                ),
              ],
            ],
          ),
        ),
      ),
      const SizedBox(height: 18),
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
    final isMasking = CalibrationRun.isMasking(_index);
    final phaseAccent = isMasking ? clinical.fsMode : clinical.standardMode;
    final phaseContainer = isMasking
        ? clinical.fsModeContainer
        : clinical.standardModeContainer;
    final onPhaseContainer = isMasking
        ? clinical.onFsModeContainer
        : clinical.onStandardModeContainer;
    final isEditingExisting = !complete && _run!.readings.containsKey(_index);
    final showSwitchHint =
        !complete && _index > 0 && _index % 90 == 0 && !_played;
    final phaseStep = (_index % 180) + 1;
    final testBadgeLabel = _run!.includesMasking
        ? (isMasking ? 'Test 2 of 2 · Masking' : 'Test 1 of 2 · Pure tone')
        : 'Pure tone';

    return [
      CalibrationProgressCard(run: _run!, currentIndex: _index),
      const SizedBox(height: 14),
      if (!complete) ...[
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
              Row(
                children: [
                  Flexible(
                    child: StatusTag(
                      label: testBadgeLabel,
                      icon: isMasking
                          ? Icons.blur_on_rounded
                          : Icons.graphic_eq_rounded,
                      bg: phaseContainer,
                      fg: onPhaseContainer,
                    ),
                  ),
                  const SizedBox(width: 8),
                  if (isEditingExisting)
                    StatusTag(
                      label: 'Editing',
                      icon: Icons.edit_rounded,
                      bg: clinical.simulationBanner,
                      fg: clinical.onSimulationBanner,
                    )
                  else
                    Text(
                      _run!.includesMasking
                          ? 'Point $phaseStep / 180'
                          : 'Step ${_index + 1} / ${_run!.totalCount}',
                      style: theme.textTheme.labelMedium?.copyWith(
                        color: scheme.onSurfaceVariant,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 12),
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
                      ? 'Tone measurements complete. Fit the left earphone to the simulator, then press Play.'
                      : 'Left ear complete. Fit the right earphone to the simulator, then press Play.',
                  icon: _index == 180
                      ? Icons.blur_on_rounded
                      : Icons.swap_horiz_rounded,
                  accentColor: phaseAccent,
                  containerColor: phaseContainer,
                  onContainerColor: onPhaseContainer,
                ),
              ],
              const SizedBox(height: 12),
              Center(
                child: TonePlaybackEmblem(
                  playing: _playing || _startingPlay,
                  highlighted: _played,
                  size: 124,
                  accentColor: phaseAccent,
                  accentContainer: phaseContainer,
                ),
              ),
              const SizedBox(height: 8),
              AnimatedSwitcher(
                duration: const Duration(milliseconds: 220),
                child: Text(
                  (_playing || _startingPlay)
                      ? (isMasking
                            ? 'Playing masking stimulus...'
                            : 'Playing Tone...')
                      : _played
                      ? 'Stimulus finished. Enter measured dB SPL below.'
                      : 'Tap Play to present this stimulus.',
                  key: ValueKey(
                    '${_playing || _startingPlay}:$isMasking:$_played',
                  ),
                  textAlign: TextAlign.center,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: (_playing || _startingPlay) || _played
                        ? scheme.onSurface
                        : scheme.onSurfaceVariant,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              const SizedBox(height: 14),
              TonePlaybackButton(
                playing: _playing || _startingPlay,
                enabled: !_busy,
                playLabel: _played ? 'Retry' : 'Play',
                stopLabel: 'Stop',
                playIcon: _played
                    ? Icons.replay_rounded
                    : Icons.play_arrow_rounded,
                idleBackgroundColor: phaseContainer,
                idleForegroundColor: onPhaseContainer,
                onPlay: _play,
                onStop: _stop,
              ),
              if (_audioError != null) ...[
                const SizedBox(height: 12),
                CalibrationErrorBanner(
                  message: _audioError!,
                  onDismiss: () => setState(() => _audioError = null),
                ),
              ],
              const SizedBox(height: 14),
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
                          'Review or export your measurements.',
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
      const SizedBox(height: 14),
      if (!complete)
        Row(
          children: [
            Expanded(
              child: OutlinedButton.icon(
                onPressed: _busy ? null : _edit,
                icon: const Icon(Icons.edit_note_rounded, size: 19),
                label: const Text(
                  'Readings',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: OutlinedButton.icon(
                onPressed: _busy ? null : _export,
                icon: const Icon(Icons.download_rounded, size: 19),
                label: const Text(
                  'Export .xlsx',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ),
          ],
        )
      else
        OutlinedButton.icon(
          onPressed: _busy ? null : _edit,
          icon: const Icon(Icons.edit_note_rounded, size: 19),
          label: const Text('View / edit readings'),
        ),
      const SizedBox(height: 6),
      Center(
        child: TextButton.icon(
          onPressed: _busy ? null : _newRun,
          style: TextButton.styleFrom(foregroundColor: scheme.error),
          icon: const Icon(Icons.restart_alt_rounded, size: 19),
          label: const Text('Start a new run'),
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

    return PopScope(
      canPop: _run != null || _setupStep == 0,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _back();
      },
      child: Scaffold(
        backgroundColor: scheme.surface,
        appBar: AppBar(
          leadingWidth: 64,
          leading: CircleBackButton(onTap: _back),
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
                controller: _scrollController,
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
      ),
    );
  }
}

class _EarToggleSelector extends StatelessWidget {
  const _EarToggleSelector({
    required this.isRight,
    required this.enabled,
    required this.onChanged,
  });

  final bool isRight;
  final bool enabled;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final clinical =
        theme.extension<ClinicalPalette>() ?? ClinicalPalette.light;

    Widget buildOption({
      required String label,
      required String badge,
      required bool selected,
      required bool value,
    }) {
      return Expanded(
        child: InkWell(
          onTap: enabled && !selected ? () => onChanged(value) : null,
          borderRadius: BorderRadius.circular(10),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 160),
            padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 10),
            decoration: BoxDecoration(
              color: selected
                  ? scheme.surfaceContainerLowest
                  : Colors.transparent,
              borderRadius: BorderRadius.circular(10),
              border: selected
                  ? Border.all(
                      color: clinical.standardMode.withValues(alpha: 0.4),
                    )
                  : null,
              boxShadow: selected
                  ? [
                      BoxShadow(
                        color: scheme.shadow.withValues(alpha: 0.05),
                        blurRadius: 6,
                        offset: const Offset(0, 2),
                      ),
                    ]
                  : null,
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Container(
                  width: 22,
                  height: 22,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: selected
                        ? clinical.standardModeContainer
                        : scheme.surfaceContainerHigh,
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Text(
                    badge,
                    style: theme.textTheme.labelSmall?.copyWith(
                      fontWeight: FontWeight.w800,
                      color: selected
                          ? clinical.onStandardModeContainer
                          : scheme.onSurfaceVariant,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Flexible(
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.labelLarge?.copyWith(
                      fontWeight: selected ? FontWeight.w700 : FontWeight.w600,
                      color: selected
                          ? scheme.onSurface
                          : scheme.onSurfaceVariant,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }

    return Opacity(
      opacity: enabled ? 1.0 : 0.6,
      child: Container(
        padding: const EdgeInsets.all(4),
        decoration: BoxDecoration(
          color: scheme.surfaceContainerLow,
          borderRadius: BorderRadius.circular(13),
          border: Border.all(
            color: scheme.outlineVariant.withValues(alpha: 0.7),
          ),
        ),
        child: Row(
          children: [
            buildOption(
              label: 'Left ear',
              badge: 'L',
              selected: !isRight,
              value: false,
            ),
            const SizedBox(width: 4),
            buildOption(
              label: 'Right ear',
              badge: 'R',
              selected: isRight,
              value: true,
            ),
          ],
        ),
      ),
    );
  }
}
