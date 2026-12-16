import 'dart:io';
import 'dart:isolate';
import 'dart:math' as math;
import 'dart:typed_data';

import 'audio_engine.dart';
import 'ffmpeg_audio.dart';
import 'tempo_estimator.dart';

enum AudioEdit { fadeIn, fadeOut, remove, normalize, mix }

typedef MixLayer = ({
  File source,
  AudioInfo info,
  Duration offset,
  double gain,
});

class AdvancedAudio {
  const AdvancedAudio(this.audio);

  final FfmpegAudio audio;
  static const _header = ['-nostdin', '-v', 'error', '-xerror'];
  static const _tempoLimit = 90;

  Future<AudioInfo> render({
    required File source,
    required AudioInfo info,
    required AudioRange selection,
    required AudioEdit edit,
    required File output,
    required ExportCancellation cancellation,
    List<MixLayer> layers = const [],
  }) async {
    final rate = info.sampleRate;
    final channels = edit == AudioEdit.mix ? 2 : info.channels;
    final bounds = selection.samples(info);
    final duration = _duration(edit, info, bounds, layers);
    if (duration.inMicroseconds *
            rate *
            channels *
            3 /
            Duration.microsecondsPerSecond >=
        0xffffffff - 1024) {
      throw const FormatException('La edición supera el tamaño máximo de WAV.');
    }
    final graph = switch (edit) {
      AudioEdit.fadeIn ||
      AudioEdit.fadeOut ||
      AudioEdit.remove => _splice(bounds, edit),
      AudioEdit.normalize =>
        '[0:a:0]volume=${await _normalization(source, cancellation)},asetpts=N/SR/TB[out]',
      AudioEdit.mix => _mix(layers, rate),
    };
    cancellation.check();
    await audio.commands.execute([
      ..._header,
      ...audio.localInput(source),
      for (final layer in layers) ...audio.localInput(layer.source),
      '-filter_complex',
      graph,
      '-map',
      '[out]',
      '-c:a',
      'pcm_s24le',
      '-ar',
      '$rate',
      '-ac',
      '$channels',
      '-f',
      'wav',
      output.path,
    ], cancellation: cancellation);
    cancellation.check();
    final result = await audio.inspect(output);
    final expectedFrames =
        duration.inMicroseconds * rate / Duration.microsecondsPerSecond;
    final actualFrames =
        result.duration.inMicroseconds * rate / Duration.microsecondsPerSecond;
    if (result.channels != channels ||
        result.sampleRate != rate ||
        (edit == AudioEdit.remove &&
            info.codec.startsWith('pcm_') &&
            (expectedFrames - actualFrames).abs() > 1.1)) {
      throw const FormatException('La edición no produjo el audio esperado.');
    }
    cancellation.check();
    return result;
  }

  Duration _duration(
    AudioEdit edit,
    AudioInfo info,
    ({int start, int end}) bounds,
    List<MixLayer> layers,
  ) {
    if (edit == AudioEdit.remove) {
      final frames =
          AudioRange(Duration.zero, info.duration).samples(info).end -
          (bounds.end - bounds.start);
      if (frames < 1) throw const FormatException('La pista quedaría vacía.');
      return Duration(
        microseconds:
            (frames * Duration.microsecondsPerSecond / info.sampleRate).round(),
      );
    }
    var duration = info.duration;
    for (final layer in layers) {
      final end = layer.offset + layer.info.duration;
      if (end > duration) duration = end;
    }
    return duration;
  }

  String _splice(({int start, int end}) bounds, AudioEdit edit) {
    const timestamps = 'asetpts=N/SR/TB';
    final parts = [
      if (bounds.start > 0) 'atrim=end_sample=${bounds.start},$timestamps',
      if (edit != AudioEdit.remove)
        'atrim=start_sample=${bounds.start}:end_sample=${bounds.end},$timestamps,'
            'afade=t=${edit == AudioEdit.fadeIn ? 'in' : 'out'}:ss=0:ns=${bounds.end - bounds.start}',
      'atrim=start_sample=${bounds.end},$timestamps',
    ];
    if (parts.length == 1) return '[0:a:0]${parts.single}[out]';
    final inputs = [
      for (var index = 0; index < parts.length; index++) '[in$index]',
    ];
    final outputs = [
      for (var index = 0; index < parts.length; index++) '[part$index]',
    ];
    return [
      '[0:a:0]asplit=${parts.length}${inputs.join()}',
      for (var index = 0; index < parts.length; index++)
        '${inputs[index]}${parts[index]}${outputs[index]}',
      '${outputs.join()}concat=n=${parts.length}:v=0:a=1[out]',
    ].join(';');
  }

