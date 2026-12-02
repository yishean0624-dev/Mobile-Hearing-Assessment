import 'dart:async';

import 'package:flutter/material.dart';
import 'package:mobile_hearing_app/app/theme/app_theme.dart';
import 'package:mobile_hearing_app/core/audio/assessment/assessment_audio.dart';
import 'package:mobile_hearing_app/core/spl_hl/spl_test_device.dart';
import 'package:mobile_hearing_app/core/spl_hl/spl_test_session.dart';
import 'package:mobile_hearing_app/logic/spl_hl/spl_test.dart';
import 'package:mobile_hearing_app/pages/developer/spl_hl/spl_return_check_page.dart';
import 'package:mobile_hearing_app/widgets/developer/calibration/calibration_widgets.dart';
import 'package:mobile_hearing_app/widgets/developer/spl_hl/spl_interruption_card.dart';
import 'package:mobile_hearing_app/widgets/developer/spl_hl/spl_test_widgets.dart';
import 'package:mobile_hearing_app/widgets/shared/clinical_ui_components.dart';

class SplTestPage extends StatefulWidget {
  const SplTestPage({
    super.key,
    required this.test,
    this.device,
    this.audio,
  });

  final SplTest test;
  final SplTestDevice? device;
  final AssessmentAudio? audio;

  @override
  State<SplTestPage> createState() => _SplTestPageState();
}

class _SplTestPageState extends State<SplTestPage> with WidgetsBindingObserver {
  late final _device = widget.device ?? SplTestDevice();
  late final _session = SplTestSession(
    test: widget.test,
    device: _device,
    audio: widget.audio,
  );
  DateTime? _backgroundAt;
  bool _returning = false, _needsReturn = false, _needsNoise = false;

