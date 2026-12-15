import 'dart:async';
import 'dart:io';

import 'package:spin_cut_studio/audio_engine/track_player.dart';

class FakeTrackPlayer implements TrackPlayer {
  FakeTrackPlayer({this.rejectLoad = false});

  final bool rejectLoad;
  final _positions = StreamController<Duration>.broadcast(sync: true);
  final _states = StreamController<TrackPlayback>.broadcast(sync: true);
  final _errors = StreamController<Object>.broadcast(sync: true);
  File? loaded;
  bool closed = false;

  @override
  final duration = const Duration(seconds: 10);

  @override
  Duration position = Duration.zero;

  @override
  TrackPlayback playback = (playing: false, buffering: false, completed: false);

  @override
  Stream<Duration> get positions => _positions.stream;

  @override
  Stream<TrackPlayback> get playbackChanges => _states.stream;

  @override
  Stream<Object> get errors => _errors.stream;

  @override
  Future<void> load(File file) async {
    if (rejectLoad) throw StateError('Decodificador no disponible');
    loaded = file;
  }

  @override
  Future<void> play() async => _playing(true);

  @override
  Future<void> pause() async => _playing(false);

  @override
  Future<void> seek(Duration value) async {
    position = value;
    _positions.add(value);
  }

  void _playing(bool value) {
    playback = (playing: value, buffering: false, completed: false);
    _states.add(playback);
  }

  @override
  Future<void> close() async {
    closed = true;
    await _positions.close();
    await _states.close();
    await _errors.close();
  }
}
