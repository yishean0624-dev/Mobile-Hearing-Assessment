import 'dart:async';

import 'package:flutter/services.dart';
import 'package:mobile_hearing_app/core/audio/assessment/assessment_assets.dart';
import 'package:mobile_hearing_app/core/audio/assessment/assessment_audio.dart';
import 'package:mobile_hearing_app/core/audio/device_audio.dart';
import 'package:mobile_hearing_app/core/errors/user_message.dart';

/// A separate session per page keeps late callbacks out of subsequent tests.
class ParticipantAudio implements AssessmentAudio, CancellablePreparation {
  ParticipantAudio(this.resolve);
  final Future<ParticipantOutput?> Function() resolve;
  static const _channel = MethodChannel('auricheck/participant_playback');
  static final _requests = <int, ParticipantAudio>{};
  static int _next = 0;
  final _session = ++_next;
  int _generation = 0;
  bool _native = false;
  bool _starting = false;

  @override
  void cancelPreparation() {
    if (!_starting) return;
    // Release a pending native prepare immediately. The serialized stop
    // still runs afterwards and reports any unresolved platform failure.
    unawaited(
      _channel
          .invokeMethod<void>('stop', {'session': _session})
          .catchError((Object _) {}),
    );
  }

  AssessmentAudio? _legacy;
  StreamSubscription<void>? _completion;
  final _events = StreamController<void>.broadcast();
  static const _routeError = UserMessage(
    'The selected headphones could not play the sound. Check the media output and try again.',
  );

  @override
  Stream<void> get toneCompleted => _events.stream;

  @override
  Future<void> initialize() async {
    _channel.setMethodCallHandler((call) async {
      final owner = _requests.remove(call.arguments);
      if (owner == null) return;
      if (call.method == 'interrupted') {
        owner._events.addError(_routeError);
      } else if (call.method == 'completed') {
        owner._events.add(null);
      }
    });
  }

  Future<void> _play(
    String file,
    double volume,
    double balance,
    bool mask,
    bool Function()? isCurrent,
  ) async {
    final generation = _generation;
    bool current() => generation == _generation && (isCurrent?.call() ?? true);
    final output = await resolve();
    if (!current()) return;
    if (output != null && (!output.canRoute || output.id == null)) {
      throw _routeError;
    }
    if (output == null) {
      // Only simulation uses the default player.
      if (_legacy == null) {
        final legacy = _legacy = AudioPlayersAssessmentAudio();
        await legacy.initialize();
        _completion = legacy.toneCompleted.listen(_events.add);
      }
      if (!current()) return;
      return (mask ? _legacy!.playMask : _legacy!.playTone)(
        file,
        volume,
        balance,
        isCurrent: current,
      );
    }
    final request = ++_next;
    _requests[request] = this;
    _native = true;
    _starting = true;
    try {
      final started = await _channel.invokeMethod<bool>('play', {
        'session': _session,
        'request': request,
        'output': output.id,
        'asset': AssessmentAssets.bundlePath(file),
        'mask': mask,
        'volume': volume,
        'balance': balance,
      });
      if (started != true && current()) throw _routeError;
    } on PlatformException {
      _requests.remove(request);
      throw _routeError;
    } finally {
      _starting = false;
    }
  }

  @override
  Future<void> playTone(
    String file,
    double volume,
    double balance, {
    bool Function()? isCurrent,
  }) => _play(file, volume, balance, false, isCurrent);

  @override
  Future<void> playMask(
    String file,
    double volume,
    double balance, {
    bool Function()? isCurrent,
  }) => _play(file, volume, balance, true, isCurrent);

  @override
  Future<void> stop() async {
    _generation++;
    _requests.removeWhere((_, owner) => owner == this);
    if (_native) {
      await _channel.invokeMethod<void>('stop', {'session': _session});
      _native = false;
    }
    await _legacy?.stop();
  }

  @override
  Future<void> dispose() async {
    await stop();
    await _completion?.cancel();
    await _legacy?.dispose();
    await _events.close();
  }
}
