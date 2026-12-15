import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/foundation.dart' show debugPrint;
import 'package:flutter_test/flutter_test.dart';
import 'package:spin_cut_studio/phase00/audio_engine.dart';
import 'package:spin_cut_studio/phase00/ffmpeg_audio.dart';
import 'package:spin_cut_studio/phase00/waveform.dart';

import 'audio_fixture.dart';

Future<void> validateAudio(
  AudioCommands commands,
  Directory work, {
  AudioPreview? preview,
}) async {
  final engine = FfmpegAudio(commands);
  final info = await engine.capabilities();
  for (final format in AudioFormat.standard) {
    expect(info, contains(format.encoder));
    expect(info, contains(format.muxer));
  }
  if (preview != null) {
    expect(info, isNot(contains('--enable-gpl')));
    expect(info, isNot(contains('--enable-nonfree')));
  }

  final file = File('${work.path}/entrada ü de prueba.wav');
  await writeFixture(file);
  final original = await file.readAsBytes();
  final source = await engine.inspect(file);
  expect(source.codec, 'pcm_s16le');
  expect(source.channels, fixtureChannels);
  expect(source.sampleRate, fixtureRate);
  expect(source.duration, const Duration(seconds: 10));
  await _validateWave(engine, file, work);
  await _validateInputs(engine, file, work, preview);

  if (preview != null) {
    await _validateLoop(preview, file);
  }

  final expected = ByteData.sublistView(
    original,
    44 + rangeStart * 4,
    44 + rangeEnd * 4,
  );
  for (final format in AudioFormat.standard) {
    final elapsed = Stopwatch()..start();
    final result = await engine.export(
      input: file,
      source: source,
      range: fixtureRange,
      format: format,
      workspace: work,
    );
    final decoded = File('${work.path}/decode-${format.extension}.pcm');
    await commands.execute([
      '-v',
      'error',
      '-i',
      result.path,
      '-f',
      's16le',
      '-c:a',
      'pcm_s16le',
      decoded.path,
    ]);
    _validateOutput(format, expected, await decoded.readAsBytes());
    await preview?.load(result);
    debugPrint(
      'FASE00 ${format.name}: ${elapsed.elapsedMilliseconds} ms exportar, decodificar y verificar',
    );
  }
  expect(await file.readAsBytes(), original);
  await _validateCancellation(engine, file, source, work);
  await _validateLongInput(engine, work, native: preview != null);
}

Future<void> _validateLoop(AudioPreview preview, File file) async {
  const clip = AudioRange(
    Duration(milliseconds: 1237),
    Duration(milliseconds: 1637),
  );
  await preview.load(file);
  await preview.setLoop(true);
  await preview.select(clip);
  final positions = <Duration>[];
  final subscription = preview.positions.listen(positions.add);
  try {
    final playback = preview.play();
    await Future<void>.delayed(const Duration(milliseconds: 1100));
    await preview.pause();
    await playback;
  } finally {
    await subscription.cancel();
    await preview.setLoop(false);
  }
  expect(
    positions.any((position) => position > const Duration(milliseconds: 220)),
    isTrue,
  );
  expect(
    positions.every(
      (position) => position <= const Duration(milliseconds: 450),
    ),
    isTrue,
  );
  expect(
    Iterable<int>.generate(positions.length - 1).any(
      (index) =>
          positions[index] - positions[index + 1] >
          const Duration(milliseconds: 150),
    ),
    isTrue,
  );
  debugPrint(
    'FASE00 reproducción: ${positions.length} posiciones relativas y retorno de bucle',
  );
}

Future<void> _validateLongInput(
  FfmpegAudio engine,
  Directory work, {
  required bool native,
}) async {
  final file = File('${work.path}/hora.flac');
  await engine.commands.execute([
    '-v',
    'error',
    '-f',
    'lavfi',
    '-i',
    'anullsrc=r=48000:cl=mono',
    '-t',
    '3600',
    '-c:a',
    'flac',
    file.path,
  ]);
  final source = await engine.inspect(file);
  final elapsed = Stopwatch()..start();
  final pcm = File('${work.path}/hora-forma.pcm');
  await engine.decodeWaveform(file, pcm, source.sampleRate);
  final wave = await Waveform.read(pcm.path, source.sampleRate);
  expect(
    wave.sampleCount,
    source.sampleRate * FfmpegAudio.waveformLimit.inSeconds,
  );
  debugPrint(
    'FASE00 onda 60 s de pista de 1 h: ${elapsed.elapsedMilliseconds} ms, '
    'PCM ${await pcm.length()} bytes, RSS ${ProcessInfo.currentRss} bytes',
  );
  elapsed.reset();
  const tail = AudioRange(
    Duration(minutes: 59, seconds: 55),
    Duration(minutes: 59, seconds: 58),
  );
  final result = await engine.export(
    input: file,
    source: source,
    range: tail,
    workspace: work,
    format: AudioFormat.wav,
  );
  expect((await engine.inspect(result)).duration, const Duration(seconds: 3));
  debugPrint(
    'FASE00 recorte minuto 59: ${elapsed.elapsedMilliseconds} ms; RSS ${ProcessInfo.currentRss} bytes',
  );
  if (native) await _cancelAfterProgress(engine, file, source, work);
}

