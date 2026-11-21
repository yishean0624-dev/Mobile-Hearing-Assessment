import 'package:flutter/material.dart';
import 'package:mobile_hearing_app/app/theme/app_theme.dart';
import 'package:mobile_hearing_app/services/assessment_session.dart';
import 'package:mobile_hearing_app/services/audio/ambient/ambient_noise_service.dart';
import 'package:mobile_hearing_app/services/audio/device_audio.dart';
import 'package:mobile_hearing_app/widgets/setup/ambient_noise_check_panel.dart';
import 'package:mobile_hearing_app/widgets/shared/clinical_dropdown.dart';
import 'package:mobile_hearing_app/widgets/shared/clinical_ui_components.dart';

/// Combined return check on a single page:
/// - If the original headphones are connected and recorded volume is restored,
///   runs room-noise verification (when required) and automatically continues
///   without an extra confirmation tap.
/// - If the original headphones are not matched, shows a connected-headphones
///   dropdown with Refresh and a confirmation button so the user can reconnect
///   or switch headphones before continuing.
class SessionReturnCheckPage extends StatefulWidget {
  const SessionReturnCheckPage({
    super.key,
    this.checkNoise = true,
    this.noiseService,
  });

  final bool checkNoise;
  final AmbientNoiseService? noiseService;

  @override
  State<SessionReturnCheckPage> createState() => _SessionReturnCheckPageState();
}

