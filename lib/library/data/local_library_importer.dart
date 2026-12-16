import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:path_provider/path_provider.dart';

import '../../audio_engine/audio_engine.dart';
import '../../audio_engine/ffmpeg_audio.dart';
import '../../audio_engine/just_audio_preview.dart';
import '../../audio_engine/track_player.dart';
import '../application/library_importer.dart';
import '../domain/imported_track.dart';

typedef AudioDocument = ({
  String name,
  String? path,
  Stream<List<int>> Function() read,
});

class LocalLibraryImporter implements LibraryImporter {
  const LocalLibraryImporter({
    required this.pickDocument,
    required this.cacheDirectory,
    required this.audio,
    required this.createPlayer,
    this.adoptAndroidCache = false,
  });

  factory LocalLibraryImporter.mobile() => LocalLibraryImporter(
    pickDocument: () async {
      final document = await FilePicker.pickFile();
      if (document == null) return null;
      return (
        name: document.name,
        path: document.path,
        read: document.readAsByteStream,
      );
    },
    cacheDirectory: getTemporaryDirectory,
    audio: const FfmpegAudio(KitAudioCommands()),
    createPlayer: JustAudioPreview.new,
    adoptAndroidCache: Platform.isAndroid,
  );

  final Future<AudioDocument?> Function() pickDocument;
  final Future<Directory> Function() cacheDirectory;
  final FfmpegAudio audio;
  final TrackPlayer Function() createPlayer;
  final bool adoptAndroidCache;

  @override
  Future<ImportedTrack?> pickTrack() async {
    final document = await _pick();
    if (document == null) return null;
    return _prepareTrack(document);
  }

  Future<ImportedTrack> restoreTrack(File source, String name) => _prepareTrack(
    (name: name, path: null, read: source.openRead),
    extensionName: source.uri.pathSegments.last,
  );

  Future<ImportedTrack> _prepareTrack(
    AudioDocument document, {
    String? extensionName,
  }) async {
    final cache = await _cache();
    final directory = await _createDirectory(cache);
    try {
      final file = await _stage(
        document,
        cache,
        directory,
        extensionName ?? document.name,
      );
      final info = await _inspect(file);
      final (player, usesPlaybackCopy) = await _load(file, directory, info);
      return ImportedTrack(
        name: document.name,
        info: info,
        player: player,
        directory: directory,
        usesPlaybackCopy: usesPlaybackCopy,
        source: file,
      );
    } on FileSystemException catch (error) {
      await _discard(directory);
      throw _fileFailure(error);
    } catch (_) {
      await _discard(directory);
      rethrow;
    }
  }

  Future<AudioDocument?> _pick() async {
    try {
      return await pickDocument();
    } on FileSystemException catch (error) {
      throw _fileFailure(error);
    } catch (_) {
      throw LibraryFailure.picker;
    }
  }

  Future<Directory> _cache() async {
    try {
      return await cacheDirectory();
    } catch (_) {
      throw LibraryFailure.read;
    }
  }

  Future<Directory> _createDirectory(Directory cache) async {
    try {
      return await cache.createTemp('spincut-track-');
    } on FileSystemException catch (error) {
      throw _fileFailure(error);
    }
  }

  Future<File> _stage(
    AudioDocument document,
    Directory cache,
    Directory directory,
    String extensionName,
  ) async {
    final extension = RegExp(r'\.[a-zA-Z0-9]{1,8}$').firstMatch(extensionName);
    final target = File('${directory.path}/source${extension?.group(0) ?? ''}');
    if (adoptAndroidCache &&
        document.path != null &&
        await _adopt(File(document.path!), cache, target)) {
      return target;
    }
    // writeFrom espera cada bloque antes de solicitar el siguiente al proveedor.
    final file = await target.open(mode: FileMode.write);
    try {
      await for (final bytes in document.read()) {
        await file.writeFrom(bytes);
      }
    } finally {
      await file.close();
    }
    return target;
  }

  Future<bool> _adopt(File source, Directory cache, File target) async {
    try {
      final pickerRoot = await Directory('${cache.path}/file_picker')
          .resolveSymbolicLinks();
      final canonical = File(await source.resolveSymbolicLinks());
      if (canonical.parent.parent.path != pickerRoot ||
          !await canonical.exists()) {
        return false;
      }
      // Solo se mueven las copias privadas del selector, nunca el documento original.
      await canonical.rename(target.path);
      try {
        await canonical.parent.delete();
      } on FileSystemException {
        // Puede contener otra selección; no se elimina recursivamente.
      }
      return true;
    } on FileSystemException {
      return false;
    }
  }

  Future<AudioInfo> _inspect(File file) async {
    try {
      final info = await audio.inspect(file);
      await audio.validatePlaybackStart(file);
      return info;
    } catch (_) {
      throw LibraryFailure.invalidAudio;
    }
  }

  Future<(TrackPlayer, bool)> _load(
    File file,
    Directory directory,
    AudioInfo info,
  ) async {
    try {
      return (await _open(file), false);
    } catch (_) {
      final copy = File('${directory.path}/playback.wav');
      try {
        await audio.createPlaybackCopy(file, copy, info);
        return (await _open(copy), true);
      } on FormatException catch (error) {
        if (error.message.toString().contains('No space left on device')) {
          throw LibraryFailure.noSpace;
        }
        throw LibraryFailure.playback;
      } on FileSystemException {
        rethrow;
      } catch (_) {
        throw LibraryFailure.playback;
      }
    }
  }

  Future<TrackPlayer> _open(File file) async {
    final player = createPlayer();
    try {
      await player.load(file);
      return player;
    } catch (_) {
      await player.close();
      rethrow;
    }
  }

  LibraryFailure _fileFailure(FileSystemException error) =>
      error.osError?.errorCode == 28
      ? LibraryFailure.noSpace
      : LibraryFailure.read;

  Future<void> _discard(Directory directory) async {
    try {
      if (await directory.exists()) await directory.delete(recursive: true);
    } on FileSystemException {
      // El caché sigue bajo control del sistema si el directorio dejó de estar disponible.
    }
  }
}