Future<void> _cancelAfterProgress(
  FfmpegAudio engine,
  File file,
  AudioInfo source,
  Directory work,
) async {
  final previous = await work.list().length;
  final cancellation = ExportCancellation();
  final cancelled = Completer<void>();
  await expectLater(
    engine.export(
      input: file,
      source: source,
      range: AudioRange(Duration.zero, source.duration),
      format: AudioFormat.wav,
      workspace: work,
      cancellation: cancellation,
      onPosition: (position) {
        if (position > Duration.zero && !cancelled.isCompleted) {
          cancelled.complete(cancellation.cancel());
        }
      },
    ),
    throwsA(isA<AudioCancelled>()),
  );
  await cancelled.future;
  expect(await work.list().length, previous);
  debugPrint('FASE00 cancelación tras recibir progreso: parcial eliminado');
}

Future<void> _validateWave(
  FfmpegAudio engine,
  File file,
  Directory work,
) async {
  final pcm = File('${work.path}/wave.pcm');
  final elapsed = Stopwatch()..start();
  await engine.decodeWaveform(file, pcm, fixtureRate);
  final wave = await Waveform.read(pcm.path, fixtureRate);
  expect(wave.sampleCount, fixtureFrames);
  expect(wave.detail, hasLength((fixtureFrames / Waveform.detailSize).ceil()));
  expect(
    wave.overview,
    hasLength((fixtureFrames / Waveform.overviewSize).ceil()),
  );
  final index = rangeStart ~/ Waveform.overviewSize;
  expect(wave.overview[index].min, lessThan(-20000));
  expect(wave.overview[index].max, greaterThan(20000));
  debugPrint(
    'FASE00 onda 10 s: ${elapsed.elapsedMilliseconds} ms, PCM ${await pcm.length()} bytes',
  );
}

Future<void> _validateInputs(
  FfmpegAudio engine,
  File file,
  Directory work,
  AudioPreview? preview,
) async {
  const inputs = [
    ('mp3', 'libmp3lame', 'mp3', ['-q:a', '2'], 'mp3'),
    ('m4a', 'aac', 'mp4', <String>[], 'aac'),
    ('aac', 'aac', 'adts', <String>[], 'aac'),
    ('flac', 'flac', 'flac', <String>[], 'flac'),
    ('ogg', 'libvorbis', 'ogg', <String>[], 'vorbis'),
  ];
  for (final (extension, codec, muxer, options, expected) in inputs) {
    final input = File('${work.path}/import.$extension');
    await engine.commands.execute([
      '-v',
      'error',
      '-i',
      file.path,
      '-c:a',
      codec,
      ...options,
      '-f',
      muxer,
      input.path,
    ]);
    expect((await engine.inspect(input)).codec, expected);
    await engine.commands.execute([
      '-v',
      'error',
      '-xerror',
      '-i',
      input.path,
      '-f',
      'null',
      '-',
    ]);
    if (preview != null) {
      try {
        await preview.load(input);
        debugPrint('FASE00 entrada $extension: FFmpeg y reproductor aceptan');
      } catch (error) {
        // Esta excepción se registra en la matriz: no invalida el soporte de FFmpeg.
        debugPrint(
          'FASE00 entrada $extension: FFmpeg acepta; reproductor: $error',
        );
      }
    }
  }
  final invalid = File('${work.path}/dañado.wav');
  await invalid.writeAsString('RIFF');
  await expectLater(engine.inspect(invalid), throwsFormatException);
}

void _validateOutput(AudioFormat format, ByteData expected, Uint8List samples) {
  final frames = samples.length ~/ 4;
  if (format == AudioFormat.wav || format == AudioFormat.flac) {
    expect(
      samples,
      expected.buffer.asUint8List(
        expected.offsetInBytes,
        expected.lengthInBytes,
      ),
    );
    debugPrint('FASE00 ${format.name}: $frames muestras/canal, PCM idéntico');
    return;
  }
  final tolerance = format == AudioFormat.mp3 ? 1152 : 1024;
  expect((frames - sampleCount).abs(), lessThanOrEqualTo(tolerance));
  final actual = ByteData.sublistView(samples);
  final lags = <int>[];
  for (final marker in markerFrames) {
    final result = correlate(expected, actual, marker - rangeStart, tolerance);
    expect(result.correlation, greaterThan(0.8));
    lags.add(result.lag);
  }
  expect((lags[0] - lags[1]).abs(), lessThanOrEqualTo(2));
  debugPrint(
    'FASE00 ${format.name}: $frames muestras/canal, desfases $lags muestras',
  );
}

Future<void> _validateCancellation(
  FfmpegAudio engine,
  File file,
  AudioInfo source,
  Directory work,
) async {
  final previous = await work.list().length;
  final cancellation = ExportCancellation();
  await cancellation.cancel();
  await expectLater(
    engine.export(
      input: file,
      source: source,
      range: fixtureRange,
      format: AudioFormat.wav,
      workspace: work,
      cancellation: cancellation,
    ),
    throwsA(isA<AudioCancelled>()),
  );
  expect(await work.list().length, previous);
}
