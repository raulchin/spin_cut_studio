import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';

import '../../audio_engine/audio_engine.dart';
import '../domain/saved_project.dart';

class ProjectStore {
  const ProjectStore({this.supportDirectory = getApplicationSupportDirectory});

  final Future<Directory> Function() supportDirectory;
  static final _idPattern = RegExp(r'^project-[a-zA-Z0-9-]+$');
  static final _extensionPattern = RegExp(r'\.[a-zA-Z0-9]{1,8}$');
  static const _manifest = 'project.json';
  static final _renderPattern = RegExp(r'^edit-[a-zA-Z0-9-]+$');
  static const _metadataLimit = 32 * 1024;

  Future<Directory> _root() async {
    final directory = await supportDirectory();
    return Directory('${directory.path}/projects').create(recursive: true);
  }

  Future<ProjectListing> list() async {
    final root = await _root();
    final projects = <RecentProject>[];
    var unreadable = 0;
    await for (final entry in root.list(followLinks: false)) {
      if (entry is! Directory) continue;
      final id = entry.uri.pathSegments
          .where((segment) => segment.isNotEmpty)
          .last;
      if (!_idPattern.hasMatch(id)) continue;
      try {
        final project = await _read(entry, id);
        projects.add((
          project: project,
          available:
              await _audio(entry, project.name).exists() &&
              await _workingAudio(entry, project).exists(),
        ));
      } on Exception {
        // Se conservan los datos ilegibles o de una versión más reciente.
        unreadable++;
      }
    }
    projects.sort((a, b) {
      final recency = b.project.recentAt.compareTo(a.project.recentAt);
      return recency != 0 ? recency : a.project.id.compareTo(b.project.id);
    });
    return (projects: projects, unreadable: unreadable);
  }

  Future<SavedProject> create({
    required String name,
    required File source,
    required AudioRange range,
    required Duration position,
    File? editedSource,
    List<Duration> splits = const [],
  }) async {
    final root = await _root();
    final draft = await root.createTemp('.draft-');
    final suffix = draft.uri.pathSegments
        .where((segment) => segment.isNotEmpty)
        .last
        .substring(7);
    var project = SavedProject(
      id: 'project-${DateTime.now().microsecondsSinceEpoch}-$suffix',
      name: name,
      range: range,
      position: position,
      recentAt: DateTime.now().toUtc(),
      splits: splits,
    );
    try {
      await source.copy(_audio(draft, name).path);
      if (editedSource != null) {
        project = project.withActivity(
          project.recentAt,
          rendered: await _copyEdit(draft, editedSource),
        );
      }
      await _write(draft, project);
      // Solo se hace visible el proyecto cuando ya existen audio y metadatos.
      await draft.rename(_directory(root, project.id).path);
      return project;
    } catch (_) {
      await _discard(draft);
      rethrow;
    }
  }

  Future<SavedProject> update(
    SavedProject project, {
    File? editedSource,
    bool clearEdited = false,
  }) async {
    if (editedSource != null && clearEdited) {
      throw const FormatException(
        'No se puede sustituir y retirar la misma edición.',
      );
    }
    final directory = _directory(await _root(), project.id);
    _workingAudio(directory, project);
    final previous = project.rendered;
    final rendered = editedSource == null
        ? null
        : await _copyEdit(directory, editedSource);
    final next = project.withActivity(
      project.recentAt,
      rendered: rendered,
      clearRendered: clearEdited,
    );
    try {
      await _write(directory, next);
    } catch (_) {
      if (rendered != null) {
        await _discard(Directory('${directory.path}/$rendered'));
      }
      rethrow;
    }
    if (previous != null && previous != next.rendered) {
      await _discard(Directory('${directory.path}/$previous'));
    }
    return next;
  }

  Future<File> source(SavedProject project) async =>
      _workingAudio(_directory(await _root(), project.id), project);

  File _workingAudio(Directory directory, SavedProject project) {
    final render = project.rendered;
    if (render == null) return _audio(directory, project.name);
    if (!_renderPattern.hasMatch(render)) {
      throw const FormatException('Versión de edición inválida.');
    }
    return File('${directory.path}/$render/audio.wav');
  }

