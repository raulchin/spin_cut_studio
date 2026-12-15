import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart' show Rect;

import '../../audio_engine/audio_engine.dart';
import '../../audio_engine/encoding_options.dart';
import '../../audio_engine/ffmpeg_audio.dart';
import '../../library/domain/imported_track.dart';
import '../data/export_destination.dart';

enum ExportStage { encoding, validating, saving, sharing }

enum ExportFailure { formats, render, noSpace, save, share }

class ExportController extends ChangeNotifier {
  ExportController({
    required this.track,
    required this.range,
    required this.audio,
    required this.destination,
  });

  final ImportedTrack track;
  final AudioRange? range;
  final FfmpegAudio audio;
  final ExportDestination destination;
  List<AudioFormat>? formats;
  ExportStage? stage;
  ExportFailure? failure;
  String? savedName;
  bool cancelled = false;
  double? progress;
  ({File file, AudioFormat format})? result;
  Future<void>? _pending;
  ExportCancellation? _cancellation;
  bool _closed = false;

  bool get busy => stage != null;
  bool get delivering =>
      stage == ExportStage.saving || stage == ExportStage.sharing;
  Duration get duration =>
      range == null ? track.info.duration : range!.end - range!.start;

  Future<void> loadFormats() async {
    try {
      final available = await audio.exportFormats();
      if (available.isEmpty) {
        throw StateError('No hay codificadores disponibles.');
      }
      formats = available;
      failure = null;
    } catch (error) {
      debugPrint('No se pudieron consultar los codificadores: $error');
      formats = const [];
      failure = ExportFailure.formats;
    }
    _notify();
  }

  Future<void> render(String name, EncodingOptions encoding) {
    if (busy || _closed || !(formats?.contains(encoding.format) ?? false)) {
      return Future.value();
    }
    final filename = exportFilename(name, encoding.format);
    final cancellation = _cancellation = ExportCancellation();
    progress = null;
    return _run(ExportStage.encoding, ExportFailure.render, () async {
      try {
        await _encode(filename, encoding, cancellation);
      } on AudioCancelled {
        cancelled = true;
      } finally {
        _cancellation = null;
      }
    });
  }

  Future<void> _encode(
    String filename,
    EncodingOptions encoding,
    ExportCancellation cancellation,
  ) async {
    final source = track.source;
    if (source == null) throw StateError('No hay archivo de origen.');
    File? file;
    try {
      file = await audio.export(
        input: source,
        source: track.info,
        range: range,
        format: encoding.format,
        encoding: encoding,
        workspace: track.directory.parent,
        cancellation: cancellation,
        onPosition: _updateProgress,
        onValidating: () {
          stage = ExportStage.validating;
          _notify();
        },
      );
      cancellation.check();
      final named = await file.rename('${file.parent.path}/$filename');
      cancellation.check();
      final previous = result;
      result = (file: named, format: encoding.format);
      if (previous != null) await _delete(previous.file);
    } catch (_) {
      if (file != null) await _delete(file);
      if (cancellation.requested) throw const AudioCancelled();
      rethrow;
    }
  }

  void _updateProgress(Duration position) {
    if (stage != ExportStage.encoding || position.isNegative) return;
    final value = (position.inMicroseconds / duration.inMicroseconds).clamp(
      0.0,
      1.0,
    );
    if (progress != null && value <= progress!) return;
    progress = value;
    _notify();
  }

  Future<void> save() {
    final current = result;
    if (current == null) return Future.value();
    return _run(ExportStage.saving, ExportFailure.save, () async {
      savedName = await destination.save(current.file, current.format.mimeType);
    });
  }

  Future<void> share(Rect origin) {
    final current = result;
    if (current == null) return Future.value();
    return _run(
      ExportStage.sharing,
      ExportFailure.share,
      () => destination.share(current.file, current.format.mimeType, origin),
    );
  }

  Future<void> _run(
    ExportStage next,
    ExportFailure fallback,
    Future<void> Function() action,
  ) {
    if (_closed || busy) return Future.value();
    stage = next;
    failure = null;
    savedName = null;
    cancelled = false;
    final operation = _pending = Future.microtask(() async {
      try {
        await action();
      } catch (error) {
        debugPrint('Falló la exportación de audio: $error');
        failure = _isNoSpace(error) ? ExportFailure.noSpace : fallback;
      } finally {
        stage = null;
        _pending = null;
        _notify();
      }
    });
    _notify();
    return operation;
  }

  bool _isNoSpace(Object error) =>
      (error is FileSystemException && error.osError?.errorCode == 28) ||
      error.toString().toLowerCase().contains('no space left') ||
      error.toString().contains('ENOSPC');

  Future<void> cancel() async {
    try {
      await _cancellation?.cancel();
    } catch (error) {
      debugPrint('No se pudo pedir la cancelación: $error');
    }
  }

  Future<void> _delete(File file) async {
    try {
      await file.parent.delete(recursive: true);
    } catch (error) {
      debugPrint('No se pudo liberar el archivo de exportación: $error');
    }
  }

  void _notify() {
    if (!_closed) notifyListeners();
  }

  Future<void> _close() async {
    final pending = _pending;
    await cancel();
    await pending;
    final current = result;
    if (current != null) await _delete(current.file);
  }

  @override
  void dispose() {
    _closed = true;
    unawaited(_close());
    super.dispose();
  }
}

String exportFilename(String name, AudioFormat format) {
  final value = name.trim();
  final suffix = '.${format.extension}';
  final base = value.toLowerCase().endsWith(suffix)
      ? value.substring(0, value.length - suffix.length)
      : value;
  if (base.trim().isEmpty ||
      base.endsWith('.') ||
      RegExp(r'[\\/:*?"<>|\x00-\x1F\x7F]').hasMatch(base) ||
      utf8.encode(base).length > 200) {
    throw const FormatException('Nombre de archivo inválido.');
  }
  return '$base$suffix';
}