  final ValueNotifier<int> _interruptionRevision = ValueNotifier<int>(0);
  bool _interruptionDialogOpen = false;
  BuildContext? _interruptionDialogContext;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _session.addListener(_changed);
  }

  void _changed() {
    if (!mounted) return;
    setState(() {});
    _syncInterruptionDialog();
  }

  bool get _shouldShowInterruptionDialog =>
      !_session.finished &&
      !_returning &&
      !_needsReturn &&
      (_session.issue == SplDeviceIssue.volume ||
          _session.issue == SplDeviceIssue.headphones ||
          _session.issue == SplDeviceIssue.unavailable);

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
                        issue: _session.issue,
                        targetVolume: _session.test.calibration.mediaVolume,
                        recordedHeadphones:
                            _session.test.calibration
                                .equipment['Headphones and connection'] ??
                            'Recorded headphones',
                        restoringVolume: _session.busy,
                        currentVolume: _session.currentVolume,
                        volumeRestoreError: _session.volumeRestoreError,
                        exitLabel: 'Exit test',
                        onRestoreOrResume: _handleRestoreOrResume,
                        onExit: _exitFromInterruption,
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
      if (_session.issue == SplDeviceIssue.none &&
          !_session.interruptedByDevice) {
        _closeInterruptionDialog();
      }
    }
  }

  Future<void> _handleRestoreOrResume() async {
    if (_session.issue == SplDeviceIssue.volume) {
      final wasInterrupted = _session.interruptedByDevice;
      final restored = await _session.restoreVolume();
      if (restored && mounted) {
        _closeInterruptionDialog();
        if (wasInterrupted) {
          await _session.restoreAndReplay(replay: true);
        }
      } else {
        _interruptionRevision.value++;
      }
    } else if (_session.issue == SplDeviceIssue.none) {
      final wasInterrupted = _session.interruptedByDevice;
      _session.interruptedByDevice = false;
      _closeInterruptionDialog();
      if (wasInterrupted && mounted) {
        await _session.play();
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

  void _exitFromInterruption() {
    unawaited(_session.stop());
    _closeInterruptionDialog();
    if (mounted && !_session.unsaved && Navigator.canPop(context)) {
      Navigator.pop(context);
    }
  }

  Future<void> _returnCheck() async {
    if (_returning || !mounted) return;
    _returning = true;
    _closeInterruptionDialog();
    _session.setForeground(false);
    final passed = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) =>
            SplReturnCheckPage(test: _session.test, checkNoise: _needsNoise),
      ),
    );
    if (!mounted) return;
    setState(() {
      _returning = false;
      _needsReturn = passed != true;
    });
    if (passed == true) {
      _needsNoise = false;
      _session.setForeground(true);
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.hidden) {
      _backgroundAt ??= DateTime.now();
      _session.setForeground(false);
    } else if (state == AppLifecycleState.resumed) {
      final since = _backgroundAt;
      _backgroundAt = null;
      if (since != null) {
        _needsNoise =
            DateTime.now().difference(since) >= const Duration(minutes: 1);
        _needsReturn = true;
        WidgetsBinding.instance.addPostFrameCallback((_) async {
          if (!mounted || _returning) return;
          if (!_needsNoise) {
            try {
              await _device.restoreVolume(_session.test);
              if (mounted) {
                setState(() => _needsReturn = false);
                _session.setForeground(true);
              }
              return;
            } catch (_) {
              /* Combined screen supplies recovery. */
            }
          }
          await _returnCheck();
        });
      }
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _closeInterruptionDialog();
    _interruptionRevision.dispose();
    _session.removeListener(_changed);
    _session.dispose();
    super.dispose();
  }

  Widget _buildFinishedView(
    ThemeData theme,
    ColorScheme scheme,
    ClinicalPalette clinical,
    SplTest test,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AccentCard(
          accentGradient: clinical.brandGradient,
          padding: const EdgeInsets.all(22),
          child: Column(
            children: [
              Container(
                width: 60,
                height: 60,
                decoration: BoxDecoration(
                  color: clinical.standardModeContainer,
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  Icons.check_circle_rounded,
                  size: 34,
                  color: clinical.standardMode,
                ),
              ),
              const SizedBox(height: 14),
              Text(
                _session.unsaved
                    ? 'Save the final result to finish'
                    : 'All 18 results saved',
                textAlign: TextAlign.center,
                style: theme.textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                test.participantName,
                textAlign: TextAlign.center,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: scheme.onSurfaceVariant,
                  fontWeight: FontWeight.w600,
                ),
              ),
              if (_session.error != null) ...[
                const SizedBox(height: 14),
                CalibrationErrorBanner(message: _session.error!),
              ],
              if (_session.unsaved) ...[
                const SizedBox(height: 14),
                GradientActionButton(
                  enabled: !_session.busy,
                  loading: _session.busy,
                  label: 'Retry saving result',
                  icon: Icons.save_rounded,
                  onPressed: _session.retrySave,
                ),
              ] else ...[
                const SizedBox(height: 18),
                GradientActionButton(
                  enabled: true,
                  label: 'Finish',
                  icon: Icons.check_rounded,
                  onPressed: () => Navigator.pop(context),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 20),
        SectionHeader(
          title: 'RECORDED THRESHOLDS',
          accentColor: clinical.standardMode,
        ),
        const SizedBox(height: 10),
        SplReadingsTable(test: test),
      ],
    );
  }

  Widget _buildActiveView(
    ThemeData theme,
    ColorScheme scheme,
    ClinicalPalette clinical,
    SplTest test,
    SplPoint point,
  ) {
    final leftDone = SplPoint.frequencyOrder.every(
      (f) => test.readings.containsKey('Left:$f'),
    );
    final rightDone = SplPoint.frequencyOrder.every(
      (f) => test.readings.containsKey('Right:$f'),
    );
    final isLeft = point.ear == 'Left';
    final progress = test.readings.length / 18.0;
    final progressPct = (progress * 100).round();

    final isPlaying = _session.playing;
    final isWaiting = _session.waiting && !isPlaying && !_session.canRespond;
    final canPlay =
        !_session.busy &&
        !isPlaying &&
        !_session.waiting &&
        !_session.unsaved &&
        _session.issue == SplDeviceIssue.none;
    final canRespond =
        _session.canRespond &&
        !_session.busy &&
        !isPlaying &&
        !_session.unsaved &&
        _session.issue == SplDeviceIssue.none;

    final statusLabel = isPlaying
        ? 'Playing'
        : isWaiting
        ? 'Wait'
        : '${point.frequency} Hz';

    final listeningPrompt = isPlaying
        ? 'Playing tone...'
        : canRespond
        ? 'Tone finished. Did you hear it?'
        : isWaiting
        ? 'Wait briefly before the next tone...'
        : 'Tap Play tone to present the stimulus.';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Compact participant & fixed-volume strip
        Wrap(
          spacing: 6,
          runSpacing: 6,
          children: [
            MetaTag(
              icon: Icons.person_outline_rounded,
              label: test.participantName,
            ),
            MetaTag(
              icon: Icons.lock_outline_rounded,
              label:
                  'Fixed ${splFormatVolumePercent(test.calibration.mediaVolume)}',
            ),
          ],
        ),
        const SizedBox(height: 14),

        // 2-segment Ear Stepper
        SplEarSegmentBar(
          leftActive: isLeft,
          leftCompleted: leftDone,
          rightCompleted: rightDone,
        ),
        const SizedBox(height: 12),

        // Progress bar
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'Progress · ${test.readings.length}/18 frequencies',
              style: theme.textTheme.labelSmall?.copyWith(
                color: scheme.onSurfaceVariant,
                fontWeight: FontWeight.w600,
              ),
            ),
            Text(
              '$progressPct%',
              style: theme.textTheme.labelSmall?.copyWith(
                color: clinical.standardMode,
                fontWeight: FontWeight.w800,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        GradientProgressBar(
          value: progress,
          height: 6,
          gradient: clinical.brandGradient,
        ),
        const SizedBox(height: 16),

        // Main listening & response card (matches AudiometryTestView)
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
                      '${point.ear} ear · ${point.frequency} Hz',
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  StatusTag(
                    label: statusLabel,
                    bg: isPlaying
                        ? scheme.secondaryContainer
                        : scheme.surfaceContainerLow,
                    fg: isPlaying
                        ? scheme.onSecondaryContainer
                        : scheme.onSurfaceVariant,
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  MetaTag(
                    icon: Icons.graphic_eq_rounded,
                    label: '${_session.level.toStringAsFixed(1)} dB SPL (est.)',
                  ),
                  MetaTag(
                    icon: Icons.straighten_rounded,
                    label:
                        'Range ${_session.staircase!.minimum.toStringAsFixed(0)}–${_session.staircase!.maximum.toStringAsFixed(0)} dB SPL',
                  ),
                ],
              ),
              const SizedBox(height: 14),

              Center(
                child: TonePlaybackEmblem(
                  playing: isPlaying,
                  highlighted: canRespond,
                  preparing: isWaiting,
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
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: canRespond || isPlaying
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
                playLabel: _session.waiting ? 'Wait before replay' : 'Play tone',
                stopLabel: 'Stop audio',
                onPlay: _session.play,
                onStop: _session.stop,
              ),

              Divider(
                height: 28,
                color: scheme.outlineVariant.withValues(alpha: 0.55),
              ),

              Text(
                'Can you hear the tone?',
                style: theme.textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                'Choose Yes if you heard the tone, even if it was faint.',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: scheme.onSurfaceVariant,
                  height: 1.35,
                ),
              ),
              const SizedBox(height: 14),
              SplResponseButtons(
                enabled: canRespond,
                onNo: () => _session.respond(false),
                onYes: () => _session.respond(true),
              ),

              if (_session.error != null &&
                  _session.issue == SplDeviceIssue.none) ...[
                const SizedBox(height: 14),
                CalibrationErrorBanner(message: _session.error!),
              ],

              if (_session.unsaved) ...[
                const SizedBox(height: 12),
                GradientActionButton(
                  enabled: !_session.busy,
                  loading: _session.busy,
                  label: 'Retry saving result',
                  icon: Icons.save_rounded,
                  onPressed: _session.retrySave,
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 16),
        const SplInfoNote(
          message:
              'Keep phone volume fixed during the test. Stop and tell the researcher if you feel discomfort. Completed frequencies are saved; an unfinished frequency restarts when reopened.',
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
    final test = _session.test;
    final point = _session.point;

    return PopScope(
      canPop: !_session.busy && !_session.unsaved,
      child: SplPage(
        title: 'SPL–HL Test',
        children: [
          if (_needsReturn) ...[
            AccentCard(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    'Return check required',
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Verify your headphones, fixed phone volume, and room noise before continuing.',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: scheme.onSurfaceVariant,
                      height: 1.4,
                    ),
                  ),
                  const SizedBox(height: 16),
                  GradientActionButton(
                    enabled: !_returning,
                    loading: _returning,
                    label: 'Complete return check',
                    icon: Icons.verified_user_outlined,
                    onPressed: _returnCheck,
                  ),
                ],
              ),
            ),
          ] else if (_session.finished) ...[
            _buildFinishedView(theme, scheme, clinical, test),
          ] else if (point != null) ...[
            _buildActiveView(theme, scheme, clinical, test, point),
          ],
        ],
      ),
    );
  }
}
