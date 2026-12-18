import 'dart:async';

import 'package:mobile_hearing_app/core/errors/user_message.dart';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:mobile_hearing_app/logic/calibration/calibration_run.dart';
import 'package:mobile_hearing_app/core/audio/assessment/assessment_assets.dart';
import 'package:mobile_hearing_app/core/audio/assessment/assessment_audio.dart';
import 'package:mobile_hearing_app/core/audio/device_audio.dart';

/// Owns calibration playback, connection checks and playback lifetime.
/// The page owns navigation and form inputs; this does not change assessment audio.
class CalibrationSession extends ChangeNotifier {
  CalibrationSession({AssessmentAudio? audio})
    : _audio = AssessmentAudioSession(audio ?? AudioPlayersAssessmentAudio()) {
    _completion = _audio.audio.toneCompleted.listen((_) {
      if (!_closed) {
        playing = false;
        _changed();
      }
    });
    _monitor = Timer.periodic(
      const Duration(milliseconds: 500),
      (_) => _check(),
    );
  }

  final AssessmentAudioSession _audio;
  Timer? _monitor;
  StreamSubscription<void>? _completion;
  bool _checking = false, _closed = false, _foreground = true;
  bool playing = false, played = false;
  String? error;
  double? mediaVolume;
  String? headphones;
  String? audioPackError;
  int _request = 0;

  void _changed() {
    if (!_closed) notifyListeners();
  }

  Future<double> validateSetup() async {
    if (audioPackError != null) throw UserMessage(audioPackError!);
    if (!await DeviceAudio.connected()) {
      throw const UserMessage('Connect your headphones.');
    }
    if (headphones != null &&
        !(await DeviceAudio.outputs()).contains(headphones)) {
      throw UserMessage('Reconnect $headphones before continuing.');
    }
    final volume = await DeviceAudio.volume();
    if (mediaVolume != null && (volume - mediaVolume!).abs() > 0.001) {
      throw UserMessage(
        'Phone volume changed. Restore it to ${(mediaVolume! * 100).round()}% before continuing.',
      );
    }
    return volume;
  }

  Future<void> _check() async {
    if (!playing || _checking || _closed) return;
    final request = _request;
    _checking = true;
    try {
      await validateSetup();
    } catch (e) {
      if (_closed || request != _request) return;
      played = false;
      error = errorMessage(
        e,
        fallback:
            'Headphone connection or volume could not be checked. Try again.',
      );
      await stop();
    } finally {
      _checking = false;
    }
  }

  Future<void> stop() async {
    ++_request;
    playing = false;
    _changed();
    try {
      await _audio.stop();
    } catch (_) {
      error = 'Unable to stop audio. Leave this screen and check the device.';
      _changed();
    }
  }

  Future<void> playOutputCheck(int frequency) => play(
    CalibrationLayout.current.firstIndex('Left', frequency) +
        CalibrationLayout.levels -
        1,
    bothEars: true,
  );

  Future<void> play(int index, {bool bothEars = false}) async {
    final request = ++_request;
    error = null;
    played = false;
    _changed();
    try {
      await validateSetup();
      const layout = CalibrationLayout.current;
      if (index < 0 || index >= layout.toneCount) {
        throw const UserMessage('Choose a valid tone measurement.');
      }
      final file = 'tone_${layout.frequency(index)}.wav';
      try {
        await rootBundle.load(AssessmentAssets.bundlePath(file));
      } catch (_) {
        throw const UserMessage(
          'Measurement audio is missing. Update the app and try again.',
        );
      }
      if (_closed || !_foreground || request != _request) return;
      final ok = await _audio.run((current) async {
        await _audio.audio.stop();
        if (current()) {
          await _audio.audio.playTone(
            file,
            CalibrationRun.volume(index),
            bothEars ? 0 : (layout.ear(index) == 'Left' ? -1 : 1),
            isCurrent: current,
          );
        }
      });
      if (_closed || !ok || request != _request) return;
      playing = true;
      played = true;
      _changed();
    } catch (e) {
      error = errorMessage(
        e,
        fallback: 'Measurement audio could not play. Reconnect your headphones and try again.',
      );
      _changed();
    }
  }

  void setForeground(bool foreground) {
    _foreground = foreground;
    if (!foreground) {
      played = false;
      unawaited(stop());
    }
  }

  @override
  void dispose() {
    _closed = true;
    _monitor?.cancel();
    unawaited(_completion?.cancel());
    unawaited(_audio.close());
    super.dispose();
  }
}
