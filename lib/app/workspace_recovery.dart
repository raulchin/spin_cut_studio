import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';

/// Se ejecuta antes de crear reproductores, importaciones o renders.
Future<void> recoverInterruptedWork({
  Future<Directory> Function() cacheDirectory = getTemporaryDirectory,
  Future<Directory> Function() supportDirectory =
      getApplicationSupportDirectory,
}) async {
  await Future.wait([
    _recover(cacheDirectory, _cacheJobs),
    _recover(
      () async => Directory('${(await supportDirectory()).path}/projects'),
      _projectJobs,
    ),
  ]);
}

final _cacheJobs = RegExp(
  r'^spincut-(?:track|wave|cut|edit|tempo|export|recovery)-[A-Za-z0-9]{6}$',
);
final _projectJobs = RegExp(
  r'^(?:(?:\.draft-|spincut-recovery-)[A-Za-z0-9]{6}|\.deleted-project-[0-9]+-[A-Za-z0-9]{6})$',
);

Future<void> _recover(Future<Directory> Function() locate, RegExp jobs) async {
  Directory? quarantine;
  try {
    final root = await locate();
    if (await FileSystemEntity.type(root.path, followLinks: false) !=
        FileSystemEntityType.directory) {
      return;
    }
    final stale = await root
        .list(followLinks: false)
        .where((entry) {
          return entry is Directory && jobs.hasMatch(_name(entry));
        })
        .cast<Directory>()
        .toList();
    if (stale.isEmpty) return;
    quarantine = await root.createTemp('spincut-recovery-');
    for (final directory in stale) {
      try {
        await directory.rename('${quarantine.path}/${_name(directory)}');
      } on FileSystemException catch (error) {
        debugPrint(
          'No se pudo aislar un temporal abandonado: ${error.osError}',
        );
      }
    }
  } catch (error) {
    debugPrint(
      'La recuperación de temporales no está disponible: ${error.runtimeType}',
    );
  } finally {
    final isolated = quarantine;
    if (isolated != null) unawaited(_deleteQuarantine(isolated));
  }
}

String _name(Directory directory) =>
    directory.uri.pathSegments.where((part) => part.isNotEmpty).last;

Future<void> _deleteQuarantine(Directory directory) async {
  try {
    await directory.delete(recursive: true);
  } on FileSystemException catch (error) {
    debugPrint(
      'No se pudo limpiar la recuperación de temporales: ${error.osError}',
    );
  }
}
