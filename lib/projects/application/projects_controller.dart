import 'dart:io';

import 'package:flutter/foundation.dart';

import '../../audio_engine/audio_engine.dart';
import '../../library/application/library_controller.dart';
import '../../library/application/library_importer.dart';
import '../../library/domain/imported_track.dart';
import '../data/project_store.dart';
import '../domain/saved_project.dart';

enum ProjectFailure implements Exception {
  list,
  missing,
  open,
  save,
  delete,
  noSpace,
}

class ProjectsController extends ChangeNotifier {
  ProjectsController({
    required this.store,
    required this.library,
    required this.restoreTrack,
  });

  final ProjectStore store;
  final LibraryController library;
  final Future<ImportedTrack> Function(File source, String name) restoreTrack;

  List<RecentProject> _projects = const [];
  int _unreadable = 0;
  bool _busy = false;
  bool _closed = false;
  ProjectFailure? _failure;
  ImportedTrack? _workingTrack;
  SavedProject? _workingProject;

  List<RecentProject> get projects => _projects;
  int get unreadable => _unreadable;
  bool get busy => _busy;
  ProjectFailure? get failure => _failure;

  AudioRange? selectionFor(ImportedTrack track) =>
      identical(track, _workingTrack) ? _workingProject?.range : null;

  Future<void> refresh() => _run(ProjectFailure.list, () async {
    final listing = await store.list();
    _projects = List.unmodifiable(listing.projects);
    _unreadable = listing.unreadable;
  });

  Future<bool> save(ImportedTrack track, AudioRange range) async =>
      await _run(ProjectFailure.save, () async {
        final source = track.source;
        if (source == null) throw ProjectFailure.missing;
        range.samples(track.info);
        final position = Duration(
          microseconds: track.player.position.inMicroseconds.clamp(
            0,
            track.playbackDuration.inMicroseconds,
          ),
        );
        final previous = identical(_workingTrack, track)
            ? _workingProject
            : null;
        final project = previous == null
            ? await store.create(
                name: track.name,
                source: source,
                range: range,
                position: position,
              )
            : await _update(previous, range, position);
        _workingTrack = track;
        _workingProject = project;
        _remember(project);
        return true;
      }) ??
      false;

  Future<SavedProject> _update(
    SavedProject project,
    AudioRange range,
    Duration position,
  ) async {
    final updated = project.withActivity(
      DateTime.now().toUtc(),
      range: range,
      position: position,
    );
    await store.update(updated);
    return updated;
  }

  Future<bool> open(SavedProject project) async =>
      await _run(ProjectFailure.open, () async {
        final source = await store.source(project);
        if (!await source.exists()) {
          _projects = List.unmodifiable(
            _projects.map(
              (entry) => entry.project.id == project.id
                  ? (project: project, available: false)
                  : entry,
            ),
          );
          throw ProjectFailure.missing;
        }
        if (_closed) return false;
        final opened = await library.openStoredTrack(
          () => restoreTrack(source, project.name),
          project.position,
        );
        if (!opened) {
          if (library.failure == LibraryFailure.noSpace) {
            throw ProjectFailure.noSpace;
          }
          throw ProjectFailure.open;
        }
        _workingTrack = library.track;
        _workingProject = project;
        final recent = project.withActivity(DateTime.now().toUtc());
        try {
          await store.update(recent);
          _workingProject = recent;
          _remember(recent);
        } on FileSystemException catch (error) {
          // La pista ya está abierta aunque no se pueda actualizar el orden.
          _failure = _storageFailure(error, ProjectFailure.save);
        }
        return true;
      }) ??
      false;

  Future<void> delete(SavedProject project) =>
      _run(ProjectFailure.delete, () async {
        await store.delete(project);
        _projects = List.unmodifiable(
          _projects.where((entry) => entry.project.id != project.id),
        );
        if (_workingProject?.id == project.id) {
          _workingTrack = null;
          _workingProject = null;
        }
      });

  void _remember(SavedProject project) {
    _projects = List.unmodifiable([
      (project: project, available: true),
      ..._projects.where((entry) => entry.project.id != project.id),
    ]);
  }

  Future<T?> _run<T>(
    ProjectFailure fallback,
    Future<T> Function() action,
  ) async {
    if (_closed || _busy) return null;
    _busy = true;
    _failure = null;
    notifyListeners();
    try {
      return await action();
    } on ProjectFailure catch (failure) {
      _failure = failure;
    } on FileSystemException catch (error) {
      _failure = _storageFailure(error, fallback);
    } catch (error) {
      debugPrint('Falló la operación de proyecto: $error');
      _failure = fallback;
    } finally {
      _busy = false;
      if (!_closed) notifyListeners();
    }
    return null;
  }

  ProjectFailure _storageFailure(
    FileSystemException error,
    ProjectFailure fallback,
  ) => error.osError?.errorCode == 28 ? ProjectFailure.noSpace : fallback;

  @override
  void dispose() {
    _closed = true;
    super.dispose();
  }
}
