import 'dart:async';
import 'dart:io';

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:spin_cut_studio/audio_engine/audio_engine.dart';
import 'package:spin_cut_studio/audio_engine/encoding_options.dart';
import 'package:spin_cut_studio/audio_engine/ffmpeg_audio.dart';
import 'package:spin_cut_studio/export/application/export_controller.dart';
import 'package:spin_cut_studio/export/data/export_destination.dart';
import 'package:spin_cut_studio/library/domain/imported_track.dart';

import 'support/fake_track_player.dart';

void main() {
  test('Valida nombres y limita las opciones por codificador', () {
    expect(exportFilename(' mezcla.WAV ', AudioFormat.wav), 'mezcla.wav');
    expect(
      () => exportFilename('../origen', AudioFormat.wav),
      throwsFormatException,
    );
    expect(
      () => exportFilename('.mp3', AudioFormat.mp3),
      throwsFormatException,
    );
    expect(AudioFormat.mp3.qualities(16000), isNot(contains(320)));
    expect(AudioFormat.opus.sampleRates(44100), [48000]);
    expect(
      () => const EncodingOptions(
        format: AudioFormat.opus,
        sampleRate: 44100,
        channels: 2,
        quality: 96,
      ).validate(_source),
      throwsFormatException,
    );
  });

  test(
    'Exporta el intervalo original, valida, y permite guardar y compartir',
    () async {
      final commands = _Commands();
      final destination = _Destination();
      final job = await _job(commands, destination);
      expect(job.formats, [AudioFormat.wav]);
      final stages = <ExportStage?>[];
      job.addListener(() => stages.add(job.stage));
      final exporting = job.render('mezcla', _monoWav);
      await commands.started.future;
      expect(job.progress, .25);
      commands.finish.complete();
      await exporting;
      expect(stages, contains(ExportStage.validating));
      expect(
        commands.arguments,
        contains('atrim=start_sample=48000:end_sample=96000,asetpts=N/SR/TB'),
      );
      expect(
        commands.arguments,
        containsAllInOrder(['-c:a', 'pcm_s24le', '-ar', '44100', '-ac', '1']),
      );
      expect(job.result!.file.uri.pathSegments.last, 'mezcla.wav');
      await job.save();
      expect(job.savedName, 'mezcla.wav');
      await job.share(const Rect.fromLTWH(0, 0, 32, 32));
      expect(destination.calls, ['save:audio/wav:5', 'share:audio/wav:5']);
      expect(await job.track.source!.readAsBytes(), [7]);
    },
  );

  test(
    'Cancelar limpia parciales, y quedarse sin espacio da un error específico',
    () async {
      final commands = _Commands();
      final job = await _job(commands, _Destination());
      final exporting = job.render('cancelado', _monoWav);
      await commands.started.future;
      await job.cancel();
      await exporting;
      expect(job.cancelled, isTrue);
      expect(job.result, isNull);
      expect(await job.track.directory.parent.list().length, 1);

      commands.noSpace = true;
      await job.render('sin espacio', _monoWav);
      expect(job.failure, ExportFailure.noSpace);
      expect(await job.track.directory.parent.list().length, 1);
    },
  );
}

const _source = (
  codec: 'pcm_s16le',
  container: 'wav',
  channels: 2,
  sampleRate: 48000,
  duration: Duration(seconds: 3),
);
const _monoWav = EncodingOptions(
  format: AudioFormat.wav,
  sampleRate: 44100,
  channels: 1,
  quality: 24,
);

Future<ExportController> _job(
  _Commands commands,
  ExportDestination destination,
) async {
  final work = await Directory.systemTemp.createTemp('spincut-export-test-');
  final directory = await Directory('${work.path}/track').create();
  final track = ImportedTrack(
    source: await File('${directory.path}/origen.wav').writeAsBytes([7]),
    directory: directory,
    name: 'origen.wav',
    player: FakeTrackPlayer(),
    info: _source,
    usesPlaybackCopy: false,
  );
  final controller = ExportController(
    track: track,
    range: const AudioRange(Duration(seconds: 1), Duration(seconds: 2)),
    audio: FfmpegAudio(commands),
    destination: destination,
  );
  addTearDown(() async {
    controller.dispose();
    await track.close();
    if (await work.exists()) await work.delete(recursive: true);
  });
  await controller.loadFormats();
  return controller;
}

class _Commands implements AudioCommands {
  final started = Completer<void>();
  final finish = Completer<void>();
  List<String> arguments = [];
  bool noSpace = false;

  @override
  Future<String> execute(
    List<String> arguments, {
    ExportCancellation? cancellation,
    void Function(Duration)? onPosition,
  }) async {
    if (arguments.last == '-encoders') {
      return 'Encoders: A....D pcm_s16le PCM A....D libopus Opus';
    }
    if (arguments.last == '-muxers') return '  E wav Waveform';
    if (arguments.last == '-') return '';
    this.arguments = arguments;
    await File(arguments.last).writeAsBytes([5]);
    if (noSpace) {
      throw const FileSystemException(
        'Fallo de escritura',
        '',
        OSError('ENOSPC', 28),
      );
    }
    await cancellation!.attach(() async => finish.complete());
    onPosition!(const Duration(milliseconds: 250));
    started.complete();
    await finish.future;
    cancellation.check();
    return '';
  }

  @override
  Future<String> probe(List<String> arguments) async =>
      '{"streams":[{"codec_name":"pcm_s24le","sample_rate":"44100","channels":1,"duration":"1.0"}],"format":{"format_name":"wav"}}';
}

class _Destination implements ExportDestination {
  final calls = <String>[];

  @override
  Future<String> save(File file, String mimeType) async {
    calls.add('save:$mimeType:${(await file.readAsBytes()).single}');
    return file.uri.pathSegments.last;
  }

  @override
  Future<void> share(File file, String mimeType, Rect origin) async {
    calls.add('share:$mimeType:${(await file.readAsBytes()).single}');
  }
}
