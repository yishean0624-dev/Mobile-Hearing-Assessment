import 'dart:async';

import 'package:mobile_hearing_app/data/calibration/calibration_history_storage.dart';

import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:mobile_hearing_app/core/assessment_session.dart';
import 'package:mobile_hearing_app/core/errors/user_message.dart';
import 'package:mobile_hearing_app/app/theme/app_theme.dart';
import 'package:mobile_hearing_app/core/calibration/calibration_export.dart';
import 'package:mobile_hearing_app/core/calibration/calibration_metadata.dart';
import 'package:mobile_hearing_app/core/calibration/calibration_session.dart';
import 'package:mobile_hearing_app/data/calibration/calibration_storage.dart';
import 'package:mobile_hearing_app/logic/calibration/calibration_run.dart';
import 'package:mobile_hearing_app/core/audio/device_audio.dart';
import 'package:mobile_hearing_app/core/audio/assessment/assessment_audio.dart';
import 'package:mobile_hearing_app/widgets/developer/calibration/calibration_widgets.dart';
import 'package:mobile_hearing_app/widgets/developer/developer_settings_widgets.dart';
import 'package:mobile_hearing_app/widgets/setup/setup_progress.dart';
import 'package:mobile_hearing_app/widgets/shared/clinical_dialog.dart';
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
  final _runName = TextEditingController(text: 'Calibration 1');
  String? _nameError;
  final _runNameKey = GlobalKey();
  final _fields = {
    for (final key in [
      'Phone model',
      'Headphones and connection',
      'Measuring equipment',
      'Audio pack identifier',
    ])
      key: TextEditingController(),
  };
  final _scrollController = ScrollController();
  int _setupStep = 0;
  double? _setupVolume;
  int? _volumeSteps;
  bool _toneChecked = false;
  bool? _previewMasking;
  int _checkFrequency = 1000;
  CalibrationRun? _run;
  int _index = 0;
  bool _busy = true;
  bool _allowPop = false;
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

  Timer? _headphoneTimer;
  bool _pollingHeadphones = false;
  bool _foreground = true;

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
    _headphoneTimer = Timer.periodic(
      const Duration(milliseconds: 300),
      (_) => _pollHeadphones(),
    );
  }

  Future<void> _pollHeadphones() async {
    if (!mounted ||
        !_foreground ||
        _busy ||
        _run != null ||
        _pollingHeadphones) {
      return;
    }
    _pollingHeadphones = true;
    try {
      final devices = (await DeviceAudio.outputs()).toSet().toList();
      if (!mounted || !_foreground || _busy || _run != null) return;
      if (listEquals(devices, _headphones)) {
        if (_headphoneError ==
            'Unable to check connected headphones. Check the connection. Detection will retry automatically.') {
          setState(() => _headphoneError = null);
        }
        return;
      }
      final previous = _selectedHeadphones;
      final selectionChanged = previous != null && !devices.contains(previous);
      if (selectionChanged) await _stop();
      if (!mounted || !_foreground || _busy || _run != null) return;
      setState(() {
        _updateHeadphones(devices);
        if (previous != _selectedHeadphones) {
          _toneChecked = false;
          _setupVolume = null;
        }
        if (_selectedHeadphones != null) {
          _headphoneError = null;
        } else if (selectionChanged) {
          _headphoneError = 'Measurement headphones disconnected. Reconnect them or select a connected device.';
        }
      });
      if (_selectedHeadphones != null && previous != _selectedHeadphones) {
        setState(() => _busy = true);
        try {
          await _initializeVolume(.5);
        } finally {
          if (mounted) setState(() => _busy = false);
        }
      }
    } catch (_) {
      if (mounted && _run == null) {
        setState(
          () => _headphoneError = 'Unable to check connected headphones. Check the connection. Detection will retry automatically.',
        );
      }
    } finally {
      _pollingHeadphones = false;
    }
  }

  void _onSessionChanged() {
    if (mounted) {
      setState(() {
        _audioError = _session.error;
        if (_previewMasking != null &&
            !_session.playing &&
            _session.played &&
            _session.error == null) {
          _toneChecked = true;
          _previewMasking = null;
        }
      });
    }
  }

  Future<void> _load() async {
    try {
      final run = await CalibrationStorage.load();
      final suggestedName =
          run?.name ?? await CalibrationHistoryStorage.nextName();
      final metadata = await CalibrationMetadata.detect();
      final headphones = await _connectedHeadphones();
      if (run?.includesMasking == true) {
        _session.audioPackError = 'Masking calibration has been removed. Export this saved run and start a new tone-only run.';
      }
      if (mounted) {
        setState(() {
          for (final entry in (run?.equipment ?? metadata).entries) {
            _fields[entry.key]?.text = entry.value;
          }
          _run = run;
          _runName.text = suggestedName;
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
    if (_busy) return;
    if (_run != null) {
      await _finishRun(startNew: false);
      return;
    }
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
    if (_runName.text.trim().isEmpty) {
      setState(() => _nameError = 'Enter a name.');
      _reveal(_runNameKey);
      return;
    }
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
          _headphoneError = 'Selected headphones disconnected. Reconnect them or select a connected device.';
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

  Future<void> _preview() async {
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
      _previewMasking = null;
      _toneChecked = false;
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
      _previewMasking = false;
      await _session.playOutputCheck(_checkFrequency);
      if (mounted && _session.error != null) {
        setState(() => _previewMasking = null);
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _previewMasking = null;
          _audioError = 'Unable to prepare the output check. Check the headphones and retry.';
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
    if (!_toneChecked || _playing || _startingPlay || _setupVolume == null) {
      setState(
        () => _audioError = 'Let the tone output check finish before starting.',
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
          _headphoneError = 'Selected headphones disconnected. Reconnect them or select a connected device.';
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
        name: _runName.text,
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
    if (selected != null && mounted && !_run!.includesMasking) {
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

  Future<void> _newRun() => _finishRun(startNew: true);

  Future<void> _finishRun({required bool startNew}) async {
    await _stop();
    if (!mounted) return;
    final choice = await showDialog<String>(
      context: context,
      builder: (dialogContext) => ClinicalDialog(
        centered: true,
        icon: startNew ? Icons.add_circle_outline_rounded : Icons.exit_to_app_rounded,
        title: startNew ? 'Start a new run?' : 'Leave this run?',
        subtitle:
            'Save this run to calibration history, or discard the current draft. Previously saved history is kept.',
        stackActions: true,
        actions: [
          ClinicalDialogButton.primary(
            context: dialogContext,
            label: 'Save & exit',
            onPressed: () => Navigator.pop(dialogContext, 'save'),
          ),
          ClinicalDialogButton.secondary(
            context: dialogContext,
            label: 'Discard',
            danger: true,
            onPressed: () => Navigator.pop(dialogContext, 'discard'),
          ),
          ClinicalDialogButton.subtle(
            context: dialogContext,
            label: 'Cancel',
            onPressed: () => Navigator.pop(dialogContext),
          ),
        ],
      ),
    );
    if (choice == null || !mounted) return;
    setState(() => _busy = true);
    try {
      if (choice == 'save') await CalibrationHistoryStorage.save(_run!);
      await CalibrationStorage.clearDraft();
    } catch (_) {
      if (mounted) {
        setState(() {
          _busy = false;
          _error = 'Unable to save or close the draft. Your current run is retained. Retry.';
        });
      }
      return;
    }
    if (!mounted) return;
    if (!startNew) {
      setState(() {
        _busy = false;
        _allowPop = true;
      });
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) Navigator.pop(context);
      });
      return;
    }
    final suggestedName = await CalibrationHistoryStorage.nextName();
    if (!mounted) return;
    setState(() {
      _run = null;
      _runName.text = suggestedName;
      _nameError = null;
      _setupStep = 0;
      _headphoneError = null;
      _readingError = null;
      _audioError = null;
      _session.mediaVolume = null;
      _session.audioPackError = null;
      _setupVolume = null;
      _toneChecked = false;
      _index = 0;
      _played = false;
      _value.clear();
      _error = null;
    });
    _scrollToTop();
    await _refreshEquipment();
    if (_selectedHeadphones != null) await _initializeVolume(.5);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _foreground = state == AppLifecycleState.resumed;
    _session.setForeground(_foreground);
    if (_foreground) unawaited(_pollHeadphones());
  }

  @override
  void dispose() {
    _headphoneTimer?.cancel();
    AssessmentSession.labCalibrationOpen = false;
    WidgetsBinding.instance.removeObserver(this);
    _session.removeListener(_onSessionChanged);
    _session.dispose();
    _scrollController.dispose();
    _value.dispose();
    _runName.dispose();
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
            emptyMessage: 'Connect headphones. The list updates automatically.',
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
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.error,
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
        TextField(
          key: _runNameKey,
          controller: _runName,
          enabled: !_busy,
          textCapitalization: TextCapitalization.sentences,
          onChanged: (_) {
            if (_nameError != null) {
              setState(
                () => _nameError = _runName.text.trim().isEmpty
                    ? 'Enter a name.'
                    : null,
              );
            }
          },
          decoration: InputDecoration(
            labelText: 'Name',
            errorText: _nameError,
          ),
        ),
        const SizedBox(height: 18),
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
                    label: '${_toneChecked ? 1 : 0} / 1 checked',
                    icon: _toneChecked
                        ? Icons.check_circle_rounded
                        : Icons.radio_button_unchecked_rounded,
                    bg: _toneChecked
                        ? clinical.standardModeContainer
                        : scheme.surfaceContainerLow,
                    fg: _toneChecked
                        ? clinical.onStandardModeContainer
                        : scheme.onSurfaceVariant,
                  ),
                ],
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
                    _toneChecked = false;
                  });
                },
              ),
              const SizedBox(height: 12),
              const Text('Both ears play together during the output check.'),
              const SizedBox(height: 12),
              Center(
                child: TonePlaybackEmblem(
                  playing: _playing || _startingPlay,
                  highlighted: _toneChecked,
                  size: 124,
                  accentColor: clinical.standardMode,
                  accentContainer: clinical.standardModeContainer,
                ),
              ),
              const SizedBox(height: 8),
              AnimatedSwitcher(
                duration: const Duration(milliseconds: 220),
                child: Text(
                  (_playing || _startingPlay)
                      ? 'Playing tone check...'
                      : (_toneChecked)
                      ? 'Tone check completed. You can start calibrating.'
                      : 'Play the tone output check at 100% to verify equipment range.',
                  key: ValueKey(
                    '${_playing || _startingPlay}:$_previewMasking:$_toneChecked',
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
                playing:
                    (_playing || _startingPlay) && _previewMasking == false,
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
                onPlay: _preview,
                onStop: _stop,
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
                                _busy || _playing || _selectedHeadphones == null
                                ? null
                                : (value) => setState(() {
                                    _setupVolume = value;
                                    _toneChecked = false;
                                  }),
                            onChangeEnd:
                                _busy || _playing || _selectedHeadphones == null
                                ? null
                                : (value) async {
                                    setState(() => _busy = true);
                                    try {
                                      await _initializeVolume(value);
                                      _session.mediaVolume = _setupVolume;
                                    } catch (_) {
                                      if (mounted) {
                                        setState(
                                          () => _audioError = 'Unable to adjust media volume. Retry.',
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
              if (_playing && _previewMasking == null) ...[
                const SizedBox(height: 10),
                OutlinedButton.icon(
                  onPressed: _stop,
                  icon: const Icon(Icons.stop_rounded),
                  label: const Text('Stop audio'),
                ),
              ],
              const SizedBox(height: 14),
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
        enabled: !_busy && !_playing && !_startingPlay && _toneChecked,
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
                enabled: !_busy && _played && !_run!.includesMasking,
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
      canPop: _allowPop || (_run == null && _setupStep == 0),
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
