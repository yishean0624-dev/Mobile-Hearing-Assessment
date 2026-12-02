import 'dart:async';

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:mobile_hearing_app/app/theme/app_theme.dart';
import 'package:mobile_hearing_app/core/assessment_session.dart';
import 'package:mobile_hearing_app/core/audio/ambient/ambient_noise_service.dart';
import 'package:mobile_hearing_app/core/audio/assessment/assessment_audio.dart';
import 'package:mobile_hearing_app/core/spl_hl/spl_test_device.dart';
import 'package:mobile_hearing_app/core/spl_hl/spl_test_session.dart';
import 'package:mobile_hearing_app/core/errors/user_message.dart';
import 'package:mobile_hearing_app/core/utils/record_time.dart';
import 'package:mobile_hearing_app/data/calibration/calibration_history_storage.dart';
import 'package:mobile_hearing_app/data/spl_hl/spl_participant_repository.dart';
import 'package:mobile_hearing_app/data/spl_hl/spl_test_storage.dart';
import 'package:mobile_hearing_app/logic/calibration/calibration_run.dart';
import 'package:mobile_hearing_app/logic/spl_hl/spl_test.dart';
import 'package:mobile_hearing_app/logic/spl_hl/spl_threshold.dart';
import 'package:mobile_hearing_app/logic/participants/participant_profile.dart';
import 'package:mobile_hearing_app/pages/developer/calibration/calibration_history_page.dart';
import 'package:mobile_hearing_app/pages/developer/spl_hl/spl_test_page.dart';
import 'package:mobile_hearing_app/widgets/developer/calibration/calibration_widgets.dart';
import 'package:mobile_hearing_app/widgets/developer/spl_hl/spl_interruption_card.dart';
import 'package:mobile_hearing_app/widgets/developer/spl_hl/spl_test_widgets.dart';
import 'package:mobile_hearing_app/widgets/setup/ambient_noise_check_panel.dart';
import 'package:mobile_hearing_app/widgets/setup/setup_progress.dart';
import 'package:mobile_hearing_app/widgets/shared/clinical_dialog.dart';
import 'package:mobile_hearing_app/widgets/shared/clinical_dropdown.dart';
import 'package:mobile_hearing_app/widgets/shared/clinical_ui_components.dart';

class SplTestSetupPage extends StatefulWidget {
  const SplTestSetupPage({
    super.key,
    this.resume,
    this.device,
    this.noiseService,
    this.practiceAudio,
  });

  final SplTest? resume;
  final SplTestDevice? device;
  final AmbientNoiseService? noiseService;
  final AssessmentAudio? practiceAudio;

  @override
  State<SplTestSetupPage> createState() => _SplTestSetupPageState();
}

