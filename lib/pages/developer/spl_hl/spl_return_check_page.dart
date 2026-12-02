import 'dart:async';

import 'package:flutter/material.dart';
import 'package:mobile_hearing_app/app/theme/app_theme.dart';
import 'package:mobile_hearing_app/core/spl_hl/spl_test_device.dart';
import 'package:mobile_hearing_app/logic/spl_hl/spl_test.dart';
import 'package:mobile_hearing_app/widgets/developer/calibration/calibration_widgets.dart';
import 'package:mobile_hearing_app/widgets/developer/spl_hl/spl_test_widgets.dart';
import 'package:mobile_hearing_app/widgets/setup/ambient_noise_check_panel.dart';
import 'package:mobile_hearing_app/widgets/shared/clinical_ui_components.dart';

/// One combined return check, with automatic continuation after all checks pass.
class SplReturnCheckPage extends StatefulWidget {
  const SplReturnCheckPage({
    super.key,
    required this.test,
    required this.checkNoise,
  });

  final SplTest test;
  final bool checkNoise;

  @override
  State<SplReturnCheckPage> createState() => _SplReturnCheckPageState();
}

class _SplReturnCheckPageState extends State<SplReturnCheckPage> {
  final _device = SplTestDevice();
  Timer? _timer;
  bool _checking = false;
  bool _matched = false;
  bool _noisePassed = false;
  bool _done = false;
  bool _loud = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _noisePassed = !widget.checkNoise;
    _check();
    _timer = Timer.periodic(const Duration(milliseconds: 600), (_) => _check());
  }

  Future<void> _check() async {
    if (_checking || _done) return;
    _checking = true;
    try {
      await _device.restoreVolume(widget.test);
      final matched = await _device.check(widget.test) == SplDeviceIssue.none;
      if (!mounted) return;
      setState(() {
        _matched = matched;
        _error = null;
      });
      if (matched && _noisePassed) {
        _done = true;
        Navigator.pop(context, true);
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _matched = false;
          _error =
              'Reconnect the recorded headphones. Their recorded media volume will be restored automatically.';
        });
      }
    } finally {
      _checking = false;
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final clinical =
        theme.extension<ClinicalPalette>() ?? ClinicalPalette.light;
    final headphones =
        widget.test.calibration.equipment['Headphones and connection'] ??
        'Recorded headphones';
    final volumeLabel = splFormatVolumePercent(
      widget.test.calibration.mediaVolume,
    );

    return SplPage(
      title: 'Ready to continue?',
      backgroundColor: _loud
          ? scheme.errorContainer.withValues(alpha: 0.32)
          : scheme.surface,
      children: [
        SectionHeader(
          title: 'HEADPHONES & VOLUME',
          accentColor: _error != null ? scheme.error : clinical.standardMode,
        ),
        const SizedBox(height: 10),
        AccentCard(
          accentGradient: _matched ? clinical.brandGradient : null,
          padding: const EdgeInsets.all(18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: _matched
                          ? clinical.standardModeContainer
                          : scheme.surfaceContainerLow,
                      borderRadius: BorderRadius.circular(13),
                    ),
                    child: Icon(
                      _matched
                          ? Icons.headphones_rounded
                          : Icons.sync_rounded,
                      size: 22,
                      color: _matched
                          ? clinical.standardMode
                          : scheme.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        StatusTag(
                          label: _matched
                              ? 'AUDIO RESTORED'
                              : 'CHECKING AUDIO SETUP',
                          icon: _matched
                              ? Icons.check_circle_rounded
                              : Icons.sync_rounded,
                          bg: _matched
                              ? clinical.standardModeContainer
                              : scheme.surfaceContainerLow,
                          fg: _matched
                              ? clinical.onStandardModeContainer
                              : scheme.onSurfaceVariant,
                        ),
                        const SizedBox(height: 4),
                        Text(
                          _matched
                              ? 'Headphones and volume verified'
                              : 'Checking headphones and restoring volume...',
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  MetaTag(icon: Icons.headphones_rounded, label: headphones),
                  MetaTag(
                    icon: Icons.lock_outline_rounded,
                    label: 'Fixed $volumeLabel',
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Text(
                'Use the same physical headphones. A connected-device name cannot prove physical identity or the media route.',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: scheme.onSurfaceVariant,
                  height: 1.38,
                ),
              ),
            ],
          ),
        ),
        if (_error != null) ...[
          const SizedBox(height: 12),
          CalibrationErrorBanner(message: _error!),
        ],
        if (widget.checkNoise && !_noisePassed) ...[
          const SizedBox(height: 20),
          SectionHeader(
            title: 'ROOM NOISE CHECK',
            accentColor: clinical.standardMode,
          ),
          const SizedBox(height: 10),
          AmbientNoiseCheckPanel(
            completedMessage: 'Room noise checked. Continuing...',
            onLoudChanged: (loud) {
              if (mounted) setState(() => _loud = loud);
            },
            onComplete: () async {
              if (!mounted) return;
              setState(() {
                _loud = false;
                _noisePassed = true;
              });
              await _check();
            },
          ),
        ],
        if (_noisePassed) ...[
          const SizedBox(height: 14),
          const SplInfoNote(
            message:
                'Checks continue automatically. Any interrupted tone must be replayed.',
          ),
        ],
      ],
    );
  }
}
