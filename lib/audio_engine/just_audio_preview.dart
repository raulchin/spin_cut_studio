import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart'
    show AppLifecycleListener, AppLifecycleState, WidgetsBinding;
import 'package:just_audio/just_audio.dart';

import 'audio_engine.dart';
import 'track_player.dart';

class JustAudioPreview implements AudioPreview, FragmentPlayer {
  JustAudioPreview() {
    final binding = WidgetsBinding.instance;
    final state = binding.lifecycleState;
    _suspended =
        state == AppLifecycleState.hidden || state == AppLifecycleState.paused;
    _lifecycle = AppLifecycleListener(
      binding: binding,
      onStateChange: _onStateChange,
    );
  }

  final _player = AudioPlayer();
  late final AppLifecycleListener _lifecycle;
  late bool _suspended;
  bool _loaded = false;
  bool _closed = false;
  Future<void>? _suspension;

  @override
  Duration? get duration => _player.duration;

  @override
  Duration get position => _player.position;

  @override
  TrackPlayback get playback => _status(_player.playerState);

  @override
  Stream<TrackPlayback> get playbackChanges =>
      _player.playerStateStream.map(_status).distinct();

  @override
  Stream<Object> get errors => _player.errorStream;

  @override
  Stream<Duration> get positions => _player.positionStream;

  @override
  Future<void> load(File file) async {
    await _suspension;
    _loaded = false;
    await _player.setFilePath(file.path);
    _loaded = true;
    if (_suspended && !_closed) _suspension = _releaseDecoder();
  }

  @override
  Future<void> select(AudioRange range) async {
    await _suspension;
    await _player.pause();
    await _player.setClip(start: range.start, end: range.end);
    await _player.seek(Duration.zero);
  }

  @override
  Future<void> setLoop(bool enabled) =>
      _player.setLoopMode(enabled ? LoopMode.one : LoopMode.off);

  @override
  Future<void> play() async {
    if (_suspension case final pending?) await pending;
    if (!_suspended && !_closed) await _player.play();
  }

  @override
  Future<void> pause() => _player.pause();

  @override
  Future<void> seek(Duration position) async {
    if (_suspension case final pending?) await pending;
    await _player.seek(position);
  }

  @override
  Future<void> close() async {
    if (_closed) return;
    _closed = true;
    _lifecycle.dispose();
    await _suspension;
    await _player.dispose();
  }

  void _onStateChange(AppLifecycleState state) {
    // «inactive» también ocurre al mostrar diálogos del sistema.
    if (state == AppLifecycleState.resumed) {
      _suspended = false;
    } else if (!_suspended && state != AppLifecycleState.inactive) {
      _suspended = true;
      if (_loaded) _suspension = _releaseDecoder();
    }
  }

  Future<void> _releaseDecoder() async {
    try {
      if (_player.processingState == ProcessingState.completed) {
        await _player.pause();
      } else {
        // stop conserva la posición y cancela el reinicio por foco de audio.
        await _player.stop();
      }
    } catch (error) {
      debugPrint('No se pudo suspender la escucha: ${error.runtimeType}');
    }
  }

  TrackPlayback _status(PlayerState state) => (
    playing:
        state.playing && state.processingState != ProcessingState.completed,
    buffering:
        state.processingState == ProcessingState.loading ||
        state.processingState == ProcessingState.buffering,
    completed: state.processingState == ProcessingState.completed,
  );
}
