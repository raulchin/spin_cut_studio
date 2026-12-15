import 'dart:async';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:spin_cut_studio/audio_engine/audio_engine.dart';
import 'package:spin_cut_studio/audio_engine/ffmpeg_audio.dart';
import 'package:spin_cut_studio/editor/application/cut_controller.dart';
import 'package:spin_cut_studio/library/domain/imported_track.dart';

import 'support/fake_track_player.dart';

void main() {
  test(
    'Los marcadores no se cruzan y el rango respeta las muestras decodificadas',
    () {
      final cut = CutController(
        _track(Directory('sin uso')),
        FfmpegAudio(_Commands()),
        _noPlayer,
      );
      addTearDown(cut.dispose);
      expect(
        cut.setRange(const Duration(seconds: 2), const Duration(seconds: 1)),
        isFalse,
      );
      cut.moveMarker(start: true, position: const Duration(seconds: 12));
      expect(cut.range.start, const Duration(milliseconds: 9999));
      cut.useDecodedLength(48000 * 9);
      expect(cut.range.start, Duration.zero);
      expect(cut.range.end, const Duration(seconds: 9));
      cut.moveMarker(start: false, position: const Duration(milliseconds: -20));
      expect(cut.range.end, const Duration(milliseconds: 1));
      expect(
        cut.setRange(Duration.zero, const Duration(microseconds: 1)),
        isFalse,
      );
    },
  );

  test(
    'Cancelar elimina el temporal parcial y conserva la posición original',
    () async {
      final work = await Directory.systemTemp.createTemp('spincut-cut-test-');
      addTearDown(() => work.delete(recursive: true));
      final track = _track(await Directory('${work.path}/track').create());
      addTearDown(track.close);
      await track.player.seek(const Duration(milliseconds: 2345));
      final commands = _Commands();
      final cut = CutController(track, FfmpegAudio(commands), _noPlayer);
      addTearDown(cut.dispose);
      final pending = cut.listen();
      await commands.started.future;
      expect(cut.rendering, isTrue);
      await cut.cancel();
      await pending;
      expect(await work.list().length, 1);
      expect(cut.failed, isFalse);
      expect(cut.preview, isNull);
      expect(cut.editable, isTrue);
      expect(track.player.position, const Duration(milliseconds: 2345));
    },
  );
}

ImportedTrack _track(Directory directory) => ImportedTrack(
  name: 'pista.wav',
  info: (
    codec: 'pcm_s16le',
    container: 'wav',
    channels: 2,
    sampleRate: 48000,
    duration: const Duration(seconds: 10),
  ),
  player: FakeTrackPlayer(),
  directory: directory,
  source: File('${directory.path}/pista.wav'),
  usesPlaybackCopy: false,
);

Never _noPlayer() => throw StateError('No debe abrirse un recorte incompleto.');

class _Commands implements AudioCommands {
  final started = Completer<void>();

  @override
  Future<String> execute(
    List<String> arguments, {
    ExportCancellation? cancellation,
    void Function(Duration)? onPosition,
  }) async {
    final aborted = Completer<void>();
    await File(arguments.last).writeAsBytes([1, 2]);
    await cancellation!.attach(() async => aborted.complete());
    started.complete();
    await aborted.future;
    cancellation.check();
    return '';
  }

  @override
  Future<String> probe(List<String> arguments) =>
      throw StateError('Recorte incompleto.');
}
