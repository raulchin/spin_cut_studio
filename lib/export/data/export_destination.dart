import 'dart:io';
import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/widgets.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

abstract interface class ExportDestination {
  Future<String?> save(File file, String mimeType);
  Future<void> share(File file, String mimeType, Rect origin);
}

class NativeExportDestination implements ExportDestination {
  const NativeExportDestination();

  @override
  Future<String?> save(File file, String mimeType) async {
    final name = file.uri.pathSegments.last;
    if (FilePicker.supportsSaveFileFromStream) {
      final saved = await FilePicker.saveFileFromStream(
        fileName: name,
        data: file.openRead().map(
          (chunk) => chunk is Uint8List ? chunk : Uint8List.fromList(chunk),
        ),
        mimeType: mimeType,
      );
      if (saved == null) return null;
      return saved.scheme == 'file' ? saved.pathSegments.last : name;
    }

    // En iOS la carpeta aparece en Archivos bajo «En mi iPhone».
    final documents = await getApplicationDocumentsDirectory();
    final folder = await Directory('${documents.path}/Exportaciones').create();
    final destination = await _reserveFile(folder, name);
    try {
      final output = await destination.open(mode: FileMode.writeOnly);
      try {
        await for (final chunk in file.openRead()) {
          await output.writeFrom(chunk);
        }
      } finally {
        await output.close();
      }
      return destination.uri.pathSegments.last;
    } catch (_) {
      await destination.delete();
      rethrow;
    }
  }

  Future<File> _reserveFile(Directory folder, String name) async {
    final dot = name.lastIndexOf('.');
    for (var index = 0; ; index++) {
      final candidate = index == 0
          ? name
          : '${name.substring(0, dot)} ($index)${name.substring(dot)}';
      try {
        return await File('${folder.path}/$candidate').create(exclusive: true);
      } on PathExistsException {
        // Nunca se sustituye un resultado anterior.
      }
    }
  }

  @override
  Future<void> share(File file, String mimeType, Rect origin) =>
      SharePlus.instance.share(
        ShareParams(
          files: [XFile(file.path, mimeType: mimeType)],
          sharePositionOrigin: origin,
        ),
      );
}
