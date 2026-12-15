import '../domain/imported_track.dart';

enum LibraryFailure implements Exception {
  picker,
  read,
  noSpace,
  invalidAudio,
  playback,
}

abstract interface class LibraryImporter {
  Future<ImportedTrack?> pickTrack();
}
