import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:mobile_hearing_app/core/audio/assessment/assessment_audio.dart';
import 'package:mobile_hearing_app/core/spl_hl/spl_test_device.dart';
import 'package:mobile_hearing_app/core/errors/user_message.dart';
import 'package:mobile_hearing_app/data/spl_hl/spl_test_storage.dart';
import 'package:mobile_hearing_app/logic/spl_hl/spl_test.dart';
import 'package:mobile_hearing_app/logic/spl_hl/spl_threshold.dart';

/// Owns one-shot presentations. Practice has no save path. Only a completed
/// frequency's final threshold/boundary is persisted; active ascents are memory
/// only and restart if the test is reopened. No automatic or interrupted reply.
class SplTestSession extends ChangeNotifier {
  SplTestSession({
    required SplTest test,
    this.practice = false,
    AssessmentAudio? audio,
    SplTestDevice? device,
    Future<void> Function(SplTest)? save,
  }) : test = SplTest.fromJson(test.toJson()),
       _audio = AssessmentAudioSession(audio ?? AudioPlayersAssessmentAudio()),
       _device = device ?? SplTestDevice(),
       _save = save ?? SplTestStorage.save {
    if (test.mappingVersion != SplLevelMap.version) {
      throw const UserMessage(
        'This saved test uses an unsupported SPL mapping. View its saved results and start a new test.',
      );
    }
    _series();
    _completion = _audio.audio.toneCompleted.listen((_) {
      if (_closed || !playing) return;
      playing = false;
      if (practice) {
        _notify();
        return;
      }
      canRespond = true;
      waiting = true;
      _gap?.cancel();
      if (_gapDone != null && !_gapDone!.isCompleted) _gapDone!.complete();
      _gapDone = Completer<void>();
      _gap = Timer(
        Duration(milliseconds: 1000 + math.Random().nextInt(2001)),
        () {
          waiting = false;
          if (!_gapDone!.isCompleted) _gapDone!.complete();
          _notify();
        },
      );
      _notify();
    });
    _monitor = Timer.periodic(
      const Duration(milliseconds: 300),
      (_) => _inspect(),
    );
  }
  static const soundCheckFrequency = 1000;
  static const soundCheckTargetSpl = 50.0;

  final SplTest test;
  final bool practice;
  final AssessmentAudioSession _audio;
  final SplTestDevice _device;
  final Future<void> Function(SplTest) _save;
  late final StreamSubscription<void> _completion;
  Timer? _monitor, _gap;
  Completer<void>? _gapDone;
  bool _closed = false,
      _foreground = true,
      _inspecting = false,
      _verified = false;
  int _request = 0;
  bool busy = false, playing = false, canRespond = false, waiting = false;
  bool unsaved = false, practiceReady = false;
  bool interruptedByDevice = false;
  String? error, practiceMessage, volumeRestoreError;
  double? currentVolume;
  SplDeviceIssue issue = SplDeviceIssue.none;
  SplLevelMap? mapping;
  SplStaircase? staircase;
  SplPoint? _point;
  double _practiceLevel = 0;
  SplPoint? get point => _point;
  bool get finished => test.complete;
  double get level => practice ? _practiceLevel : staircase!.level;
  void _notify() {
    if (!_closed) notifyListeners();
  }

  void _series() {
    _point = test.next;
    if (finished) {
      mapping = null;
      staircase = null;
      return;
    }
    mapping = SplLevelMap(test.calibration, point!.ear, point!.frequency);
    staircase = SplStaircase(
      minimum: mapping!.minimum,
      maximum: mapping!.maximum,
    );
    _practiceLevel = staircase!.minimum;
  }

  Future<bool> _check() async {
    final nextIssue = await _device.check(test);
    issue = nextIssue;
    if (nextIssue == SplDeviceIssue.volume) {
      currentVolume = await _device.currentVolume();
    } else if (nextIssue == SplDeviceIssue.none) {
      currentVolume = null;
      volumeRestoreError = null;
    }
    if (nextIssue != SplDeviceIssue.none) {
      error = SplTestDevice.message(nextIssue);
      practiceReady = false;
      return false;
    }
    return true;
  }

  Future<void> _inspect() async {
    if (_closed || _inspecting || !_foreground || busy || finished || unsaved) {
      return;
    }
    _inspecting = true;
    try {
      final previousIssue = issue;
      final previousVolume = currentVolume;
      final ok = await _check();
      if (_closed || !_foreground) return;
      if (!ok) {
        final wasActive = playing || canRespond || practiceReady;
        if (wasActive) interruptedByDevice = true;
        if (playing || canRespond || practiceReady) {
          await stop();
        }
        final volumeMoved =
            issue == SplDeviceIssue.volume &&
            currentVolume != previousVolume;
        if (issue != previousIssue || volumeMoved || wasActive) {
          _notify();
        }
      } else if (previousIssue != SplDeviceIssue.none) {
        if (error == SplTestDevice.message(previousIssue)) {
          error = null;
        }
        _notify();
      }
    } catch (_) {
      final wasActive = playing || canRespond || practiceReady;
      if (wasActive) interruptedByDevice = true;
      issue = SplDeviceIssue.unavailable;
      error = SplTestDevice.message(issue);
      practiceReady = false;
      if (wasActive) await stop();
      _notify();
    } finally {
      _inspecting = false;
    }
  }