  Future<double> _normalization(
    File source,
    ExportCancellation cancellation,
  ) async {
    final log = await audio.commands.execute([
      '-nostdin',
      '-v',
      'info',
      '-xerror',
      ...audio.localInput(source),
      '-map',
      '0:a:0',
      '-af',
      'astats=metadata=0:measure_perchannel=none:measure_overall=Peak_level',
      '-f',
      'null',
      '-',
    ], cancellation: cancellation);
    final peak = RegExp(r'Peak level dB:\s*(-?inf|[-\d.]+)')
        .firstMatch(log)
        ?.group(1);
    if (peak == '-inf') return 1;
    final measured = double.tryParse(peak ?? '');
    if (measured == null || !measured.isFinite) {
      throw const FormatException('No se pudo medir el pico del audio.');
    }
    return math.pow(10, (-1 - measured) / 20).toDouble();
  }

  String _mix(List<MixLayer> layers, int rate) {
    if (layers.isEmpty ||
        layers.length > 7 ||
        layers.any(
          (layer) =>
              layer.offset.isNegative ||
              !layer.gain.isFinite ||
              layer.gain < 0 ||
              layer.gain > 1,
        )) {
      throw const FormatException('Pistas de mezcla inválidas.');
    }
    final inputs = List.generate(layers.length + 1, (index) => '[mix$index]');
    final conversion =
        'aformat=sample_rates=$rate:channel_layouts=stereo,asetpts=N/SR/TB';
    final headroom = 1 / layers.fold(1.0, (sum, layer) => sum + layer.gain);
    return [
      '[0:a:0]$conversion${inputs.first}',
      for (final (index, layer) in layers.indexed)
        ..._mixInput(index + 1, layer, rate, conversion),
      '${inputs.join()}amix=inputs=${inputs.length}:duration=longest:normalize=0,volume=$headroom[out]',
    ].join(';');
  }

  List<String> _mixInput(
    int index,
    MixLayer layer,
    int rate,
    String conversion,
  ) {
    final frames =
        (layer.offset.inMicroseconds * rate / Duration.microsecondsPerSecond)
            .round();
    final input = '[$index:a:0]$conversion,volume=${layer.gain}';
    if (frames == 0) return ['$input[mix$index]'];
    // El silencio se genera por bloques, sin asignar un búfer por el retraso.
    return [
      'anullsrc=r=$rate:cl=stereo,atrim=end_sample=$frames,asetpts=N/SR/TB[silence$index]',
      '$input[layer$index]',
      '[silence$index][layer$index]concat=n=2:v=0:a=1[mix$index]',
    ];
  }

  Future<int?> estimateTempo(
    File source,
    File pcm,
    ExportCancellation cancellation,
  ) async {
    await decodeRhythmPcm(source, pcm, cancellation, limit: _tempoLimit);
    cancellation.check();
    final bpm = await Isolate.run(
      () => estimatePcmTempo(pcm, rhythmSampleRate),
    );
    cancellation.check();
    return bpm;
  }

  static const rhythmSampleRate = 8000;

  Future<String> decodeRhythmPcm(
    File source,
    File pcm,
    ExportCancellation cancellation, {
    int? limit,
  }) => audio.commands.execute([
    ..._header,
    ...audio.localInput(source),
    '-map',
    '0:a:0',
    if (limit != null) ...['-t', '$limit'],
    '-ac',
    '1',
    '-ar',
    '$rhythmSampleRate',
    '-c:a',
    'pcm_s16le',
    '-f',
    's16le',
    pcm.path,
  ], cancellation: cancellation);
}

Future<int?> estimatePcmTempo(File pcm, int rate) async {
  final samples = ByteData.sublistView(await pcm.readAsBytes());
  const envelopeRate = 100;
  final hop = rate ~/ envelopeRate;
  final envelope = <double>[];
  var previous = 0.0;
  for (
    var frame = 0;
    (frame + hop) * 2 <= samples.lengthInBytes;
    frame += hop
  ) {
    var energy = 0.0;
    for (var index = 0; index < hop; index++) {
      final value =
          samples.getInt16((frame + index) * 2, Endian.little) / 32768;
      energy += value * value;
    }
    final level = math.sqrt(energy / hop);
    envelope.add(math.max(0, level - previous));
    previous = level;
  }
  if (envelope.length < 4 * envelopeRate || envelope.reduce(math.max) < .004) {
    return null;
  }
  final scores = tempoCorrelations(envelope, 0, envelope.length);
  final peak = scores.values.reduce(math.max);
  if (peak < .25) return null;
  final lag = scores.keys.firstWhere((lag) => scores[lag]! >= peak * .95);
  return (60 * envelopeRate / lag).round();
}
