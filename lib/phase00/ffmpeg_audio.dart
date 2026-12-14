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

  Future<File> export({
    required File input,
    required AudioInfo source,
    required AudioRange range,
    required AudioFormat format,
    required Directory workspace,
    ExportCancellation? cancellation,
    void Function(Duration)? onPosition,
  }) async {
    final bounds = range.samples(source);
    final job = await workspace.createTemp('export-');
    final partial = File('${job.path}/parcial.${format.extension}');
    try {
      await commands.execute(
        [
          '-nostdin',
          '-v',
          'error',
          '-xerror',
          ..._inputPolicy,
          '-i',
          input.path,
          ..._firstAudio,
          '-af',
          'atrim=start_sample=${bounds.start}:'
              'end_sample=${bounds.end},asetpts=N/SR/TB',
          '-c:a',
          format.encoder,
          ...format.options,
          '-f',
          format.muxer,
          partial.path,
        ],
        cancellation: cancellation,
        onPosition: onPosition,
      );
      await _validate(partial, source, cancellation);
      // El resultado solo se publica tras una decodificación completa.
      return await partial.rename('${job.path}/recorte.${format.extension}');
    } catch (_) {
      await job.delete(recursive: true);
      rethrow;
    }
  }

  Future<void> _validate(
    File file,
    AudioInfo source,
    ExportCancellation? cancellation,
  ) async {
    cancellation?.check();
    final result = await inspect(file);
    if (result.sampleRate != source.sampleRate ||
        result.channels != source.channels) {
      throw const FormatException(
        'El codificador cambió la frecuencia o los canales.',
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