class _SplTestSetupPageState extends State<SplTestSetupPage>
    with WidgetsBindingObserver {
  final _form = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _age = TextEditingController();
  final _scrollController = ScrollController();
  late final _device = widget.device ?? SplTestDevice();

  CalibrationRun? _calibration;
  SplTest? _candidate;
  List<SplTest> _history = [];
  List<ParticipantProfile> _profiles = [];
  ParticipantProfile? _selectedProfile;
  ParticipantGender? _gender;

  SplTestSession? _practice;
  Timer? _headphoneTimer;
  bool _pollingHeadphones = false;
  bool _headphonesMatched = false;
  bool _calibrationVerified = false;
  List<String> _connectedDevices = [];

  int _step = 0;
  bool _loading = true;
  bool _busy = false;
  bool _testing = false;
  bool _allowPop = false;
  bool _foreground = true;
  bool _loud = false;
  late final bool _previousLabState;

  String? _calibrationError;
  String? _profileError;
  String? _deviceError;
  String? _startError;
  DateTime? _backgroundAt;

  final ValueNotifier<int> _interruptionRevision = ValueNotifier<int>(0);
  bool _interruptionDialogOpen = false;
  BuildContext? _interruptionDialogContext;

  @override
  void initState() {
    super.initState();
    _previousLabState = AssessmentSession.labCalibrationOpen;
    AssessmentSession.labCalibrationOpen = true;
    WidgetsBinding.instance.addObserver(this);
    _load();
  }

  Future<void> _load() async {
    AssessmentSession.labCalibrationOpen = true;
    setState(() {
      _loading = true;
      _calibrationError = null;
      _profileError = null;
    });
    try {
      final history = await CalibrationHistoryStorage.load();
      final calibration =
          widget.resume?.calibration ?? history.runs[history.defaultId];
      if (calibration == null) {
        throw const UserMessage(
          'No default calibration is set. Select one in Calibration history before starting.',
        );
      }
      if (widget.resume != null &&
          widget.resume!.mappingVersion != SplLevelMap.version) {
        throw const UserMessage(
          'This saved test uses another SPL mapping. View its results and start a new test.',
        );
      }
      try {
        SplLevelMap.validate(calibration);
      } catch (_) {
        throw const UserMessage(
          'This calibration needs complete, increasing measured SPL readings with at least 10 dB of usable range per ear and frequency. Set a suitable default in Calibration history.',
        );
      }
      final tests = await SplTestStorage.load();
      List<ParticipantProfile> profiles = [];
      try {
        final prefs = await SharedPreferences.getInstance();
        profiles = await SplParticipantRepository(prefs).load();
      } catch (_) {
        // Saved profile list failure should not block entering a participant.
      }
      if (!mounted) return;
      ParticipantProfile? resumeProfile = widget.resume?.participant;
      if (resumeProfile == null && widget.resume != null) {
        resumeProfile = profiles
            .where((p) => p.id == widget.resume!.participantId)
            .firstOrNull;
      }
      setState(() {
        _calibration = CalibrationRun.fromJson(calibration.toJson());
        _history = tests;
        _profiles = profiles;
        if (widget.resume != null) {
          _selectedProfile = resumeProfile;
        }
      });
    } catch (e) {
      if (mounted) {
        setState(() {
          _calibration = null;
          _calibrationError = errorMessage(
            e,
            fallback:
                'Calibration or test history could not load. Retry before starting.',
          );
        });
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _startHeadphonePolling() {
    _stopHeadphonePolling();
    _pollHeadphones();
    _headphoneTimer = Timer.periodic(
      const Duration(milliseconds: 300),
      (_) => _pollHeadphones(),
    );
  }

  void _stopHeadphonePolling() {
    _headphoneTimer?.cancel();
    _headphoneTimer = null;
  }

  Future<void> _pollHeadphones() async {
    if (!mounted ||
        !_foreground ||
        _step != 2 ||
        _busy ||
        _pollingHeadphones ||
        _calibration == null ||
        _candidate == null) {
      return;
    }
    _pollingHeadphones = true;
    try {
      String? verifyError;
      var verified = true;
      try {
        await _device.verifyCalibration(_calibration!);
      } catch (e) {
        verified = false;
        verifyError = errorMessage(
          e,
          fallback:
              'This device or audio pack does not match the default calibration.',
        );
      }
      final issue = await _device.check(_candidate!, checkVolume: false);
      final matched = issue == SplDeviceIssue.none;
      List<String> outputs;
      try {
        outputs = (await _device.connectedOutputs()).toSet().toList();
      } catch (_) {
        outputs = matched
            ? [_calibration!.equipment['Headphones and connection']!]
            : [];
      }
      if (!mounted || _step != 2) return;
      setState(() {
        _calibrationVerified = verified;
        _headphonesMatched = matched;
        _connectedDevices = outputs;
        if (verifyError != null) {
          _deviceError = verifyError;
        } else if (matched) {
          _deviceError = null;
        }
      });
    } catch (_) {
      if (mounted && _step == 2) {
        setState(() {
          _headphonesMatched = false;
          _deviceError =
              'Unable to check connected headphones. Check the connection and retry.';
        });
      }
    } finally {
      _pollingHeadphones = false;
    }
  }

  void _changed() {
    if (!mounted) return;
    setState(() {});
    _syncInterruptionDialog();
  }

  bool get _shouldShowInterruptionDialog =>
      _step == 3 &&
      _practice != null &&
      !_testing &&
      (_practice!.issue == SplDeviceIssue.volume ||
          _practice!.issue == SplDeviceIssue.headphones ||
          _practice!.issue == SplDeviceIssue.unavailable);

  void _syncInterruptionDialog() {
    if (!mounted) return;
    if (_shouldShowInterruptionDialog) {
      if (_interruptionDialogOpen) {
        _interruptionRevision.value++;
        return;
      }
      _interruptionDialogOpen = true;
      unawaited(
        showDialog<void>(
          context: context,
          barrierDismissible: false,
          builder: (dialogContext) {
            _interruptionDialogContext = dialogContext;
            return PopScope(
              canPop: false,
              child: ValueListenableBuilder<int>(
                valueListenable: _interruptionRevision,
                builder: (_, _, _) {
                  final session = _practice;
                  if (session == null) return const SizedBox.shrink();
                  return Dialog(
                    backgroundColor: Colors.transparent,
                    elevation: 0,
                    insetPadding: const EdgeInsets.symmetric(
                      horizontal: 24,
                      vertical: 24,
                    ),
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 400),
                      child: SplInterruptionCard(
                        issue: session.issue,
                        targetVolume: session.test.calibration.mediaVolume,
                        recordedHeadphones:
                            session.test.calibration
                                .equipment['Headphones and connection'] ??
                            'Recorded headphones',
                        restoringVolume: session.busy,
                        currentVolume: session.currentVolume,
                        volumeRestoreError: session.volumeRestoreError,
                        isSetupCheck: true,
                        exitLabel: 'Back to headphones',
                        onRestoreOrResume: () async {
                          if (session.issue == SplDeviceIssue.volume) {
                            final restored = await session.restoreVolume();
                            if (restored && mounted) {
                              _closeInterruptionDialog();
                            }
                          } else if (session.issue == SplDeviceIssue.none) {
                            _closeInterruptionDialog();
                          }
                        },
                        onExit: () {
                          _closeInterruptionDialog();
                          _back();
                        },
                      ),
                    ),
                  );
                },
              ),
            );
          },
        ).whenComplete(() {
          _interruptionDialogOpen = false;
          _interruptionDialogContext = null;
        }),
      );
    } else if (_interruptionDialogOpen) {
      _interruptionRevision.value++;
      if (_practice?.issue == SplDeviceIssue.none) {
        _closeInterruptionDialog();
      }
    }
  }

  void _closeInterruptionDialog() {
    final dialogContext = _interruptionDialogContext;
    if (dialogContext != null && dialogContext.mounted) {
      Navigator.of(dialogContext).pop();
    }
    _interruptionDialogOpen = false;
    _interruptionDialogContext = null;
  }

  void _scrollToTop() {
    if (_scrollController.hasClients) {
      _scrollController.jumpTo(0);
    }
  }

  void _clearPractice() {
    _closeInterruptionDialog();
    _practice?.removeListener(_changed);
    _practice?.dispose();
    _practice = null;
  }

  Future<void> _next() async {
    if (_busy || _loading) return;
    if (_step == 0) {
      if (_calibration == null) return;
      setState(() => _profileError = null);

      if (widget.resume != null) {
        _candidate = widget.resume;
        setState(() {
          _loud = false;
          _step = 1;
        });
        _scrollToTop();
        return;
      }

      ParticipantProfile participant;
      if (_selectedProfile != null) {
        participant = _selectedProfile!;
      } else {
        final invalid = _form.currentState!.validateGranularly();
        if (invalid.isNotEmpty) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (mounted) {
              Scrollable.ensureVisible(
                invalid.first.context,
                duration: const Duration(milliseconds: 200),
                alignment: 0.3,
              );
            }
          });
          return;
        }
        if (_gender == null) return;
        setState(() => _busy = true);
        try {
          final now = DateTime.now().toUtc();
          participant = ParticipantProfile(
            id: ParticipantProfile.newId(),
            name: _name.text,
            gender: _gender!,
            age: int.parse(_age.text),
            createdAt: now,
            updatedAt: now,
          );
          final prefs = await SharedPreferences.getInstance();
          final repo = SplParticipantRepository(prefs);
          await repo.save(participant);
          final updatedProfiles = await repo.load();
          if (!mounted) return;
          setState(() {
            _profiles = updatedProfiles;
            _selectedProfile = participant;
          });
        } catch (_) {
          if (mounted) {
            setState(
              () => _profileError = 'Unable to save participant profile. Retry.',
            );
          }
          return;
        } finally {
          if (mounted) setState(() => _busy = false);
        }
      }

      final seed = SplTest(
        participantId: participant.id,
        participant: participant,
        calibration: _calibration!,
      );
      final prior =
          _history
              .where(
                (t) =>
                    !t.complete &&
                    t.participantId.toLowerCase() ==
                        seed.participantId.toLowerCase() &&
                    t.configurationId == seed.configurationId,
              )
              .toList()
            ..sort((a, b) => b.id.compareTo(a.id));
      _candidate = prior.firstOrNull ?? seed;
      setState(() {
        _loud = false;
        _step = 1;
      });
      _scrollToTop();
    } else if (_step == 2) {
      setState(() {
        _busy = true;
        _deviceError = null;
      });
      try {
        await _device.verifyCalibration(_calibration!);
        if (await _device.check(_candidate!, checkVolume: false) !=
            SplDeviceIssue.none) {
          throw const UserMessage(
            'Connect the headphones recorded in this calibration, then retry.',
          );
        }
        final identity = await _device.identity(_calibration!);
        final json = _candidate!.toJson();
        json['headphoneIdentity'] = _candidate!.headphoneIdentity ?? identity;
        _candidate = SplTest.fromJson(json);
        await _device.restoreVolume(_candidate!);
        if (!mounted) return;
        _stopHeadphonePolling();
        _clearPractice();
        _practice = SplTestSession(
          test: _candidate!,
          practice: true,
          device: _device,
          audio: widget.practiceAudio,
        )..addListener(_changed);
        setState(() => _step = 3);
        _scrollToTop();
      } catch (e) {
        if (mounted) {
          setState(
            () => _deviceError = errorMessage(
              e,
              fallback:
                  'Headphones or volume could not be checked. Reconnect and retry.',
            ),
          );
        }
      } finally {
        if (mounted) setState(() => _busy = false);
      }
    }
  }

  Future<void> _start() async {
    if (_busy || _practice?.practiceReady != true || _practice!.playing) return;
    setState(() {
      _busy = true;
      _startError = null;
    });
    try {
      final issue = await _device.check(_candidate!);
      if (issue != SplDeviceIssue.none) {
        _practice!.practiceReady = false;
        _practice!.issue = issue;
        if (issue == SplDeviceIssue.volume) {
          _practice!.currentVolume = await _device.currentVolume();
        }
        _syncInterruptionDialog();
        throw const UserMessage(
          'Headphones or volume changed. Restore the recorded setup and repeat the sound check.',
        );
      }
      await SplTestStorage.save(_candidate!);
      if (!mounted) return;
      _clearPractice();
      _testing = true;
      await Navigator.push(
        context,
        MaterialPageRoute<void>(
          builder: (_) =>
              SplTestPage(test: _candidate!, device: widget.device),
        ),
      );
      if (mounted) {
        setState(() => _allowPop = true);
        Navigator.pop(context);
      }
    } catch (e) {
      if (mounted) {
        _testing = false;
        if (_practice == null && _candidate != null) {
          _practice = SplTestSession(
            test: _candidate!,
            practice: true,
            device: _device,
            audio: widget.practiceAudio,
          )..addListener(_changed);
        }
        setState(
          () => _startError = errorMessage(
            e,
            fallback: 'The test could not be saved or opened. Retry.',
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _back() {
    if (_busy) return;
    if (_step > 0) {
      _clearPractice();
      _stopHeadphonePolling();
      final nextStep = _step - 1;
      setState(() {
        _step = nextStep;
        _loud = false;
        _deviceError = null;
        _startError = null;
      });
      _scrollToTop();
      if (nextStep == 2) {
        _startHeadphonePolling();
      }
    } else {
      setState(() => _allowPop = true);
      Navigator.pop(context);
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (_testing) return;
    if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.hidden) {
      _foreground = false;
      _backgroundAt ??= DateTime.now();
      _practice?.setForeground(false);
    } else if (state == AppLifecycleState.resumed) {
      _foreground = true;
      final since = _backgroundAt;
      _backgroundAt = null;
      _practice?.setForeground(true);
      if (since != null &&
          DateTime.now().difference(since) >= const Duration(minutes: 1) &&
          _step > 1) {
        _clearPractice();
        _stopHeadphonePolling();
        setState(() {
          _loud = false;
          _step = 1;
        });
      } else if (since != null && _practice != null) {
        unawaited(_practice!.restoreVolume());
      } else if (_step == 2) {
        _pollHeadphones();
      }
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _stopHeadphonePolling();
    _clearPractice();
    _interruptionRevision.dispose();
    _scrollController.dispose();
    _name.dispose();
    _age.dispose();
    AssessmentSession.labCalibrationOpen = _previousLabState;
    super.dispose();
  }

  void _showCalibrationInfo() {
    final cal = _calibration;
    if (cal == null) return;
    final calName = cal.name.isEmpty ? 'Default calibration' : cal.name;
    final phone = cal.equipment['Phone model'] ?? 'Phone not recorded';
    final headphones =
        cal.equipment['Headphones and connection'] ?? 'Headphones not recorded';
    final audioPack = cal.equipment['Audio pack identifier'] ?? 'Not recorded';
    final measuringEquipment =
        (cal.equipment['Measuring equipment'] ?? '').trim();

    showDialog<void>(
      context: context,
      builder: (dialogContext) => ClinicalDialog(
        icon: Icons.tune_rounded,
        showCloseButton: true,
        title: calName,
        subtitle: 'Active lab calibration for this SPL–HL test',
        content: ClinicalDialogInfoCard(
          rows: [
            ClinicalDialogInfoRow(
              label: 'Fixed volume',
              value: splFormatVolumePercent(cal.mediaVolume),
              highlight: true,
            ),
            ClinicalDialogInfoRow(
              label: 'Tone readings',
              value: '${cal.readings.length}/${cal.totalCount}',
            ),
            ClinicalDialogInfoRow(label: 'Phone model', value: phone),
            ClinicalDialogInfoRow(label: 'Headphones', value: headphones),
            ClinicalDialogInfoRow(
              label: 'Recorded',
              value: recordTime(cal.createdAt),
            ),
            if (measuringEquipment.isNotEmpty)
              ClinicalDialogInfoRow(
                label: 'Equipment',
                value: measuringEquipment,
              ),
            ClinicalDialogInfoRow(label: 'Audio pack', value: audioPack),
          ],
        ),
        actions: [
          ClinicalDialogButton.primary(
            context: dialogContext,
            label: 'Close',
            onPressed: () => Navigator.pop(dialogContext),
          ),
        ],
      ),
    );
  }

  Widget _buildStep1Participant(
    ThemeData theme,
    ColorScheme scheme,
    ClinicalPalette clinical,
  ) {
    final isResuming = widget.resume != null;
    final readOnly = isResuming || _selectedProfile != null;
    final displayProfile = _selectedProfile;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (isResuming) ...[
          AccentCard(
            accentGradient: clinical.brandGradient,
            padding: const EdgeInsets.all(18),
            child: Row(
              children: [
                Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    color: clinical.standardModeContainer,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: clinical.standardMode.withValues(alpha: 0.16),
                    ),
                  ),
                  child: Icon(
                    Icons.person_outline_rounded,
                    color: clinical.standardMode,
                    size: 24,
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Resuming saved test',
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w800,
                          letterSpacing: -0.2,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Complete the setup checks to resume from the next unfinished frequency.',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: scheme.onSurfaceVariant,
                          height: 1.38,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 22),
        ],

        if (!isResuming) ...[
          SectionHeader(
            title: 'PROFILE SELECTION',
            accentColor: clinical.standardMode,
          ),
          const SizedBox(height: 10),
          AccentCard(
            padding: const EdgeInsets.all(16),
            child: ClinicalDropdown<ParticipantProfile>(
              enableSearch: true,
              items: _profiles,
              selected: _selectedProfile,
              itemEquals: (a, b) => a.id == b.id,
              titleBuilder: (p) => p.name,
              subtitleBuilder: (p) => '${p.age} yrs · ${p.gender.label}',
              searchTokensBuilder: (p) =>
                  '${p.name} ${p.age} ${p.gender.label}',
              leadingBuilder: (context, p, isSelected) => Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: clinical.standardModeContainer,
                  shape: BoxShape.circle,
                ),
                alignment: Alignment.center,
                child: Text(
                  InitialsAvatar.initialsFor(p.name),
                  style: theme.textTheme.labelLarge?.copyWith(
                    color: clinical.onStandardModeContainer,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              placeholderTitle: 'Create new participant',
              placeholderSubtitle: _profiles.isEmpty
                  ? 'Enter new participant details below'
                  : 'Tap to search ${_profiles.length} saved profiles',
              placeholderIcon: Icons.person_add_alt_1_rounded,
              sheetTitle: 'Select Participant',
              searchHint: 'Search by name, age, or gender...',
              itemsHeader: 'SAVED PARTICIPANTS',
              pinnedAction: DropdownPinnedAction(
                title: 'Create new participant',
                subtitle: 'Register a new person for this test',
                icon: Icons.person_add_alt_1_rounded,
                isSelected: _selectedProfile == null,
              ),
              allowClear: true,
              clearTooltip: 'Switch to new participant',
              enabled: !_busy,
              onChanged: (profile) =>
                  setState(() => _selectedProfile = profile),
            ),
          ),
          const SizedBox(height: 22),
        ],

        SectionHeader(
          title: readOnly ? 'SELECTED PROFILE' : 'PARTICIPANT DETAILS',
          accentColor: clinical.standardMode,
        ),
        const SizedBox(height: 10),

        if (readOnly)
          AccentCard(
            accentGradient: clinical.brandGradient,
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      width: 50,
                      height: 50,
                      decoration: BoxDecoration(
                        gradient: clinical.brandGradient,
                        shape: BoxShape.circle,
                      ),
                      alignment: Alignment.center,
                      child: Text(
                        InitialsAvatar.initialsFor(
                          displayProfile?.name ?? widget.resume!.participantId,
                        ),
                        style: theme.textTheme.titleMedium?.copyWith(
                          color: Colors.white,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            displayProfile?.name ??
                                widget.resume!.participantId,
                            maxLines: 2,
                            overflow: TextOverflow.fade,
                            style: theme.textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          if (displayProfile != null) ...[
                            const SizedBox(height: 6),
                            Wrap(
                              spacing: 8,
                              runSpacing: 4,
                              children: [
                                StatusTag(
                                  label: displayProfile.gender.label,
                                  bg: clinical.standardModeContainer,
                                  fg: clinical.onStandardModeContainer,
                                ),
                                StatusTag(
                                  label: 'Age ${displayProfile.age}',
                                  bg: scheme.secondaryContainer,
                                  fg: scheme.onSecondaryContainer,
                                ),
                              ],
                            ),
                          ],
                        ],
                      ),
                    ),
                  ],
                ),
                if (displayProfile?.createdAt != null) ...[
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    child: Divider(
                      height: 1,
                      color: scheme.outlineVariant.withValues(alpha: 0.55),
                    ),
                  ),
                  Row(
                    children: [
                      Icon(
                        Icons.calendar_today_outlined,
                        size: 15,
                        color: scheme.onSurfaceVariant,
                      ),
                      const SizedBox(width: 8),
                      Text(
                        'Registered: ${recordTime(displayProfile!.createdAt)}',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          )
        else
          AccentCard(
            padding: const EdgeInsets.all(20),
            child: Form(
              key: _form,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  TextFormField(
                    controller: _name,
                    autovalidateMode: AutovalidateMode.onUserInteraction,
                    textCapitalization: TextCapitalization.words,
                    decoration: const InputDecoration(
                      prefixIcon: Icon(Icons.badge_outlined),
                      labelText: 'Full name',
                    ),
                    validator: (v) =>
                        v == null || v.trim().isEmpty ? 'Enter a name.' : null,
                  ),
                  const SizedBox(height: 16),
                  ClinicalDropdownFormField<ParticipantGender>(
                    enableSearch: false,
                    autovalidateMode: AutovalidateMode.onUserInteraction,
                    items: ParticipantGender.values,
                    value: _gender,
                    labelText: 'Gender',
                    placeholderTitle: 'Gender',
                    placeholderIcon: Icons.wc_rounded,
                    sheetTitle: 'Select Gender',
                    titleBuilder: (g) => g.label,
                    enabled: !_busy,
                    onChanged: (v) => setState(() => _gender = v),
                    validator: (v) => v == null ? 'Select a gender.' : null,
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: _age,
                    autovalidateMode: AutovalidateMode.onUserInteraction,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                      prefixIcon: Icon(Icons.cake_outlined),
                      labelText: 'Age (years)',
                    ),
                    validator: (v) {
                      final age = int.tryParse(v ?? '');
                      return age == null || age < 0 || age > 130
                          ? 'Enter an age from 0 to 130.'
                          : null;
                    },
                  ),
                ],
              ),
            ),
          ),

        if (_profileError != null) ...[
          const SizedBox(height: 14),
          CalibrationErrorBanner(message: _profileError!),
        ],

        const SizedBox(height: 24),
        GradientActionButton(
          enabled: !_busy,
          loading: _busy,
          label: _busy ? 'Saving...' : 'Continue',
          icon: Icons.arrow_forward_rounded,
          onPressed: _next,
        ),
      ],
    );
  }

  Widget _buildStep2Noise(ClinicalPalette clinical) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionHeader(
          title: 'ROOM ACOUSTICS',
          accentColor: clinical.standardMode,
        ),
        const SizedBox(height: 10),
        AmbientNoiseCheckPanel(
          noiseService: widget.noiseService,
          completedMessage: 'Room noise checked. Preparing headphone check...',
          onLoudChanged: (loud) {
            if (mounted) setState(() => _loud = loud);
          },
          onComplete: () async {
            if (!mounted) return;
            setState(() {
              _loud = false;
              _step = 2;
            });
            _scrollToTop();
            _startHeadphonePolling();
          },
        ),
      ],
    );
  }

  Widget _buildStep3Headphones(
    ThemeData theme,
    ColorScheme scheme,
    ClinicalPalette clinical,
  ) {
    final recorded =
        _calibration!.equipment['Headphones and connection'] ??
        'Recorded headphones';
    final ready = _headphonesMatched && _calibrationVerified;
    final hasOtherDevices = !_headphonesMatched && _connectedDevices.isNotEmpty;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionHeader(
          title: 'DEVICE CONNECTION',
          accentColor: clinical.standardMode,
        ),
        const SizedBox(height: 10),
        AccentCard(
          accentGradient: ready ? clinical.brandGradient : null,
          padding: const EdgeInsets.all(22),
          child: Column(
            children: [
              StatusTag(
                label: ready
                    ? 'AUDIO OUTPUT READY'
                    : !_calibrationVerified && _deviceError != null
                    ? 'CALIBRATION MISMATCH'
                    : hasOtherDevices
                    ? 'CONNECT RECORDED HEADPHONES'
                    : 'WAITING FOR HEADPHONES',
                icon: ready
                    ? Icons.check_circle_rounded
                    : Icons.sync_rounded,
                bg: ready
                    ? clinical.standardModeContainer
                    : hasOtherDevices
                    ? scheme.errorContainer
                    : scheme.surfaceContainerLow,
                fg: ready
                    ? clinical.onStandardModeContainer
                    : hasOtherDevices
                    ? scheme.onErrorContainer
                    : scheme.onSurfaceVariant,
              ),
              const SizedBox(height: 18),
              AnimatedContainer(
                duration: const Duration(milliseconds: 250),
                width: 92,
                height: 92,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: ready
                      ? clinical.standardModeContainer
                      : scheme.surfaceContainerLow,
                  border: Border.all(
                    color: ready
                        ? clinical.standardMode.withValues(alpha: 0.2)
                        : scheme.outlineVariant.withValues(alpha: 0.6),
                  ),
                ),
                child: Icon(
                  ready
                      ? Icons.headphones_rounded
                      : Icons.headphones_outlined,
                  size: 44,
                  color: ready
                      ? clinical.standardMode
                      : scheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 16),
              Text(
                ready
                    ? 'Headphones connected'
                    : hasOtherDevices
                    ? 'Connect recorded headphones'
                    : 'Connect your headphones',
                textAlign: TextAlign.center,
                style: theme.textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.3,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'Use the same physical headphones and fitting used in the lab calibration. Put them on before continuing.',
                textAlign: TextAlign.center,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: scheme.onSurfaceVariant,
                  height: 1.4,
                ),
              ),
              const SizedBox(height: 16),

              // Recorded target box
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 11,
                ),
                decoration: BoxDecoration(
                  color: ready
                      ? clinical.standardModeContainer.withValues(alpha: 0.65)
                      : scheme.surfaceContainerLow,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: ready
                        ? clinical.standardMode.withValues(alpha: 0.22)
                        : scheme.outlineVariant.withValues(alpha: 0.6),
                  ),
                ),
                child: Row(
                  children: [
                    Icon(
                      ready
                          ? Icons.check_circle_rounded
                          : Icons.headphones_rounded,
                      size: 20,
                      color: ready
                          ? clinical.standardMode
                          : scheme.onSurfaceVariant,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Recorded calibration headphones',
                            style: theme.textTheme.labelSmall?.copyWith(
                              color: ready
                                  ? clinical.onStandardModeContainer
                                  : scheme.onSurfaceVariant,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            recorded,
                            style: theme.textTheme.titleSmall?.copyWith(
                              fontWeight: FontWeight.w700,
                              color: ready
                                  ? clinical.onStandardModeContainer
                                  : scheme.onSurface,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),

              if (hasOtherDevices) ...[
                const SizedBox(height: 10),
                for (final device in _connectedDevices)
                  Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child: Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 9,
                      ),
                      decoration: BoxDecoration(
                        color: scheme.errorContainer.withValues(alpha: 0.45),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            Icons.info_outline_rounded,
                            size: 16,
                            color: scheme.error,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              'Connected: $device',
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: scheme.onErrorContainer,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 14),
        SplInfoNote(
          message:
              'The next step locks phone media volume to ${splFormatVolumePercent(_calibration!.mediaVolume)}.',
        ),
        if (_deviceError != null) ...[
          const SizedBox(height: 14),
          CalibrationErrorBanner(message: _deviceError!),
        ],
        const SizedBox(height: 24),
        GradientActionButton(
          enabled: !_busy && ready,
          loading: _busy,
          label: _busy ? 'Checking...' : 'I am wearing them — Continue',
          icon: Icons.arrow_forward_rounded,
          onPressed: _next,
        ),
      ],
    );
  }

  Widget _buildStep4SoundCheck(
    ThemeData theme,
    ColorScheme scheme,
    ClinicalPalette clinical,
  ) {
    final session = _practice!;
    final isPlaying = session.playing;
    final canPlay =
        !session.busy &&
        !session.playing &&
        session.issue == SplDeviceIssue.none;

    final statusLabel = isPlaying
        ? 'Playing'
        : session.practiceReady
        ? 'Ready'
        : '${SplTestSession.soundCheckFrequency} Hz';

    final listeningPrompt = isPlaying
        ? 'Playing Tone...'
        : session.practiceReady
        ? 'Sample finished. Tap Start Test when you are ready.'
        : 'Tap Play sample to test if you can hear the tone in both ears.';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionHeader(
          title: 'SOUND CHECK',
          accentColor: scheme.secondary,
        ),
        const SizedBox(height: 10),
        AccentCard(
          accentGradient: clinical.brandGradient,
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'Sample Sound Check',
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  StatusTag(
                    label: statusLabel,
                    bg: isPlaying
                        ? scheme.secondaryContainer
                        : session.practiceReady
                        ? clinical.standardModeContainer
                        : scheme.surfaceContainerLow,
                    fg: isPlaying
                        ? scheme.onSecondaryContainer
                        : session.practiceReady
                        ? clinical.onStandardModeContainer
                        : scheme.onSurfaceVariant,
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Text(
                'Play the sample tone to confirm you can hear sound through both ears before starting the test.',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: scheme.onSurfaceVariant,
                  height: 1.4,
                ),
              ),
              const SizedBox(height: 18),

              Center(
                child: TonePlaybackEmblem(
                  playing: isPlaying,
                  highlighted: session.practiceReady,
                  size: 132,
                ),
              ),
              const SizedBox(height: 10),
              AnimatedSwitcher(
                duration: const Duration(milliseconds: 220),
                switchInCurve: Curves.easeOutCubic,
                switchOutCurve: Curves.easeInCubic,
                child: Text(
                  listeningPrompt,
                  key: ValueKey(listeningPrompt),
                  textAlign: TextAlign.center,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: isPlaying || session.practiceReady
                        ? scheme.onSurface
                        : scheme.onSurfaceVariant,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              const SizedBox(height: 16),

              TonePlaybackButton(
                playing: isPlaying,
                enabled: canPlay,
                playLabel: 'Play sample',
                stopLabel: 'Stop audio',
                onPlay: session.play,
                onStop: session.stop,
              ),

              if (session.error != null &&
                  session.issue == SplDeviceIssue.none) ...[
                const SizedBox(height: 12),
                CalibrationErrorBanner(message: session.error!),
              ],
            ],
          ),
        ),

        if (_startError != null) ...[
          const SizedBox(height: 14),
          CalibrationErrorBanner(message: _startError!),
        ],

        const SizedBox(height: 24),
        GradientActionButton(
          enabled: !_busy && !isPlaying && session.practiceReady,
          loading: _busy,
          label: 'Start Test',
          icon: Icons.arrow_forward_rounded,
          onPressed: _start,
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final clinical =
        theme.extension<ClinicalPalette>() ?? ClinicalPalette.light;
    const labels = [
      'Participant Selection',
      'Noise Check',
      'Headphones Connection',
      'Sound Check',
    ];

    return PopScope(
      canPop: _allowPop,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _back();
      },
      child: SplPage(
        title: 'SPL–HL Test Setup',
        onBack: _back,
        scrollController: _scrollController,
        actions: [
          if (_calibration != null && !_loading)
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: IconButton(
                tooltip: 'Calibration info',
                onPressed: _showCalibrationInfo,
                icon: Icon(
                  Icons.info_outline_rounded,
                  color: scheme.onSurfaceVariant,
                ),
              ),
            ),
        ],
        backgroundColor: _step == 1 && _loud
            ? scheme.errorContainer.withValues(alpha: 0.32)
            : scheme.surface,
        children: [
          SetupProgress(
            step: _step + 1,
            label: labels[_step],
          ),
          const SizedBox(height: 16),
          if (_loading) ...[
            ClipRRect(
              borderRadius: BorderRadius.circular(4),
              child: const LinearProgressIndicator(),
            ),
            const SizedBox(height: 16),
          ],
          if (_calibrationError != null) ...[
            AccentCard(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  CalibrationErrorBanner(message: _calibrationError!),
                  const SizedBox(height: 16),
                  OutlinedButton.icon(
                    onPressed: _loading ? null : _load,
                    icon: const Icon(Icons.refresh_rounded, size: 18),
                    label: const Text('Retry loading'),
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size.fromHeight(46),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                  GradientActionButton(
                    enabled: !_loading,
                    label: 'Open Calibration History',
                    icon: Icons.history_rounded,
                    onPressed: () async {
                      await Navigator.push(
                        context,
                        MaterialPageRoute<void>(
                          builder: (_) => const CalibrationHistoryPage(),
                        ),
                      );
                      if (mounted) await _load();
                    },
                  ),
                ],
              ),
            ),
          ],
          if (_calibration != null && !_loading) ...[
            if (_step == 0) _buildStep1Participant(theme, scheme, clinical),
            if (_step == 1) _buildStep2Noise(clinical),
            if (_step == 2) _buildStep3Headphones(theme, scheme, clinical),
            if (_step == 3 && _practice != null)
              _buildStep4SoundCheck(theme, scheme, clinical),
          ],
        ],
      ),
    );
  }
}
