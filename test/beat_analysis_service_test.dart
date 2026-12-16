import 'dart:async';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:spin_cut_studio/audio_engine/advanced_audio.dart';
import 'package:spin_cut_studio/audio_engine/audio_engine.dart';
import 'package:spin_cut_studio/audio_engine/beat_analysis_service.dart';
import 'package:spin_cut_studio/audio_engine/ffmpeg_audio.dart';

void main() {
  test(
    'Cancelar no publica caché y retira el temporal de decodificación',
    () async {
      final root = await Directory.systemTemp.createTemp('beat-cancel-');
      addTearDown(() => root.delete(recursive: true));
      final owner = await Directory('${root.path}/track').create();
      final source = await File('${owner.path}/audio.wav')
          .writeAsString('fuente');
      final commands = _PendingDecode();
      final service = BeatAnalysisService(AdvancedAudio(FfmpegAudio(commands)));
      final cancellation = ExportCancellation();
      final pending = service.analyze(source, owner, cancellation);
      final cancelled = expectLater(pending, throwsA(isA<AudioCancelled>()));
      await commands.started.future;
      await cancellation.cancel();
      await cancelled;
      expect(await service.cached(source, owner), isNull);
      expect(await root.list().map((entry) => entry.path).toList(), [
        owner.path,
      ]);
      expect(await source.readAsString(), 'fuente');
    },
  );
}

class _PendingDecode implements AudioCommands {
  final started = Completer<void>();

  @override
  Future<String> execute(
    List<String> arguments, {
    ExportCancellation? cancellation,
    void Function(Duration)? onPosition,
  }) async {
    final stopped = Completer<void>();
    await File(arguments.last).writeAsString('parcial');
    await cancellation!.attach(() async => stopped.complete());
    started.complete();
    await stopped.future;
    cancellation.detach();
    cancellation.check();
    return '';
  }

  @override
  Future<String> probe(List<String> arguments) => throw UnimplementedError();
}
