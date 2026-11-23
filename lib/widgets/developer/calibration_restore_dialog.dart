import 'dart:async';

import 'package:flutter/material.dart';
import 'package:mobile_hearing_app/app/theme/app_theme.dart';
import 'package:mobile_hearing_app/core/audio/device_audio.dart';
import 'package:mobile_hearing_app/logic/calibration/calibration_run.dart';
import 'package:mobile_hearing_app/widgets/developer/calibration_widgets.dart';
import 'package:mobile_hearing_app/widgets/developer/developer_settings_widgets.dart';

/// Checks restoration conditions together; never records a measurement.
class CalibrationRestoreDialog extends StatefulWidget {
  const CalibrationRestoreDialog({super.key, required this.run});
  final CalibrationRun run;

  @override
  State<CalibrationRestoreDialog> createState() =>
      _CalibrationRestoreDialogState();
}

class _CalibrationRestoreDialogState extends State<CalibrationRestoreDialog> {
  Timer? _timer;
  bool _busy = false, _headphonesMatch = false, _volumeMatches = false;
  double? _volume;
  String? _error;

  @override
  void initState() {
    super.initState();
    _check();
    _timer = Timer.periodic(const Duration(milliseconds: 500), (_) => _check());
  }

  Future<void> _check({bool restore = false, bool confirm = false}) async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      final outputs = await DeviceAudio.outputs();
      final connected = await DeviceAudio.connected();
      final matches =
          connected &&
          outputs.contains(widget.run.equipment['Headphones and connection']);
      if (restore && matches) {
        await DeviceAudio.setVolume(widget.run.mediaVolume);
      }
      final volume = await DeviceAudio.volume();
      if (!mounted) return;
      final volumeMatches = (volume - widget.run.mediaVolume).abs() < .001;
      setState(() {
        _headphonesMatch = matches;
        _volumeMatches = volumeMatches;
        _volume = volume;
        _error = null;
      });
      if (confirm && matches && volumeMatches) Navigator.pop(context, true);
    } catch (_) {
      if (mounted) {
        setState(
          () => _error =
              'Unable to check headphones or volume. Check the connection and retry.',
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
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
    final recordedHeadphones =
        widget.run.equipment['Headphones and connection'] ??
        'Headphones not recorded';
    final recordedVolume = (widget.run.mediaVolume * 100).toStringAsFixed(1);
    final currentVolume = _volume == null
        ? 'Checking...'
        : '${(_volume! * 100).toStringAsFixed(1)}%';

    return AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
      title: Row(
        children: [
          DeveloperIconBadge(
            icon: Icons.restore_rounded,
            iconColor: clinical.standardMode,
            backgroundColor: clinical.standardModeContainer,
            size: 38,
          ),
          const SizedBox(width: 12),
          const Expanded(
            child: Text(
              'Restore this run?',
              style: TextStyle(fontWeight: FontWeight.w800),
            ),
          ),
        ],
      ),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(
              padding: const EdgeInsets.all(11),
              decoration: BoxDecoration(
                color: clinical.simulationBanner,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: clinical.onSimulationBanner.withValues(alpha: 0.25),
                ),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(
                    Icons.warning_amber_rounded,
                    size: 18,
                    color: clinical.onSimulationBanner,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'This replaces the current draft. Save it to history first if you need it.',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: clinical.onSimulationBanner,
                        fontWeight: FontWeight.w600,
                        height: 1.35,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            _RestoreCheckTile(
              matched: _headphonesMatch,
              icon: Icons.headphones_rounded,
              title: 'Recorded headphones',
              detail: recordedHeadphones,
              status: _headphonesMatch
                  ? 'Headphones connected'
                  : 'Connect the recorded headphones to continue.',
            ),
            const SizedBox(height: 10),
            _RestoreCheckTile(
              matched: _volumeMatches,
              icon: Icons.volume_up_rounded,
              title: 'Media volume',
              detail:
                  'Recorded: $recordedVolume% · Current: $currentVolume',
              status: _volumeMatches
                  ? 'Volume matches recorded setting'
                  : 'Restore phone media volume to match this run.',
              action: !_volumeMatches
                  ? Align(
                      alignment: Alignment.centerLeft,
                      child: TextButton(
                        onPressed: _busy || !_headphonesMatch
                            ? null
                            : () => _check(restore: true),
                        style: TextButton.styleFrom(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 4,
                          ),
                          visualDensity: VisualDensity.compact,
                        ),
                        child: const Text('Restore volume'),
                      ),
                    )
                  : null,
            ),
            const SizedBox(height: 12),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(
                  Icons.info_outline_rounded,
                  size: 15,
                  color: scheme.onSurfaceVariant,
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    'A matching name cannot prove physical identity or the media route. Use the original physical headphones.',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: scheme.onSurfaceVariant,
                      height: 1.35,
                    ),
                  ),
                ),
              ],
            ),
            if (_error != null) ...[
              const SizedBox(height: 12),
              CalibrationErrorBanner(message: _error!),
            ],
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context, false),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: _busy || !_headphonesMatch || !_volumeMatches
              ? null
              : () => _check(confirm: true),
          child: const Text('Restore'),
        ),
      ],
    );
  }
}

class _RestoreCheckTile extends StatelessWidget {
  const _RestoreCheckTile({
    required this.matched,
    required this.icon,
    required this.title,
    required this.detail,
    required this.status,
    this.action,
  });

  final bool matched;
  final IconData icon;
  final String title;
  final String detail;
  final String status;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final clinical =
        theme.extension<ClinicalPalette>() ?? ClinicalPalette.light;

    final borderColor = matched
        ? clinical.standardMode.withValues(alpha: 0.4)
        : scheme.outlineVariant.withValues(alpha: 0.8);
    final bgColor = matched
        ? clinical.standardModeContainer.withValues(alpha: 0.4)
        : scheme.surfaceContainerLow;

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: borderColor),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            matched ? Icons.check_circle_rounded : icon,
            size: 20,
            color: matched ? clinical.standardMode : scheme.error,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: scheme.onSurfaceVariant,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  detail,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: scheme.onSurface,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  status,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: matched ? clinical.onStandardModeContainer : scheme.error,
                    fontWeight: FontWeight.w500,
                    height: 1.3,
                  ),
                ),
                if (action != null) ...[
                  const SizedBox(height: 4),
                  action!,
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}
