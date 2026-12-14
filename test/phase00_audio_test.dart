import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:spin_cut_studio/phase00/audio_engine.dart';
import 'package:spin_cut_studio/phase00/ffmpeg_audio.dart';
import 'package:spin_cut_studio/phase00/waveform.dart';

import 'support/audio_fixture.dart';
import 'support/audio_validation.dart';

void main() {
  test('Convierte un intervalo semiabierto de milisegundos a muestras', () {
    const source = (
      codec: 'pcm_s16le',
      container: 'wav',
      channels: 2,
      sampleRate: fixtureRate,
      duration: Duration(seconds: 10),
    );
    expect(fixtureRange.samples(source), (start: rangeStart, end: rangeEnd));
    for (final invalid in const [
      AudioRange(Duration.zero, Duration.zero),
      AudioRange(Duration(milliseconds: -1), Duration(seconds: 1)),
      AudioRange(Duration(seconds: 2), Duration(seconds: 1)),
      AudioRange(Duration(seconds: 9), Duration(seconds: 11)),
    ]) {
      expect(() => invalid.samples(source), throwsFormatException);
    }
  });

  test(
    'Conserva los extremos de un bloque final incompleto al reducir niveles',
    () async {
      final work = await Directory.systemTemp.createTemp('spincut-wave-test-');
      addTearDown(() => work.delete(recursive: true));
      final file = File('${work.path}/onda.pcm');
      await file.writeAsBytes([
        ...List.filled(Waveform.detailSize * 2, 0),
        0, 0x80, // -32768, little endian.
        0xff, 0x7f, // 32767, little endian.
      ]);
      final wave = await Waveform.read(file.path, fixtureRate);
      expect(wave.sampleCount, Waveform.detailSize + 2);
      expect(wave.detail, [(min: 0, max: 0), (min: -32768, max: 32767)]);
      expect(wave.overview, [(min: -32768, max: 32767)]);
    },
  );

  test('Limpia el archivo parcial cuando falla la escritura', () async {
    final work = await Directory.systemTemp.createTemp('spincut-write-test-');
    addTearDown(() => work.delete(recursive: true));
    final input = await File('${work.path}/original.wav').writeAsBytes([7]);
    const source = (
      codec: 'pcm_s16le',
      container: 'wav',
      channels: 2,
      sampleRate: fixtureRate,
      duration: Duration(seconds: 10),
    );
    const engine = FfmpegAudio(_FailedWrite());
    await expectLater(
      engine.export(
        input: input,
        source: source,
        range: fixtureRange,
        format: AudioFormat.wav,
        workspace: work,
      ),
      throwsA(isA<FileSystemException>()),
    );
    expect(await work.list().map((entry) => entry.path).toList(), [input.path]);
    expect(await input.readAsBytes(), [7]);
  });

  final tools = Platform.environment['SPINCUT_FFMPEG_BIN_DIR'];
  test(
    'PoC con FFmpeg de escritorio',
    () async {
      final work = await Directory.systemTemp.createTemp(
        'spincut-validation-host-',
      );
      addTearDown(() => work.delete(recursive: true));
      await validateAudio(_ProcessCommands(tools!), work);
    },
    skip: tools == null
        ? 'Configura SPINCUT_FFMPEG_BIN_DIR con ffmpeg y ffprobe.'
        : false,
  );
}

class _FailedWrite implements AudioCommands {
  const _FailedWrite();

  @override
  Future<String> probe(List<String> arguments) =>
      throw StateError('Una salida parcial no debe validarse.');

  @override
  Future<String> execute(
    List<String> arguments, {
    ExportCancellation? cancellation,
    void Function(Duration)? onPosition,
  }) async {
    final path = arguments.last;
    await File(path).writeAsBytes([1, 2, 3]);
    throw FileSystemException(
      'Espacio insuficiente',
      path,
      const OSError('ENOSPC', 28),
    );
  }
}

class _ProcessCommands implements AudioCommands {
  const _ProcessCommands(this.directory);

  final String directory;

  @override
  Future<String> probe(List<String> arguments) => _run('ffprobe', arguments);

  @override
  Future<String> execute(
    List<String> arguments, {
    ExportCancellation? cancellation,
    void Function(Duration)? onPosition,
  }) {
    cancellation?.check();
    return _run('ffmpeg', arguments);
  }

  Future<String> _run(String program, List<String> arguments) async {
    final result = await Process.run('$directory/$program', arguments);
    if (result.exitCode != 0) {
      throw FormatException('$program: ${result.stderr}');
    }
    return program == 'ffprobe'
        ? '${result.stdout}'
        : '${result.stdout}\n${result.stderr}';
  }
}
