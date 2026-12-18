import 'dart:async';

import 'package:mobile_hearing_app/core/calibration/calibration_import.dart';
import 'package:mobile_hearing_app/data/spl_hl/hearing_level_storage.dart';
import 'package:mobile_hearing_app/logic/spl_hl/hearing_level.dart';
import 'package:mobile_hearing_app/widgets/developer/calibration/calibration_history_widgets.dart'
    show CalibrationImportDialog;
import 'package:mobile_hearing_app/widgets/developer/calibration/calibration_restore_dialog.dart';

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
  bool get _toneChecked => _played && _session.error == null;
  bool get _canStartCalibration =>
      _foreground && !_busy && _toneChecked && _setupVolume != null;
  int _checkFrequency = 1000;
  CalibrationRun? _run;
  CalibrationRun? _saved;
  HearingLevel? _references;
  bool _requiresRestore = false;
  bool _loadFailed = false;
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
          _played = false;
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
      setState(() => _audioError = _session.error);
    }
  }

  Future<void> _load() async {
    try {
      final state = await CalibrationStorage.state();
      final run = state.draft ?? state.saved;
      final suggestedName = run?.name ?? 'Calibration 1';
      final metadata = await CalibrationMetadata.detect();
      final headphones = await _connectedHeadphones();
      try {
        _references = await HearingLevelStorage.load();
      } catch (_) {
        _references = null;
      }
      if (mounted) {
        setState(() {
          _saved = state.saved;
          _requiresRestore = run != null && state.draft == null;
          _loadFailed = false;
          _error = null;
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
      if (!_requiresRestore &&
          expected != null &&
          headphones.contains(expected)) {
        await _initializeVolume(run?.mediaVolume ?? .5);
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _loadFailed = true;
          _error =
              'Could not open the calibration. Check the headphones and retry.';
        });
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _stop() async {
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
        _played = false;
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
    if (_busy || _playing || !_foreground) return;
    if (_selectedHeadphones == null) {
      setState(
        () => _audioError =
            'Reconnect the headphones or go back to select a device.',
      );
      return;
    }
    setState(() {
      _busy = true;
      _startingPlay = true;
      _played = false;
      _error = null;
      _audioError = null;
    });
    try {
      final devices = await _connectedHeadphones();
      if (!mounted || !_foreground || !_startingPlay) return;
      if (!devices.contains(_selectedHeadphones)) {
        setState(() {
          _audioError = 'Reconnect the selected headphones and retry.';
        });
        return;
      }
      if (_setupVolume == null) await _initializeVolume(.5);
      if (!mounted || !_foreground || !_startingPlay) return;
      _session.mediaVolume = _setupVolume;
      _session.headphones = _selectedHeadphones;
      await _session.playOutputCheck(_checkFrequency);
    } catch (_) {
      if (mounted) {
        setState(() {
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
    if (!_canStartCalibration || _loadFailed) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await _stop();
      if (!mounted || !_foreground || !_toneChecked) return;
      if (_saved != null) {
        final proceed = await showDialog<bool>(
          context: context,
          builder: (ctx) => ClinicalDialog(
            title: 'Start a replacement calibration?',
            subtitle: 'Saving or completing this run will replace the saved calibration. Discarding the draft keeps the saved one.',
            icon: Icons.restart_alt_rounded,
            actions: [
              ClinicalDialogButton.secondary(
                context: ctx,
                label: 'Cancel',
                onPressed: () => Navigator.pop(ctx, false),
              ),
              ClinicalDialogButton.primary(
                context: ctx,
                label: 'Start',
                onPressed: () => Navigator.pop(ctx, true),
              ),
            ],
          ),
        );
        if (!mounted || proceed != true || !_foreground || !_toneChecked) {
          return;
        }
      }
      final double volume;
      try {
        volume = await _session.validateSetup();
        if (volume <= 0) {
          throw const UserMessage('Turn up the phone media volume.');
        }
      } catch (e) {
        if (mounted) {
          setState(() {
            _played = false;
            _audioError = errorMessage(
              e,
              fallback:
                  'Check the headphones and volume, then play the tone again.',
            );
          });
        }
        return;
      }
      if (!mounted || !_foreground || !_toneChecked) return;
      final run = CalibrationRun(
        name: _runName.text,
        equipment: _fields.map((k, v) => MapEntry(k, v.text.trim())),
        mediaVolume: volume,
      );
      await CalibrationStorage.save(run);
      if (!mounted) return;
      setState(() {
        _run = run;
        _requiresRestore = false;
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
      if (_requiresRestore) {
        final metadata = await CalibrationMetadata.detect();
        final equipment = _run!.equipment;
        if (!mounted || !_startingPlay || !_foreground) return;
        if (equipment['Phone model'] != metadata['Phone model'] ||
            equipment['Audio pack identifier'] !=
                metadata['Audio pack identifier']) {
          setState(
            () => _audioError = 'This calibration uses a different phone or tone pack. Use the original setup or start a new run.',
          );
          return;
        }
        final restored = await showDialog<bool>(
          context: context,
          builder: (_) => CalibrationRestoreDialog(run: _run!),
        );
        if (!mounted || restored != true || !_startingPlay || !_foreground) {
          return;
        }
        _requiresRestore = false;
      }
      await _session.play(_index);
    } catch (_) {
      if (mounted) {
        setState(
          () => _audioError = 'Could not check the recorded setup. Try again.',
        );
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

  Future<void> _next() async {
    if (_busy || !_played || _session.error != null) return;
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
      if (!_played || _session.error != null) return;
      await _session.validateSetup();
      if (!mounted || !_foreground || !_played) return;
      final updated = CalibrationRun.fromJson(_run!.toJson())
        ..record(_index, value);
      await CalibrationStorage.save(updated);
      if (!mounted) return;
      setState(() {
        _run = updated;
        if (updated.nextIndex == updated.totalCount) _saved = updated;
        _index = updated.nextIndex;
        _value.clear();
        _readingError = null;
        _played = false;
        _error = null;
      });
      if (_index < updated.totalCount && _index % updated.layout.perEar != 0) {
        await _play();
      }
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
      builder: (_) => CalibrationReadingsSheet(
        run: _run!,
        currentIndex: _index,
        references: _references,
      ),
    );
    if (selected != null && mounted) {
      setState(() {
        _index = selected;
        _readingError = null;
        _value.text = '${_run!.readings[selected]}';
        _played = false;
        _audioError = null;
        _error = null;
      });
    }
  }

  Future<void> _import() async {
    if (_busy || _loadFailed) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await _stop();
      final run = await CalibrationImport.pick();
      if (run == null || !mounted) return;
      final name = await showDialog<String>(
        context: context,
        builder: (_) => CalibrationImportDialog(
          run: run,
          replacing: _run != null || _saved != null,
        ),
      );
      if (name == null || !mounted) return;
      final imported = run.withName(name);
      await CalibrationStorage.replace(imported);
      if (!mounted) return;
      setState(() {
        _run = _saved = imported;
        _requiresRestore = true;
        _index = imported.nextIndex;
        _value.clear();
        _played = false;
        _session.error = _audioError = _readingError = null;
        _session.mediaVolume = imported.mediaVolume;
        _session.headphones = imported.equipment['Headphones and connection'];
      });
      _scrollToTop();
    } catch (error) {
      if (mounted) {
        setState(
          () => _error = errorMessage(
            error,
            fallback:
                'Could not import this workbook. Check the file and retry.',
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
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
        icon: startNew
            ? Icons.add_circle_outline_rounded
            : Icons.exit_to_app_rounded,
        title: startNew ? 'Start a new run?' : 'Leave this run?',
        subtitle: 'Only one calibration is saved. Save & exit keeps the readings recorded so far. Discard drops draft changes and keeps the last saved calibration.',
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
      if (choice == 'save') {
        await CalibrationStorage.replace(_run!);
        _saved = _run;
      } else {
        await CalibrationStorage.clearDraft();
      }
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
    final previousNumber =
        int.tryParse((_saved?.name ?? '').replaceFirst('Calibration ', '')) ??
        0;
    final suggestedName = 'Calibration ${previousNumber + 1}';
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
    if (!_foreground) _startingPlay = false;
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
                : 'Headphones',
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
                _played = false;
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
        if (_saved != null) ...[
          Text(
            'Saving a new calibration will replace the one saved on this device.',
            style: theme.textTheme.bodyMedium,
          ),
          const SizedBox(height: 12),
        ],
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
          decoration: InputDecoration(labelText: 'Name', errorText: _nameError),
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
                placeholderTitle: 'Check frequency',
                showLeadingIcon: false,
                sheetTitle: 'Check Frequency',
                itemsHeader: 'CALIBRATION FREQUENCIES',
                enabled: !_busy && !_playing,
                onChanged: (f) {
                  if (f == null) return;
                  setState(() {
                    _checkFrequency = f;
                    _played = false;
                  });
                },
              ),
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
                  _startingPlay
                      ? 'Preparing tone...'
                      : _playing
                      ? 'Playing tone check...'
                      : _toneChecked
                      ? 'Ready to calibrate.'
                      : 'Both ears',
                  key: ValueKey('$_startingPlay:$_playing:$_toneChecked'),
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
                playing: _playing || _startingPlay,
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
                                ? 'Phone media volume unavailable'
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
                                    _played = false;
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
        enabled: _canStartCalibration,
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
    final layout = _run!.layout;
    final phaseAccent = clinical.standardMode;
    final phaseContainer = clinical.standardModeContainer;
    final onPhaseContainer = clinical.onStandardModeContainer;
    final isEditingExisting = !complete && _run!.readings.containsKey(_index);
    const testBadgeLabel = 'Pure tone';

    return [
      if (_run!.name.isNotEmpty) ...[
        Text(
          _run!.name,
          style: theme.textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 8),
      ],
      CalibrationProgressCard(run: _run!, currentIndex: _index),
      const SizedBox(height: 14),
      if (!complete) ...[
        AccentCard(
          accentGradient: clinical.brandGradient,
          padding: const EdgeInsets.all(18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Flexible(
                    child: StatusTag(
                      label: testBadgeLabel,
                      icon: Icons.graphic_eq_rounded,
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
                      'Step ${_index + 1} / ${_run!.totalCount}',
                      style: theme.textTheme.labelMedium?.copyWith(
                        color: scheme.onSurfaceVariant,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 12),
              Text(
                '${layout.ear(_index)} earphone · ${layout.frequency(_index)} Hz',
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
                      ? 'Playing Tone...'
                      : _played
                      ? 'Ready to record.'
                      : _busy
                      ? 'Preparing...'
                      : 'Ready',
                  key: ValueKey('${_playing || _startingPlay}:$_played'),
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
                enabled: _played && !_busy && _session.error == null,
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
                  suffixText: 'dB SPL',
                  errorText: _readingError,
                  errorMaxLines: 3,
                  prefixIcon: Icon(Icons.speed_rounded, color: phaseAccent),
                ),
              ),
              if (_references case final references?)
                ValueListenableBuilder<TextEditingValue>(
                  valueListenable: _value,
                  builder: (_, input, _) {
                    final level = references.fromSpl(
                      double.tryParse(input.text.trim()) ?? double.nan,
                      layout.frequency(_index),
                      layout.ear(_index),
                    );
                    if (level == null) return const SizedBox.shrink();
                    return Padding(
                      padding: const EdgeInsets.only(top: 8),
                      child: Text(
                        'Preliminary estimate · ${level.toStringAsFixed(2)} dB HL',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: scheme.primary,
                        ),
                      ),
                    );
                  },
                )
              else
                const Text('Reference values unavailable. Check Formulas.'),
              const SizedBox(height: 14),
              GradientActionButton(
                enabled: !_busy && _played && _session.error == null,
                label: isEditingExisting ? 'Save correction' : 'Save and next',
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
                    child: Text(
                      'All ${_run!.totalCount} Readings Recorded',
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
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
                    if (_loadFailed)
                      OutlinedButton(
                        onPressed: _load,
                        child: const Text('Retry loading'),
                      )
                    else if (_run == null)
                      ..._buildSetupBody(context, theme, scheme, clinical)
                    else
                      ..._buildRunBody(
                        context,
                        theme,
                        scheme,
                        clinical,
                        complete,
                      ),
                    if (!_loadFailed && (_run != null || _setupStep == 0)) ...[
                      const SizedBox(height: 10),
                      SizedBox(
                        width: double.infinity,
                        child: OutlinedButton.icon(
                          onPressed: _busy ? null : _import,
                          icon: const Icon(Icons.upload_file_rounded),
                          label: const Text('Import Excel'),
                        ),
                      ),
                    ],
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
