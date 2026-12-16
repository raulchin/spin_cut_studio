import 'dart:convert';
import 'dart:io';
import 'dart:isolate';

import 'advanced_audio.dart';
import 'audio_engine.dart';
import 'beat_analysis.dart';

class BeatAnalysisService {
  const BeatAnalysisService(this.audio);

  final AdvancedAudio audio;

  File _cache(Directory owner) => File('${owner.path}/beat-grid-v1.json');

  Future<BeatAnalysis?> cached(File source, Directory owner) async {
    try {
      final stat = await source.stat();
      final data = jsonDecode(await _cache(owner).readAsString()) as Map;
      if (stat.type != FileSystemEntityType.file ||
          data['size'] != stat.size ||
          data['modified'] != stat.modified.microsecondsSinceEpoch) {
        return null;
      }
      return _decode(data['beats'] as List);
    } on FileSystemException {
      return null;
    } on FormatException {
      return null;
    } on TypeError {
      return null;
    }
  }

  BeatAnalysis _decode(List rows) {
    var previous = -1;
    final beats = <DetectedBeat>[];
    for (final row in rows.cast<List>()) {
      if (row.length != 4) {
        throw const FormatException('Caché de pulsos inválida.');
      }
      final micros = row[0] as int;
      final confidence = (row[1] as num).toDouble();
      if (micros <= previous || confidence < 0 || confidence > 1) {
        throw const FormatException('Caché de pulsos inválida.');
      }
      beats.add((
        micros: micros,
        confidence: confidence,
        downbeat: row[2] as bool,
        linked: beats.isNotEmpty && (row[3] as bool),
      ));
      previous = micros;
    }
    return BeatAnalysis(beats);
  }

  Future<BeatAnalysis> analyze(
    File source,
    Directory owner,
    ExportCancellation cancellation,
  ) async {
    final existing = await cached(source, owner);
    cancellation.check();
    if (existing != null) return existing;
    final stat = await source.stat();
    final work = await owner.parent.createTemp('spincut-tempo-');
    try {
      final pcm = File('${work.path}/mono.pcm');
      cancellation.check();
      await audio.decodeRhythmPcm(source, pcm, cancellation);
      cancellation.check();
      final result = await _analyze(pcm.path, cancellation);
      await _publish(result, source, owner, work, stat, cancellation);
      return result;
    } finally {
      await work.delete(recursive: true);
    }
  }

  Future<void> _publish(
    BeatAnalysis analysis,
    File source,
    Directory owner,
    Directory work,
    FileStat original,
    ExportCancellation cancellation,
  ) async {
    final stat = await source.stat();
    if (stat.size != original.size || stat.modified != original.modified) {
      throw const AudioCancelled();
    }
    final payload = await Isolate.run(
      () => jsonEncode({
        'size': stat.size,
        'modified': stat.modified.microsecondsSinceEpoch,
        'beats': [
          for (final beat in analysis.beats)
            [beat.micros, beat.confidence, beat.downbeat, beat.linked],
        ],
      }),
    );
    final staging = await File('${work.path}/grid.json').writeAsString(payload);
    cancellation.check();
    await staging.rename(_cache(owner).path);
  }
}

Future<BeatAnalysis> _analyze(
  String path,
  ExportCancellation cancellation,
) async {
  final port = ReceivePort();
  Isolate? worker;
  try {
    final message = port.first;
    worker = await Isolate.spawn(
      _analyzeWorker,
      (port.sendPort, path),
      onExit: port.sendPort,
      onError: port.sendPort,
    );
    await cancellation.attach(
      () async => worker?.kill(priority: Isolate.immediate),
    );
    final result = await message;
    cancellation.check();
    if (result is BeatAnalysis) return result;
    throw StateError('No se pudo analizar el ritmo: $result');
  } finally {
    cancellation.detach();
    worker?.kill();
    port.close();
  }
}

Future<void> _analyzeWorker((SendPort, String) job) async {
  final (port, path) = job;
  Isolate.exit(port, await analyzeBeatPcm(File(path)));
}
