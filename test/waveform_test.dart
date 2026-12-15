import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:spin_cut_studio/audio_engine/audio_engine.dart';
import 'package:spin_cut_studio/audio_engine/ffmpeg_audio.dart';
import 'package:spin_cut_studio/audio_engine/waveform/waveform_service.dart';
import 'package:spin_cut_studio/editor/presentation/waveform_viewport.dart';

const _info = (
  codec: 'pcm_s16le',
  container: 'wav',
  channels: 2,
  sampleRate: 48000,
  duration: Duration(milliseconds: 10),
);

void main() {
  test('Conserva los extremos por canal entre segmentos y niveles', () async {
    final work = await _workspace();
    final commands = _SegmentCommands();
    final service = WaveformService(FfmpegAudio(commands));
    final owner = await Directory('${work.path}/track').create();
    final source = File('${owner.path}/source.wav');

    Future<void> verify() async {
      final cache = await service.load(
        source: source,
        owner: owner,
        info: _info,
        cancellation: ExportCancellation(),
        onProgress: (_) {},
      );
      expect(cache.frames, 257);
      final detail = await cache.read(0, 257, 5);
      expect(detail.framesPerPeak, 64);
      expect(detail.values.take(4), [-300, 900, -2900, 1700]);
      expect(detail.values.skip(16), [800, 800, -750, -750]);
      final overview = await cache.read(0, 257, 1);
      expect(overview.framesPerPeak, 256);
      expect(overview.values, [-300, 900, -2900, 1700, 800, 800, -750, -750]);
      final scrolled = await cache.read(256, 257, 1);
      expect(scrolled.firstPeak, 4);
      expect(scrolled.values, [800, 800, -750, -750]);
    }

    await verify();
    await verify();
    expect(commands.decodes, 1);
    expect(await work.list().length, 1);
  });

  test('Una decodificación cancelada no publica caché ni deja PCM', () async {
    final work = await _workspace();
    final owner = await Directory('${work.path}/track').create();
    final cancellation = ExportCancellation();
    final service = WaveformService(FfmpegAudio(_SegmentCommands(abort: true)));
    await expectLater(
      service.load(
        source: File('${owner.path}/source.wav'),
        owner: owner,
        info: _info,
        cancellation: cancellation,
        onProgress: (_) {},
      ),
      throwsA(isA<AudioCancelled>()),
    );
    expect(await owner.list().isEmpty, isTrue);
    expect(await work.list().length, 1);
  });

  test('El zoom mantiene el ancla y el desplazamiento respeta los bordes', () {
    const full = WaveformViewport(0, 480000);
    final zoom = full.transform(
      total: 480000,
      width: 300,
      from: 100,
      to: 100,
      scale: 2,
    );
    expect(zoom.start + zoom.length / 3, 160000);
    final pan = zoom.transform(
      total: 480000,
      width: 300,
      from: 250,
      to: -100,
      scale: 1,
    );
    expect(pan.end, 480000);
    final close = pan.transform(
      total: 480000,
      width: 300,
      from: 150,
      to: 150,
      scale: 1000,
    );
    expect(close.length, 19200);
  });
}

Future<Directory> _workspace() async {
  final work = await Directory.systemTemp.createTemp('spincut-wave-test-');
  addTearDown(() => work.delete(recursive: true));
  return work;
}

class _SegmentCommands implements AudioCommands {
  _SegmentCommands({this.abort = false});

  final bool abort;
  int decodes = 0;

  @override
  Future<String> execute(
    List<String> arguments, {
    ExportCancellation? cancellation,
    void Function(Duration)? onPosition,
  }) async {
    decodes++;
    final folder = File(arguments.last).parent.path;
    final pcm = ByteData(257 * 4);
    for (final (frame, left, right) in [
      (5, -300, 1700),
      (45, 900, -2900),
      (256, 800, -750),
    ]) {
      pcm.setInt16(frame * 4, left, Endian.little);
      pcm.setInt16(frame * 4 + 2, right, Endian.little);
    }
    await File('$folder/00000000.pcm')
        .writeAsBytes(pcm.buffer.asUint8List(0, 124));
    if (abort) {
      await cancellation!.cancel();
      cancellation.check();
    }
    await File('$folder/00000001.pcm')
        .writeAsBytes(pcm.buffer.asUint8List(124));
    return '';
  }

  @override
  Future<String> probe(List<String> arguments) => throw UnimplementedError();
}
