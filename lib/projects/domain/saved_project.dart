import '../../audio_engine/audio_engine.dart';

class SavedProject {
  const SavedProject({
    required this.id,
    required this.name,
    required this.range,
    required this.position,
    required this.recentAt,
  });

  final String id;
  final String name;
  final AudioRange range;
  final Duration position;
  final DateTime recentAt;

  SavedProject withActivity(
    DateTime at, {
    AudioRange? range,
    Duration? position,
  }) => SavedProject(
    id: id,
    name: name,
    range: range ?? this.range,
    position: position ?? this.position,
    recentAt: at,
  );
}

typedef RecentProject = ({SavedProject project, bool available});
typedef ProjectListing = ({List<RecentProject> projects, int unreadable});
