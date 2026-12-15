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
  static const _schemaVersion = 1;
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
          available: await _audio(entry, project.name).exists(),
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
  }) async {
    final root = await _root();
    final draft = await root.createTemp('.draft-');
    final suffix = draft.uri.pathSegments
        .where((segment) => segment.isNotEmpty)
        .last
        .substring(7);
    final project = SavedProject(
      id: 'project-${DateTime.now().microsecondsSinceEpoch}-$suffix',
      name: name,
      range: range,
      position: position,
      recentAt: DateTime.now().toUtc(),
    );
    try {
      await source.copy(_audio(draft, name).path);
      await _write(draft, project);
      // Solo se hace visible el proyecto cuando ya existen audio y metadatos.
      await draft.rename(_directory(root, project.id).path);
      return project;
    } catch (_) {
      await _discard(draft);
      rethrow;
    }
  }

  Future<void> update(SavedProject project) async {
    final directory = _directory(await _root(), project.id);
    await _write(directory, project);
  }

  Future<File> source(SavedProject project) async =>
      _audio(_directory(await _root(), project.id), project.name);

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
          'version': _schemaVersion,
          'name': String name,
          'startUs': int start,
          'endUs': int end,
          'positionUs': int position,
          'recentAt': String recent,
        }
        when name.isNotEmpty && start >= 0 && end > start && position >= 0) {
      return SavedProject(
        id: id,
        name: name,
        range: AudioRange(
          Duration(microseconds: start),
          Duration(microseconds: end),
        ),
        position: Duration(microseconds: position),
        recentAt: DateTime.parse(recent).toUtc(),
      );
    }
    throw const FormatException('Metadatos de proyecto no compatibles.');
  }

  Future<void> _write(Directory directory, SavedProject project) async {
    final draft = await directory.createTemp('.metadata-');
    try {
      final file = File('${draft.path}/$_manifest');
      await file.writeAsString(
        jsonEncode({
          'version': _schemaVersion,
          'name': project.name,
          'startUs': project.range.start.inMicroseconds,
          'endUs': project.range.end.inMicroseconds,
          'positionUs': project.position.inMicroseconds,
          'recentAt': project.recentAt.toUtc().toIso8601String(),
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
