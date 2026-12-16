import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:ffmpeg_kit_flutter_new_audio/ffmpeg_kit.dart';
import 'package:ffmpeg_kit_flutter_new_audio/ffmpeg_session.dart';
import 'package:ffmpeg_kit_flutter_new_audio/ffprobe_kit.dart';
import 'package:ffmpeg_kit_flutter_new_audio/ffprobe_session.dart';
import 'package:ffmpeg_kit_flutter_new_audio/return_code.dart';
import 'package:ffmpeg_kit_flutter_new_audio/session.dart';

import 'audio_engine.dart';
import 'encoding_options.dart';

class KitAudioCommands implements AudioCommands {
  const KitAudioCommands();

  @override
  Future<String> probe(List<String> arguments) async {
    final completed = Completer<FFprobeSession>();
    await FFprobeKit.executeWithArgumentsAsync(arguments, completed.complete);
    return _output(await completed.future);
  }

  @override
  Future<String> execute(
    List<String> arguments, {
    ExportCancellation? cancellation,
    void Function(Duration)? onPosition,
  }) async {
    cancellation?.check();
    final completed = Completer<FFmpegSession>();
    final session = await FFmpegKit.executeWithArgumentsAsync(
      arguments,
      completed.complete,
      null,
      onPosition == null
          ? null
          : (stats) => onPosition(Duration(milliseconds: stats.getTime())),
    );
    try {
      await cancellation?.attach(session.cancel);
      return await _output(await completed.future);
    } finally {
      cancellation?.detach();
    }
  }

  Future<String> _output(Session session) async {
    final code = await session.getReturnCode();
    final output = await session.getOutput() ?? '';
    if (ReturnCode.isCancel(code)) throw const AudioCancelled();
    if (!ReturnCode.isSuccess(code)) {
      throw FormatException('FFmpeg ($code): ${output.trim()}');
    }
    return output;
  }
}

class FfmpegAudio {
  const FfmpegAudio(this.commands);

  final AudioCommands commands;

  static const waveformLimit = Duration(minutes: 1);
  static const _pcmWindowThreshold = Duration(minutes: 1);
  // Impide que un documento se interprete como una lista de rutas o URL.
  static const _inputPolicy = [
    '-protocol_whitelist',
    'file',
    '-format_whitelist',
    'wav,mp3,mov,aac,flac,ogg',
  ];
  static const _firstAudio = ['-map', '0:a:0'];

  Future<AudioInfo> inspect(File file) async {
    final output = await commands.probe([
      '-v',
      'error',
      ..._inputPolicy,
      '-select_streams',
      'a:0',
      '-show_entries',
      'stream=codec_name,sample_rate,channels,duration:format=format_name,duration',
      '-of',
      'json',
      file.path,
    ]);
    final info = jsonDecode(output) as Map<String, dynamic>;
    final streams = info['streams'] as List<dynamic>;
    if (streams.isEmpty) {
      throw const FormatException('No hay una pista de audio.');
    }
    final stream = streams.first as Map<String, dynamic>;
    final container = info['format'] as Map<String, dynamic>;
    final rate = int.tryParse('${stream['sample_rate']}') ?? 0;
    final channels = stream['channels'] as int? ?? 0;
    final seconds =
        double.tryParse('${stream['duration']}') ??
        double.tryParse('${container['duration']}') ??
        0;
    if (!seconds.isFinite || seconds <= 0 || rate <= 0 || channels <= 0) {
      throw const FormatException('Metadatos de audio inválidos.');
    }
    return (
      codec: stream['codec_name'] as String,
      container: container['format_name'] as String,
      channels: channels,
      sampleRate: rate,
      duration: Duration(
        microseconds: (seconds * Duration.microsecondsPerSecond).round(),
      ),
    );
  }

  Future<String> capabilities() async {
    final sections = await Future.wait([
      commands.execute(['-hide_banner', '-encoders']),
      commands.execute(['-hide_banner', '-muxers']),
      commands.execute(['-hide_banner', '-buildconf']),
    ]);
    return sections.join('\n');
  }

