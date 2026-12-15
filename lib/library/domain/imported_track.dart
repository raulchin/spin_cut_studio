import 'dart:io';

import '../../audio_engine/audio_engine.dart';
import '../../audio_engine/track_player.dart';

class ImportedTrack {
  const ImportedTrack({
    required this.name,
    required this.info,
    required this.player,
    required this.directory,
    required this.usesPlaybackCopy,
    this.source,
  });

  final String name;
  final AudioInfo info;
  final TrackPlayer player;
  final Directory directory;
  final bool usesPlaybackCopy;
  final File? source;

  Duration get playbackDuration {
    final duration = player.duration;
    return duration != null && duration > Duration.zero
        ? duration
        : info.duration;
  }

  Future<void> close() async {
    try {
      await player.close();
    } finally {
      if (await directory.exists()) await directory.delete(recursive: true);
    }
  }
}
