import 'dart:async';

import 'package:flutter/material.dart';
import 'package:mobile_hearing_app/pages/setup/session_return_check_page.dart';
import 'package:mobile_hearing_app/services/assessment_session.dart';
import 'package:mobile_hearing_app/services/audio/device_audio.dart';

class SessionLifecycleGuard extends StatefulWidget {
  const SessionLifecycleGuard({
    super.key,
    required this.navigatorKey,
    required this.child,
    this.now,
  });
  final GlobalKey<NavigatorState> navigatorKey;
  final Widget child;
  final DateTime Function()? now;
  @override
  State<SessionLifecycleGuard> createState() => _SessionLifecycleGuardState();
}

class _SessionLifecycleGuardState extends State<SessionLifecycleGuard>
    with WidgetsBindingObserver {
  DateTime? _backgroundAt;
  bool _checking = false;
  DateTime _now() => widget.now?.call() ?? DateTime.now();
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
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
      _backgroundAt ??= _now();
    } else if (state == AppLifecycleState.resumed) {
      final since = _backgroundAt;
      _backgroundAt = null;
      if (since != null &&
          AssessmentSession.hasSetup &&
          !AssessmentSession.simulation &&
          !AssessmentSession.labCalibrationOpen &&
          !_checking) {
        AssessmentSession.returnCheckRequired = true;
        _checking = true;
        final checkNoise =
            _now().difference(since) >= const Duration(minutes: 1);
        WidgetsBinding.instance.addPostFrameCallback((_) async {
          if (!mounted) return;
          if (!checkNoise) {
            try {
              final outputs = await DeviceAudio.outputs();
              final identity = await DeviceAudio.identity(
                AssessmentSession.headphones!,
              );
              if (outputs.length == 1 &&
                  outputs.contains(AssessmentSession.headphones) &&
                  (AssessmentSession.headphoneIdentity == null ||
                      identity == AssessmentSession.headphoneIdentity)) {
                await DeviceAudio.setVolume(AssessmentSession.mediaVolume!);
                final actual = await DeviceAudio.volume();
                if ((actual - AssessmentSession.mediaVolume!).abs() <= .001) {
                  AssessmentSession.returnCheckRequired = false;
                  _checking = false;
                  return;
                }
              }
            } catch (_) {
              /* The check screen provides recovery. */
            }
          }
          if (!mounted) return;
          final navigator = widget.navigatorKey.currentState;
          if (navigator == null) {
            _checking = false;
            return;
          }
          unawaited(
            navigator
                .push(
                  MaterialPageRoute<void>(
                    builder: (_) =>
                        SessionReturnCheckPage(checkNoise: checkNoise),
                  ),
                )
                .whenComplete(() => _checking = false),
          );
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