class _SessionReturnCheckPageState extends State<SessionReturnCheckPage>
    with WidgetsBindingObserver {
  bool _ready = false;
  bool _busy = false;
  bool _needsSelection = false;
  bool _userSelected = false;
  bool _foreground = true;
  bool _loud = false;
  List<String> _devices = [];
  String? _selectedHeadphones;
  String? _error;
  String? _headphoneError;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _check();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.hidden) {
      _foreground = false;
      setState(() {
        _ready = false;
        _userSelected = false;
        _loud = false;
      });
    } else if (state == AppLifecycleState.resumed) {
      _foreground = true;
      _check();
    }
  }

  void _syncDevices(List<String> devices) {
    _devices = devices.toSet().toList();
    if (!_devices.contains(_selectedHeadphones)) {
      _selectedHeadphones = _devices.length == 1 ? _devices.first : null;
    }
  }

  Future<bool> _matchesOriginal(List<String> devices) async {
    final original = AssessmentSession.headphones;
    if (original == null || !devices.contains(original)) {
      return false;
    }
    if (!_userSelected && devices.length != 1) {
      return false;
    }
    if (AssessmentSession.headphoneIdentity == null) return true;
    final identity = await DeviceAudio.identity(original);
    return identity == AssessmentSession.headphoneIdentity;
  }

  Future<bool> _restoreRecordedVolume() async {
    final target = AssessmentSession.mediaVolume;
    if (target == null) return true;
    await DeviceAudio.setVolume(target);
    final actual = await DeviceAudio.volume();
    return (actual - target).abs() <= .001;
  }

  Future<void> _popAndContinue() async {
    if (!mounted) return;
    setState(() => AssessmentSession.returnCheckRequired = false);
    await WidgetsBinding.instance.endOfFrame;
    if (!mounted) return;
    if (Navigator.canPop(context)) Navigator.pop(context);
  }

  Future<void> _check({bool autoFinish = false}) async {
    if (_busy || !_foreground) return;
    setState(() {
      _busy = true;
      _error = null;
      _headphoneError = null;
    });
    try {
      final devices = await DeviceAudio.outputs();
      if (!mounted || !_foreground) return;
      final isSame = await _matchesOriginal(devices);
      if (!mounted || !_foreground) return;

      if (!isSame) {
        setState(() {
          _ready = false;
          _needsSelection = true;
          _loud = false;
          _syncDevices(devices);
          _error =
              'Reconnect ${AssessmentSession.headphones} or select another connected headphone below.';
        });
        return;
      }

      final volumeRestored = await _restoreRecordedVolume();
      if (!mounted || !_foreground) return;
      if (!volumeRestored) {
        setState(() {
          _ready = false;
          _needsSelection = true;
          _loud = false;
          _syncDevices(devices);
          _error =
              'Unable to restore the recorded media volume. Check the device and retry.';
        });
        return;
      }

      if (!widget.checkNoise || autoFinish) {
        await _popAndContinue();
      } else {
        setState(() {
          _ready = true;
          _needsSelection = false;
          _error = null;
          _headphoneError = null;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _ready = false;
          _needsSelection = true;
          _loud = false;
          _error =
              'Unable to check headphones or restore media volume. Check the device and retry.';
        });
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _confirmSelectedHeadphones() async {
    if (_busy || !_foreground) return;
    if (_selectedHeadphones == null) {
      setState(() {
        _headphoneError = _devices.isEmpty
            ? 'Connect headphones, then press Refresh.'
            : 'Select a connected headphone to continue.';
      });
      return;
    }

    setState(() {
      _busy = true;
      _error = null;
      _headphoneError = null;
    });
    try {
      final devices = await DeviceAudio.outputs();
      if (!mounted || !_foreground) return;
      if (!devices.contains(_selectedHeadphones)) {
        setState(() {
          _ready = false;
          _needsSelection = true;
          _syncDevices(devices);
          _headphoneError =
              'Selected headphones disconnected. Press Refresh and select a connected device.';
        });
        return;
      }

      final identity = await DeviceAudio.identity(_selectedHeadphones!);
      if (!mounted || !_foreground) return;

      final volumeRestored = await _restoreRecordedVolume();
      if (!mounted || !_foreground) return;
      if (!volumeRestored) {
        setState(() {
          _ready = false;
          _needsSelection = true;
          _syncDevices(devices);
          _error =
              'Unable to restore the recorded media volume. Check the device and retry.';
        });
        return;
      }

      AssessmentSession.headphones = _selectedHeadphones;
      AssessmentSession.headphoneIdentity = identity;
      _userSelected = true;

      if (!widget.checkNoise) {
        await _popAndContinue();
      } else {
        setState(() {
          _ready = true;
          _needsSelection = false;
          _error = null;
          _headphoneError = null;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _ready = false;
          _needsSelection = true;
          _error =
              'Unable to verify the selected headphones or restore volume. Please retry.';
        });
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final clinical =
        theme.extension<ClinicalPalette>() ?? ClinicalPalette.light;
    final headphones = AssessmentSession.headphones ?? 'Original headphones';
    final volumePct = ((AssessmentSession.mediaVolume ?? 0) * 100).round();
    final hasIssue = _needsSelection || _error != null;

    final cardGradient = hasIssue
        ? LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [scheme.error, scheme.error.withValues(alpha: 0.7)],
          )
        : _ready
        ? clinical.brandGradient
        : null;

    final badgeBg = _busy && !_needsSelection
        ? scheme.surfaceContainerLow
        : hasIssue
        ? scheme.errorContainer
        : _ready
        ? clinical.standardModeContainer
        : scheme.surfaceContainerLow;
    final badgeFg = _busy && !_needsSelection
        ? scheme.onSurfaceVariant
        : hasIssue
        ? scheme.onErrorContainer
        : _ready
        ? clinical.onStandardModeContainer
        : scheme.onSurfaceVariant;
    final heroColor = _busy && !_needsSelection
        ? scheme.onSurfaceVariant
        : hasIssue
        ? scheme.error
        : _ready
        ? clinical.standardMode
        : scheme.onSurfaceVariant;

    return PopScope(
      canPop: !AssessmentSession.returnCheckRequired,
      child: Scaffold(
        backgroundColor: scheme.surface,
        appBar: AppBar(
          automaticallyImplyLeading: false,
          title: const Text(
            'Ready to continue?',
            style: TextStyle(fontWeight: FontWeight.w700),
          ),
          backgroundColor: Colors.transparent,
          elevation: 0,
        ),
        body: AnimatedContainer(
          duration: const Duration(milliseconds: 300),
          color: _loud
              ? scheme.errorContainer.withValues(alpha: 0.32)
              : scheme.surface,
          child: SafeArea(
            child: Align(
              alignment: Alignment.topCenter,
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 480),
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      SectionHeader(
                        title: 'HEADPHONES & VOLUME',
                        accentColor: hasIssue
                            ? scheme.error
                            : clinical.standardMode,
                      ),
                      const SizedBox(height: 10),
                      AccentCard(
                        accentGradient: cardGradient,
                        padding: const EdgeInsets.all(18),
                        child: Material(
                          type: MaterialType.transparency,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Container(
                                    width: 44,
                                    height: 44,
                                    decoration: BoxDecoration(
                                      color: badgeBg,
                                      borderRadius: BorderRadius.circular(13),
                                      border: Border.all(
                                        color: heroColor.withValues(alpha: 0.2),
                                      ),
                                    ),
                                    child: Icon(
                                      _busy && !_needsSelection
                                          ? Icons.sync_rounded
                                          : _ready
                                          ? Icons.headphones_rounded
                                          : Icons.headset_off_rounded,
                                      size: 22,
                                      color: heroColor,
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        StatusTag(
                                          label: _busy && !_needsSelection
                                              ? 'CHECKING AUDIO SETUP'
                                              : _ready
                                              ? 'AUDIO RESTORED'
                                              : 'ACTION REQUIRED',
                                          icon: _busy && !_needsSelection
                                              ? Icons.sync_rounded
                                              : _ready
                                              ? Icons.check_circle_rounded
                                              : Icons.headset_off_rounded,
                                          bg: badgeBg,
                                          fg: badgeFg,
                                        ),
                                        const SizedBox(height: 5),
                                        Text(
                                          _busy && !_needsSelection
                                              ? 'Verifying audio setup'
                                              : _ready
                                              ? 'Headphones verified'
                                              : 'Confirm your headphones',
                                          style: theme.textTheme.titleMedium
                                              ?.copyWith(
                                                fontWeight: FontWeight.w800,
                                                letterSpacing: -0.2,
                                              ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  if (_needsSelection)
                                    TextButton.icon(
                                      onPressed: _busy ? null : () => _check(),
                                      style: TextButton.styleFrom(
                                        visualDensity: VisualDensity.compact,
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 8,
                                        ),
                                      ),
                                      icon: const Icon(
                                        Icons.refresh_rounded,
                                        size: 18,
                                      ),
                                      label: const Text('Refresh'),
                                    ),
                                ],
                              ),
                              const SizedBox(height: 14),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 14,
                                  vertical: 11,
                                ),
                                decoration: BoxDecoration(
                                  color: _ready
                                      ? clinical.standardModeContainer
                                            .withValues(alpha: 0.65)
                                      : scheme.surfaceContainerLow,
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(
                                    color: _ready
                                        ? clinical.standardMode.withValues(
                                            alpha: 0.22,
                                          )
                                        : scheme.outlineVariant.withValues(
                                            alpha: 0.65,
                                          ),
                                  ),
                                ),
                                child: Row(
                                  children: [
                                    Icon(
                                      _ready
                                          ? Icons.check_circle_rounded
                                          : Icons.headphones_outlined,
                                      size: 19,
                                      color: _ready
                                          ? clinical.standardMode
                                          : scheme.onSurfaceVariant,
                                    ),
                                    const SizedBox(width: 10),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          if (_needsSelection)
                                            Text(
                                              'Previous headphones',
                                              style: theme.textTheme.labelSmall
                                                  ?.copyWith(
                                                    color:
                                                        scheme.onSurfaceVariant,
                                                    fontWeight: FontWeight.w600,
                                                  ),
                                            ),
                                          Text(
                                            headphones,
                                            style: theme.textTheme.titleSmall
                                                ?.copyWith(
                                                  fontWeight: FontWeight.w700,
                                                  color: _ready
                                                      ? clinical
                                                            .onStandardModeContainer
                                                      : scheme.onSurface,
                                                ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    MetaTag(
                                      icon: Icons.volume_up_rounded,
                                      label: _ready
                                          ? '$volumePct%'
                                          : 'Target $volumePct%',
                                    ),
                                  ],
                                ),
                              ),
                              if (_busy && !_needsSelection) ...[
                                const SizedBox(height: 14),
                                ClipRRect(
                                  borderRadius: BorderRadius.circular(4),
                                  child: const LinearProgressIndicator(),
                                ),
                              ],
                              if (_needsSelection) ...[
                                const SizedBox(height: 14),
                                ClinicalDropdown<String>(
                                  key: ValueKey(
                                    '${_devices.join('|')}:$_selectedHeadphones',
                                  ),
                                  items: _devices,
                                  selected: _selectedHeadphones,
                                  titleBuilder: (device) => device,
                                  enableSearch: false,
                                  labelText: 'Connected headphones',
                                  placeholderTitle: _devices.isEmpty
                                      ? 'No headphones connected'
                                      : 'Select headphones',
                                  showLeadingIcon: false,
                                  sheetTitle: 'Select Headphones',
                                  itemsHeader: 'CONNECTED OUTPUTS',
                                  emptyMessage:
                                      'Connect headphones, then press Refresh.',
                                  enabled: !_busy && _devices.isNotEmpty,
                                  hasError: _headphoneError != null,
                                  onChanged: (device) => setState(() {
                                    _selectedHeadphones = device;
                                    _headphoneError = null;
                                  }),
                                ),
                                if (_headphoneError != null)
                                  Padding(
                                    padding: const EdgeInsets.fromLTRB(
                                      12,
                                      6,
                                      12,
                                      0,
                                    ),
                                    child: Text(
                                      _headphoneError!,
                                      style: theme.textTheme.bodySmall
                                          ?.copyWith(color: scheme.error),
                                    ),
                                  ),
                              ],
                              const SizedBox(height: 12),
                              Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Icon(
                                    Icons.info_outline_rounded,
                                    size: 16,
                                    color: scheme.onSurfaceVariant,
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Text(
                                      _needsSelection
                                          ? 'Reconnect the original headphones or choose a connected device above. Press Refresh if your headphones are not listed. Android controls the audio route.'
                                          : 'Keep the original headphones connected. Continuation starts automatically after the room noise check. Android controls the audio route.',
                                      style: theme.textTheme.bodySmall
                                          ?.copyWith(
                                            color: scheme.onSurfaceVariant,
                                            height: 1.38,
                                          ),
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ),
                      if (_error != null) ...[
                        const SizedBox(height: 12),
                        Container(
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: scheme.errorContainer.withValues(
                              alpha: 0.55,
                            ),
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(
                              color: scheme.error.withValues(alpha: 0.35),
                            ),
                          ),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Icon(
                                Icons.error_outline_rounded,
                                size: 20,
                                color: scheme.error,
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Text(
                                  _error!,
                                  style: theme.textTheme.bodySmall?.copyWith(
                                    color: scheme.onErrorContainer,
                                    fontWeight: FontWeight.w600,
                                    height: 1.35,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                      if (_needsSelection) ...[
                        const SizedBox(height: 18),
                        GradientActionButton(
                          enabled: !_busy,
                          loading: _busy,
                          label: _busy
                              ? 'Checking...'
                              : widget.checkNoise
                              ? 'Use selected headphones'
                              : 'Confirm & continue',
                          icon: Icons.arrow_forward_rounded,
                          onPressed: _confirmSelectedHeadphones,
                        ),
                      ],
                      if (widget.checkNoise && _ready) ...[
                        const SizedBox(height: 20),
                        SectionHeader(
                          title: 'ROOM NOISE CHECK',
                          accentColor: clinical.standardMode,
                        ),
                        const SizedBox(height: 10),
                        AmbientNoiseCheckPanel(
                          noiseService: widget.noiseService,
                          completionDelay: Duration.zero,
                          showGuidanceTip: false,
                          completedMessage: 'Room noise checked. Continuing...',
                          onLoudChanged: (loud) {
                            if (mounted) setState(() => _loud = loud);
                          },
                          onComplete: () => _check(autoFinish: true),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
