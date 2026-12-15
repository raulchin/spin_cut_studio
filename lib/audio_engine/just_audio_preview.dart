import 'dart:io';

import 'package:just_audio/just_audio.dart';

import 'audio_engine.dart';
import 'track_player.dart';

class JustAudioPreview implements AudioPreview, FragmentPlayer {
  final _player = AudioPlayer();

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
    await _player.setFilePath(file.path);
  }

  @override
  Future<void> select(AudioRange range) async {
    await _player.pause();
    await _player.setClip(start: range.start, end: range.end);
    await _player.seek(Duration.zero);
  }

  @override
  Future<void> setLoop(bool enabled) =>
      _player.setLoopMode(enabled ? LoopMode.one : LoopMode.off);

  @override
  Future<void> play() => _player.play();

  @override
  Future<void> pause() => _player.pause();

  @override
  Future<void> seek(Duration position) => _player.seek(position);

  @override
  Future<void> close() => _player.dispose();

  TrackPlayback _status(PlayerState state) => (
    playing:
        state.playing && state.processingState != ProcessingState.completed,
    buffering:
        state.processingState == ProcessingState.loading ||
        state.processingState == ProcessingState.buffering,
    completed: state.processingState == ProcessingState.completed,
  );
}
