import 'package:audioplayers/audioplayers.dart';
import 'package:mobile_hearing_app/core/audio/assessment/assessment_assets.dart';

abstract class AssessmentAudio {
  Stream<void> get toneCompleted;
  Future<void> initialize();
  Future<void> playTone(
    String file,
    double volume,
    double balance, {
    bool Function()? isCurrent,
  });
  Future<void> playMask(
    String file,
    double volume,
    double balance, {
    bool Function()? isCurrent,
  });
  Future<void> stop();
  Future<void> dispose();
}

class AudioPlayersAssessmentAudio implements AssessmentAudio {
  final AudioPlayer _tone = AudioPlayer();
  final AudioPlayer _mask = AudioPlayer();
  @override
  Stream<void> get toneCompleted => _tone.onPlayerComplete;

  @override
  Future<void> initialize() async {
    await _tone.setReleaseMode(ReleaseMode.stop);
    await _mask.setReleaseMode(ReleaseMode.loop);
  }

  @override
  Future<void> playTone(
    String file,
    double volume,
    double balance, {
    bool Function()? isCurrent,
  }) async {
    await _tone.setBalance(balance);
    if (isCurrent != null && !isCurrent()) return;
    await _tone.play(
      AssetSource(AssessmentAssets.playerPath(file)),
      volume: volume,
    );
  }

  @override
  Future<void> playMask(
    String file,
    double volume,
    double balance, {
    bool Function()? isCurrent,
  }) async {
    await _mask.setBalance(balance);
    if (isCurrent != null && !isCurrent()) return;
    await _mask.play(
      AssetSource(AssessmentAssets.playerPath(file)),
      volume: volume,
    );
  }

  @override
  Future<void> stop() => Future.wait([_tone.stop(), _mask.stop()]);

  @override
  Future<void> dispose() => Future.wait([_tone.dispose(), _mask.dispose()]);
}

/// A native preparation may be waiting for a route, while the queued stop
/// is itself waiting for that preparation to return.
abstract interface class CancellablePreparation {
  void cancelPreparation();
}

/// Serializes platform work so stop/dispose cannot be overtaken by an old play.
class AssessmentAudioSession {
  AssessmentAudioSession(this.audio);

  final AssessmentAudio audio;
  Future<void> _pending = Future.value();
  bool _initialized = false;
  bool _closed = false;
  int _generation = 0;

  Future<T> _enqueue<T>(Future<T> Function() action) {
    final next = _pending.then((_) => action());
    _pending = next.then<void>((_) {}, onError: (Object _, StackTrace _) {});
    return next;
  }

  Future<bool> run(Future<void> Function(bool Function() isCurrent) action) {
    final generation = ++_generation;
    bool isCurrent() => !_closed && generation == _generation;
    return _enqueue(() async {
      if (!isCurrent()) return false;
      try {
        if (!_initialized) {
          await audio.initialize();
          _initialized = true;
        }
        if (!isCurrent()) return false;
        await action(isCurrent);
        return isCurrent();
      } catch (_) {
        try {
          await audio.stop();
        } catch (_) {
          // Keep the original playback failure; the UI reports it.
        }
        if (!isCurrent()) return false;
        rethrow;
      }
    });
  }

  Future<void> stop() {
    ++_generation;
    if (audio case CancellablePreparation pending) pending.cancelPreparation();
    return _enqueue(() async {
      if (!_closed) await audio.stop();
    });
  }

  Future<void> close() {
    if (_closed) return _pending;
    _closed = true;
    ++_generation;
    if (audio case CancellablePreparation pending) pending.cancelPreparation();
    return _enqueue(() async {
      try {
        await audio.stop();
      } finally {
        await audio.dispose();
      }
    });
  }
}
