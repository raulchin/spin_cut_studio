import 'dart:async';
import 'dart:io';
import 'dart:isolate';

import '../audio_engine.dart';
import '../ffmpeg_audio.dart';
import 'peak_writer.dart';
import 'waveform_cache.dart';

class WaveformService {
  const WaveformService(this.audio);

  final FfmpegAudio audio;

  Future<WaveformCache> load({
    required File source,
    required Directory owner,
    required AudioInfo info,
    required ExportCancellation cancellation,
    required void Function(WaveformCache) onProgress,
  }) async {
    cancellation.check();
    final destination = Directory('${owner.path}/waveform-v1');
    final cached = await _cached(destination, info);
    cancellation.check();
    if (cached != null) return cached;

    // Las partes viven fuera de la pista para poder retirarla mientras se
    // cancela el decodificador, sin borrar archivos que aún usa el isolate.
    final work = await owner.parent.createTemp('spincut-wave-');
    try {
      return await _generate(
        work,
        destination,
        source,
        info,
        cancellation,
        onProgress,
      );
    } finally {
      await work.delete(recursive: true);
    }
  }

  Future<WaveformCache> _generate(
    Directory work,
    Directory destination,
    File source,
    AudioInfo info,
    ExportCancellation cancellation,
    void Function(WaveformCache) onProgress,
  ) async {
    final segments = await Directory('${work.path}/pcm').create();
    final peaks = await Directory('${work.path}/peaks').create();
    final port = ReceivePort();
    final status = Completer<SendPort>();
    final subscription = port.listen((message) {
      if (message is SendPort) {
        status.complete(message);
      } else if (!cancellation.requested) {
        onProgress(_snapshot(peaks, info, message as int, false));
      }
    });
    var frames = 0;
    final worker = buildPeakFiles(
      segments.path,
      peaks.path,
      info.channels,
      port.sendPort,
    );
    try {
      await Future.wait<void>([
        _decode(source, segments, info, cancellation, status.future, worker),
        worker.then<void>((count) => frames = count).onError<Object>((
          error,
          stack,
        ) async {
          await cancellation.cancel();
          Error.throwWithStackTrace(error, stack);
        }),
      ]);
    } finally {
      await subscription.cancel();
      port.close();
    }
    cancellation.check();
    if (frames == 0) throw const FormatException('El audio no tiene muestras.');
    return _publish(peaks, destination, info, frames);
  }

  Future<void> _decode(
    File source,
    Directory segments,
    AudioInfo info,
    ExportCancellation cancellation,
    Future<SendPort> ready,
    Future<int> worker,
  ) async {
    // Si el isolate no llega a arrancar, no se inicia el decodificador.
    final status = await Future.any<Object>([ready, worker]) as SendPort;
    try {
      await audio.decodeWaveformSegments(source, segments, info, cancellation);
      cancellation.check();
      status.send(true);
    } catch (_) {
      status.send(false);
      rethrow;
    }
  }

  Future<WaveformCache> _publish(
    Directory peaks,
    Directory destination,
    AudioInfo info,
    int frames,
  ) async {
    await File('${peaks.path}/frames').writeAsString('$frames', flush: true);
    try {
      await peaks.rename(destination.path);
    } on FileSystemException {
      // Al reabrir rápidamente puede haber terminado otra extracción de la
      // misma pista. Su caché completa es válida.
      final existing = await _cached(destination, info);
      if (existing != null) return existing;
      rethrow;
    }
    return _snapshot(destination, info, frames, true);
  }

  Future<WaveformCache?> _cached(Directory directory, AudioInfo info) async {
    try {
      final frames = int.tryParse(
        await File('${directory.path}/frames').readAsString(),
      );
      if (frames != null && frames > 0) {
        return _snapshot(directory, info, frames, true);
      }
    } on FileSystemException {
      // Aún no hay caché publicada.
    }
    return null;
  }

  WaveformCache _snapshot(
    Directory path,
    AudioInfo info,
    int frames,
    bool complete,
  ) => WaveformCache(
    directory: path,
    sampleRate: info.sampleRate,
    channels: info.channels,
    frames: frames,
    complete: complete,
  );
}
