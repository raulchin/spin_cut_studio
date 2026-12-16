import '../../audio_engine/audio_engine.dart';

class SavedProject {
  const SavedProject({
    required this.id,
    required this.name,
    required this.range,
    required this.position,
    required this.recentAt,
    this.splits = const [],
    this.rendered,
  });

  final String id;
  final String name;
  final AudioRange range;
  final Duration position;
  final DateTime recentAt;
  final List<Duration> splits;
  final String? rendered;

  SavedProject withActivity(
    DateTime at, {
    AudioRange? range,
    Duration? position,
    List<Duration>? splits,
    String? rendered,
    bool clearRendered = false,
  }) => SavedProject(
    id: id,
    name: name,
    range: range ?? this.range,
    position: position ?? this.position,
    recentAt: at,
    splits: splits ?? this.splits,
    rendered: clearRendered ? null : rendered ?? this.rendered,
  );
}

typedef RecentProject = ({SavedProject project, bool available});
typedef ProjectListing = ({List<RecentProject> projects, int unreadable});
