import 'dart:io';

import 'package:ffmpeg_kit_flutter_new_audio/ffmpeg_kit_config.dart';
import 'package:flutter/foundation.dart' show debugPrint;
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:path_provider/path_provider.dart';
import 'package:spin_cut_studio/phase00/ffmpeg_audio.dart';
import 'package:spin_cut_studio/phase00/just_audio_preview.dart';

import '../test/support/audio_fixture.dart';
import '../test/support/audio_validation.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('PoC audio nativa: inspección, ondas, intervalo y exportación', (
    _,
  ) async {
    final preview = JustAudioPreview();
    final work = await (await getTemporaryDirectory()).createTemp(
      'spincut-validation-',
    );
    try {
      await validateAudio(const KitAudioCommands(), work, preview: preview);
    } finally {
      await preview.close();
      await work.delete(recursive: true);
    }
  });

  testWidgets('PoC de transporte PCM por FIFO', (_) async {
    final work = await (await getTemporaryDirectory()).createTemp(
      'spincut-fifo-',
    );
    final pipe = await FFmpegKitConfig.registerNewFFmpegPipe();
    try {
      expect(pipe, isNotNull);
      final input = File('${work.path}/entrada.wav');
      await writeFixture(input);
      final elapsed = Stopwatch()..start();
      final output = File(pipe!);
      final reader = output.openRead().fold<int>(
        0,
        (sum, chunk) => sum + chunk.length,
      );
      final writer = const KitAudioCommands().execute([
        '-nostdin',
        '-v',
        'error',
        '-y',
        '-i',
        input.path,
        '-t',
        '1',
        '-ac',
        '1',
        '-c:a',
        'pcm_s16le',
        '-f',
        's16le',
        output.path,
      ]);
      final result = await Future.wait<Object>([reader, writer])
          .timeout(const Duration(seconds: 10));
      expect(result.first, fixtureRate * sampleBytes);
      debugPrint(
        'FASE00 FIFO PCM mono 1 s: ${result.first} bytes en ${elapsed.elapsedMilliseconds} ms',
      );
    } finally {
      if (pipe != null) await FFmpegKitConfig.closeFFmpegPipe(pipe);
      await work.delete(recursive: true);
    }
  });
}