  double _soundCheckGain() {
    final leftMap = SplLevelMap(test.calibration, 'Left', soundCheckFrequency);
    final rightMap = SplLevelMap(
      test.calibration,
      'Right',
      soundCheckFrequency,
    );
    final leftSpl = soundCheckTargetSpl.clamp(leftMap.minimum, leftMap.maximum);
    final rightSpl = soundCheckTargetSpl.clamp(
      rightMap.minimum,
      rightMap.maximum,
    );
    return math.min(leftMap.gain(leftSpl), rightMap.gain(rightSpl));
  }

  Future<void> play() async {
    if (_closed ||
        !_foreground ||
        busy ||
        playing ||
        waiting ||
        unsaved ||
        finished) {
      return;
    }
    final request = ++_request;
    busy = true;
    canRespond = false;
    practiceReady = false;
    error = null;
    _notify();
    try {
      if (!_verified) {
        await _device.verifyCalibration(test.calibration);
        _verified = true;
      }
      if (!await _check() || _closed || !_foreground || request != _request) {
        return;
      }
      final file = practice
          ? 'tone_$soundCheckFrequency.wav'
          : 'tone_${point!.frequency}.wav';
      final gain = practice ? _soundCheckGain() : mapping!.gain(level);
      final double balance = practice ? 0.0 : (point!.ear == 'Left' ? -1 : 1);
      final ok = await _audio.run((current) async {
        await _audio.audio.stop();
        if (current() && request == _request && _foreground && !_closed) {
          playing = true;
          await _audio.audio.playTone(
            file,
            gain,
            balance,
            isCurrent: current,
          );
        }
      });
      if (!ok || request != _request) {
        playing = false;
        canRespond = false;
      } else if (practice &&
          _foreground &&
          !_closed &&
          issue == SplDeviceIssue.none) {
        practiceReady = true;
      }
    } catch (e) {
      playing = false;
      canRespond = false;
      error = errorMessage(
        e,
        fallback: 'The tone could not play. Check the headphones and retry.',
      );
    } finally {
      busy = false;
      _notify();
    }
  }

  Future<void> stop() async {
    ++_request;
    playing = false;
    canRespond = false;
    // Manual Stop keeps a started check valid. Interruptions clear it first.
    _notify();
    try {
      await _audio.stop();
    } catch (_) {
      practiceReady = false;
      error = 'Audio could not stop. Leave the test and check the device.';
    }
    _notify();
  }

  void adjustPractice(double change) {
    if (!practice || busy || playing || finished) return;
    _practiceLevel = (_practiceLevel + change).clamp(
      staircase!.minimum,
      staircase!.maximum,
    );
    canRespond = false;
    practiceReady = false;
    practiceMessage = null;
    _notify();
  }

  Future<void> respond(bool heard) async {
    if (_closed ||
        !_foreground ||
        busy ||
        playing ||
        !canRespond ||
        unsaved ||
        finished) {
      return;
    }
    final request = _request;
    busy = true;
    canRespond = false;
    _notify();
    try {
      if (!await _check() || request != _request || !_foreground || _closed) {
        return;
      }
      if (practice) {
        practiceReady = heard;
        practiceMessage = heard
            ? 'Practice complete. Start when you are ready.'
            : 'Ask the researcher to adjust the sample level, then try again.';
      } else {
        final current = point!;
        staircase!.respond(heard);
        if (staircase!.outcome != null) {
          test.readings[current.key] = SplReading(
            point: current,
            spl: staircase!.level,
            outcome: staircase!.outcome!,
          );
          if (test.complete) {
            test.completedAt = DateTime.now().toUtc().toIso8601String();
          }
          unsaved = true;
          // Saving failure keeps the finished series and blocks further audio.
          await _persist();
          _series();
        }
      }
    } catch (e) {
      error = errorMessage(
        e,
        fallback: unsaved
            ? 'The result could not be saved. Retry saving before continuing.'
            : 'The device could not be checked. Reconnect the headphones and replay.',
      );
    } finally {
      busy = false;
      _notify();
    }
  }

  Future<void> _persist() async {
    await _save(test);
    unsaved = false;
  }

  Future<void> retrySave() async {
    if (!unsaved || busy) return;
    busy = true;
    error = null;
    _notify();
    try {
      await _persist();
      _series();
    } catch (_) {
      error = 'The result could not be saved. Keep this screen open and retry.';
    } finally {
      busy = false;
      _notify();
    }
  }

  Future<bool> restoreVolume() async {
    if (playing || busy) return false;
    busy = true;
    error = null;
    volumeRestoreError = null;
    _notify();
    try {
      await _device.restoreVolume(test);
      issue = SplDeviceIssue.none;
      currentVolume = null;
      volumeRestoreError = null;
      interruptedByDevice = false;
      return true;
    } catch (e) {
      currentVolume = await _device.currentVolume();
      final msg = errorMessage(
        e,
        fallback:
            'Unable to restore the original media volume. Check the device and try again.',
      );
      error = msg;
      volumeRestoreError = msg;
      return false;
    } finally {
      busy = false;
      _notify();
    }
  }

  Future<void> restoreAndReplay({bool replay = true}) async {
    final shouldReplay = replay;
    if (await restoreVolume() && shouldReplay) {
      if (waiting) await _gapDone?.future;
      await play();
    }
  }

  void setForeground(bool foreground) {
    _foreground = foreground;
    if (!foreground) {
      practiceReady = false;
      unawaited(stop());
    }
  }

  @override
  void dispose() {
    _closed = true;
    ++_request;
    _monitor?.cancel();
    _gap?.cancel();
    if (_gapDone != null && !_gapDone!.isCompleted) _gapDone!.complete();
    unawaited(_completion.cancel());
    unawaited(_audio.close().catchError((Object _) {}));
    super.dispose();
  }
}