  Future<List<AudioFormat>> exportFormats() async {
    final encoders = _listedNames(
      await commands.execute(['-hide_banner', '-encoders']),
      RegExp(r'\bA[.FSXBD]{5}\s+([\w]+)'),
    );
    final muxers = _listedNames(
      await commands.execute(['-hide_banner', '-muxers']),
      RegExp(r'\bD?E\s+([\w,]+)'),
    );
    return [
      for (final format in AudioFormat.values)
        if (encoders.contains(format.encoder) && muxers.contains(format.muxer))
          format,
    ];
  }

  // FFmpegKit puede entregar los fragmentos de stdout separados por espacios
  // en lugar de reconstruir exactamente las líneas del listado.
  Set<String> _listedNames(String list, RegExp entry) => {
    for (final match in entry.allMatches(list)) ...match[1]!.split(','),
  };

  Future<void> validatePlaybackStart(File input) async {
    await commands.execute([
      ..._localDecode(input),
      '-t',
      '0.25',
      '-f',
      'null',
      '-',
    ]);
  }

  Future<void> createPlaybackCopy(
    File input,
    File output,
    AudioInfo info,
  ) async {
    // WAV/RIFF no representa archivos de 4 GiB. Se limita a mono o estéreo.
    final channels = info.channels > 2 ? 2 : info.channels;
    final bytes =
        info.duration.inMicroseconds /
        Duration.microsecondsPerSecond *
        info.sampleRate *
        channels *
        2;
    if (bytes >= 0xffffffff - 1024) {
      throw const FormatException('El audio supera el límite de WAV.');
    }
    await commands.execute([
      ..._localDecode(input),
      '-ac',
      '$channels',
      '-c:a',
      'pcm_s16le',
      '-f',
      'wav',
      output.path,
    ]);
  }

  List<String> _localDecode(
    File input, {
    List<String> inputWindow = const [],
  }) => [
    '-nostdin',
    '-v',
    'error',
    '-xerror',
    ...inputWindow,
    ...localInput(input),
    ..._firstAudio,
  ];

  List<String> localInput(File input) => [..._inputPolicy, '-i', input.path];

  Future<String> decodeWaveform(File input, File output, int sampleRate) =>
      commands.execute([
        '-nostdin',
        '-v',
        'error',
        '-xerror',
        ..._inputPolicy,
        '-i',
        input.path,
        ..._firstAudio,
        '-t',
        '${waveformLimit.inSeconds}',
        '-ac',
        '1',
        '-ar',
        '$sampleRate',
        '-c:a',
        'pcm_s16le',
        '-f',
        's16le',
        output.path,
      ]);

  Future<void> decodeWaveformSegments(
    File input,
    Directory output,
    AudioInfo info,
    ExportCancellation cancellation,
  ) async {
    await commands.execute([
      ..._localDecode(input),
      '-ac',
      '${info.channels}',
      '-ar',
      '${info.sampleRate}',
      '-af',
      'asetnsamples=n=4096:p=0',
      '-c:a',
      'pcm_s16le',
      '-f',
      'segment',
      '-segment_format',
      's16le',
      '-segment_time',
      '4',
      '${output.path}/%08d.pcm',
    ], cancellation: cancellation);
  }