  Future<String> _copyEdit(Directory directory, File source) async {
    final render = await directory.createTemp('edit-');
    try {
      await source.copy('${render.path}/audio.wav');
      return render.uri.pathSegments.where((part) => part.isNotEmpty).last;
    } catch (_) {
      await _discard(render);
      rethrow;
    }
  }

  Future<void> delete(SavedProject project) async {
    final root = await _root();
    final directory = _directory(root, project.id);
    final removed = await directory.rename(
      '${root.path}/.deleted-${project.id}',
    );
    await _discard(removed);
  }

  Directory _directory(Directory root, String id) {
    if (!_idPattern.hasMatch(id)) {
      throw const FormatException('Identificador de proyecto inválido.');
    }
    return Directory('${root.path}/$id');
  }

  File _audio(Directory directory, String name) => File(
    '${directory.path}/audio${_extensionPattern.firstMatch(name)?.group(0) ?? ''}',
  );

  Future<SavedProject> _read(Directory directory, String id) async {
    final file = File('${directory.path}/$_manifest');
    if (await file.length() > _metadataLimit) {
      throw const FormatException('Metadatos de proyecto demasiado grandes.');
    }
    final data = jsonDecode(await file.readAsString());
    if (data
        case {
          'version': int schema,
          'name': String name,
          'startUs': int start,
          'endUs': int end,
          'positionUs': int position,
          'recentAt': String recent,
        }
        when (schema == 1 || schema == 2) &&
            name.isNotEmpty &&
            start >= 0 &&
            end > start &&
            position >= 0) {
      final (splits, rendered) = schema == 1
          ? (const <Duration>[], null)
          : _readEdit(data);
      return SavedProject(
        id: id,
        name: name,
        range: AudioRange(
          Duration(microseconds: start),
          Duration(microseconds: end),
        ),
        position: Duration(microseconds: position),
        recentAt: DateTime.parse(recent).toUtc(),
        splits: splits,
        rendered: rendered,
      );
    }
    throw const FormatException('Metadatos de proyecto no compatibles.');
  }

  (List<Duration>, String?) _readEdit(Map data) {
    final values = data['splitsUs'];
    final rendered = data['rendered'];
    if (values is! List ||
        values.length > 100 ||
        (rendered != null &&
            (rendered is! String || !_renderPattern.hasMatch(rendered)))) {
      throw const FormatException('Metadatos de edición no compatibles.');
    }
    var previous = 0;
    final splits = <Duration>[];
    for (final value in values) {
      if (value is! int || value <= previous) {
        throw const FormatException('Divisiones del proyecto no válidas.');
      }
      splits.add(Duration(microseconds: value));
      previous = value;
    }
    return (List.unmodifiable(splits), rendered as String?);
  }

  Future<void> _write(Directory directory, SavedProject project) async {
    final draft = await directory.createTemp('.metadata-');
    try {
      final file = File('${draft.path}/$_manifest');
      await file.writeAsString(
        jsonEncode({
          'version': project.rendered != null || project.splits.isNotEmpty
              ? 2
              : 1,
          'name': project.name,
          'startUs': project.range.start.inMicroseconds,
          'endUs': project.range.end.inMicroseconds,
          'positionUs': project.position.inMicroseconds,
          'recentAt': project.recentAt.toUtc().toIso8601String(),
          if (project.rendered != null || project.splits.isNotEmpty) ...{
            'rendered': project.rendered,
            'splitsUs': project.splits
                .map((part) => part.inMicroseconds)
                .toList(),
          },
        }),
        flush: true,
      );
      await file.rename('${directory.path}/$_manifest');
    } finally {
      await _discard(draft);
    }
  }

  Future<void> _discard(Directory directory) async {
    try {
      await directory.delete(recursive: true);
    } on FileSystemException catch (error) {
      debugPrint('No se pudo limpiar el directorio de proyecto: $error');
    }
  }
}
