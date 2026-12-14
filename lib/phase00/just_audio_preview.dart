import 'dart:io';

import 'package:just_audio/just_audio.dart';

import 'audio_engine.dart';

class JustAudioPreview implements AudioPreview {
  final _player = AudioPlayer();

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
  Future<void> close() => _player.dispose();
}
