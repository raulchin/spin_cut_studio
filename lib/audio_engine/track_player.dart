import 'dart:io';

typedef TrackPlayback = ({bool playing, bool buffering, bool completed});

abstract interface class TrackPlayer {
  Duration? get duration;
  Duration get position;
  TrackPlayback get playback;
  Stream<Duration> get positions;
  Stream<TrackPlayback> get playbackChanges;
  Stream<Object> get errors;

  Future<void> load(File file);
  Future<void> play();
  Future<void> pause();
  Future<void> seek(Duration position);
  Future<void> close();
}

abstract interface class FragmentPlayer implements TrackPlayer {
  Future<void> setLoop(bool enabled);
}