  Future<File> export({
    required File input,
    required AudioInfo source,
    required AudioRange? range,
    required AudioFormat format,
    required Directory workspace,
    ExportCancellation? cancellation,
    void Function(Duration)? onPosition,
    void Function()? onValidating,
    EncodingOptions? encoding,
  }) async {
    if (encoding != null && encoding.format != format) {
      throw const FormatException('El formato y el codificador no coinciden.');
    }
    encoding?.validate(source);
    final bounds = range?.samples(source);
    final window = _pcmWindow(source, bounds);
    final rate = encoding?.sampleRate ?? source.sampleRate;
    final channels = encoding?.channels ?? source.channels;
    final samples = bounds == null
        ? null
        : (bounds.end - bounds.start) * rate / source.sampleRate;
    final estimated =
        samples ??
        source.duration.inMicroseconds * rate / Duration.microsecondsPerSecond;
    final sampleBytes = encoding?.encoder == 'pcm_s24le' ? 3 : 2;
    if (format == AudioFormat.wav &&
        estimated.ceil() * channels * sampleBytes >= 0xffffffff - 1024) {
      throw const FormatException('El fragmento supera el límite de WAV.');
    }
    cancellation?.check();
    final job = await workspace.createTemp('spincut-export-');
    final partial = File('${job.path}/parcial.${format.extension}');
    try {
      await commands.execute(
        [
          ..._localDecode(input, inputWindow: window.arguments),
          if (onPosition != null) ...['-stats_period', '0.2', '-stats'],
          '-af',
          [
            if (bounds != null)
              'atrim=start_sample=${bounds.start - window.skippedFrames}:'
                  'end_sample=${bounds.end - window.skippedFrames}',
            'asetpts=N/SR/TB',
          ].join(','),
          '-c:a',
          encoding?.encoder ?? format.encoder,
          ...(encoding?.arguments ?? format.options),
          '-f',
          format.muxer,
          partial.path,
        ],
        cancellation: cancellation,
        onPosition: onPosition,
      );
      cancellation?.check();
      onValidating?.call();
      await _validate(
        partial,
        cancellation,
        channels: channels,
        rate: rate,
        expectedSamples: samples,
        tolerance: _sampleTolerance(format, rate, source),
      );
      // El resultado solo se publica tras una decodificación completa.
      return await partial.rename('${job.path}/recorte.${format.extension}');
    } catch (_) {
      await job.delete(recursive: true);
      rethrow;
    }
  }

  ({List<String> arguments, int skippedFrames}) _pcmWindow(
    AudioInfo source,
    ({int start, int end})? bounds,
  ) {
    // Solo PCM lineal en WAV permite traducir segundos enteros a muestras
    // sin depender de paquetes comprimidos, marcas de edición ni relleno.
    if (bounds == null ||
        source.container != 'wav' ||
        !_linearWavCodecs.contains(source.codec) ||
        source.duration < _pcmWindowThreshold) {
      return (arguments: const [], skippedFrames: 0);
    }
    final rate = source.sampleRate;
    final start = bounds.start ~/ rate;
    final end = (bounds.end + rate - 1) ~/ rate;
    return (
      arguments: ['-ss', '$start', '-t', '${end - start + 1}'],
      skippedFrames: start * rate,
    );
  }

  static const _linearWavCodecs = {
    'pcm_u8',
    'pcm_s16le',
    'pcm_s24le',
    'pcm_s32le',
    'pcm_f32le',
    'pcm_f64le',
  };

  int _sampleTolerance(AudioFormat format, int rate, AudioInfo source) =>
      switch (format) {
        AudioFormat.wav ||
        AudioFormat.flac => rate == source.sampleRate ? 0 : 1,
        AudioFormat.mp3 => 3 * 1152,
        AudioFormat.aac => 2 * 1024,
        AudioFormat.ogg => 4096,
        AudioFormat.opus => 2 * 960,
      };

  Future<void> _validate(
    File file,
    ExportCancellation? cancellation, {
    required int channels,
    required int rate,
    required double? expectedSamples,
    required int tolerance,
  }) async {
    cancellation?.check();
    final result = await inspect(file);
    if (result.sampleRate != rate || result.channels != channels) {
      throw const FormatException(
        'El codificador cambió la frecuencia o los canales.',
      );
    }
    final actual =
        (result.duration.inMicroseconds * rate / Duration.microsecondsPerSecond)
            .round();
    if (expectedSamples != null &&
        (actual - expectedSamples.round()).abs() > tolerance) {
      throw const FormatException(
        'La duración del resultado no corresponde al intervalo.',
      );
    }
    await commands.execute([
      '-nostdin',
      '-v',
      'error',
      '-xerror',
      ..._inputPolicy,
      '-i',
      file.path,
      ..._firstAudio,
      '-f',
      'null',
      '-',
    ], cancellation: cancellation);
    cancellation?.check();
  }
}
