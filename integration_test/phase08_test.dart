import 'dart:async';
import 'dart:io';

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:path_provider/path_provider.dart';
import 'package:spin_cut_studio/audio_engine/audio_engine.dart';
import 'package:spin_cut_studio/audio_engine/ffmpeg_audio.dart';
import 'package:spin_cut_studio/audio_engine/just_audio_preview.dart';
import 'package:spin_cut_studio/audio_engine/waveform/waveform_service.dart';

import '../test/support/audio_fixture.dart';

const _audio = FfmpegAudio(KitAudioCommands());

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets(
    'Un recorte tardío de WAV grande conserva exactamente las muestras',
    (_) async {
      final work = await _workspace();
      final file = File('${work.path}/large.wav');
      await _audio.commands.execute([
        '-v',
        'error',
        '-f',
        'lavfi',
        '-i',
        'sine=frequency=437.123:sample_rate=48000:duration=600',
        '-ac',
        '2',
        '-c:a',
        'pcm_s16le',
        file.path,
      ]);
      final source = await _audio.inspect(file);
      const range = AudioRange(
        Duration(microseconds: 594123456),
        Duration(microseconds: 597864005),
      );
      final reference = (
        codec: source.codec,
        container: 'reference',
        channels: source.channels,
        sampleRate: source.sampleRate,
        duration: source.duration,
      );
      final elapsed = Stopwatch()..start();
      final baseline = await _audio.export(
        input: file,
        source: reference,
        range: range,
        format: AudioFormat.wav,
        workspace: work,
      );
      final baselineMs = elapsed.elapsedMilliseconds;
      elapsed.reset();
      final result = await _audio.export(
        input: file,
        source: source,
        range: range,
        format: AudioFormat.wav,
        workspace: work,
      );
      final optimizedMs = elapsed.elapsedMilliseconds;
      expect(await result.readAsBytes(), await baseline.readAsBytes());
      debugPrint(
        'FASE08 WAV ${await file.length()} bytes: referencia $baselineMs ms, ventana $optimizedMs ms.',
      );
    },
  );

  testWidgets(
    'Cancela una onda larga, limpia sus temporales y permite reintentar',
    (_) async {
      final work = await _workspace();
      final owner = await Directory('${work.path}/track').create();
      final source = File('${owner.path}/source.flac');
      await _audio.commands.execute([
        '-v',
        'error',
        '-f',
        'lavfi',
        '-i',
        'sine=frequency=440:sample_rate=8000:duration=3600',
        '-ac',
        '2',
        '-c:a',
        'flac',
        source.path,
      ]);
      final info = await _audio.inspect(source);
      const service = WaveformService(_audio);
      final token = ExportCancellation();
      await expectLater(
        service.load(
          source: source,
          owner: owner,
          info: info,
          cancellation: token,
          onProgress: (_) => unawaited(token.cancel()),
        ),
        throwsA(isA<AudioCancelled>()),
      );
      expect(await work.list().length, 1);
      expect(await owner.list().length, 1);

      final elapsed = Stopwatch()..start();
      int? firstMs;
      final peaks = await service.load(
        source: source,
        owner: owner,
        info: info,
        cancellation: ExportCancellation(),
        onProgress: (_) => firstMs ??= elapsed.elapsedMilliseconds,
      );
      final durationMs = elapsed.elapsedMilliseconds;
      expect(firstMs, isNotNull);
      expect(peaks.frames, 28800000);
      final last = await peaks.read(28792000, 28800000, 320);
      expect(last.values, isNotEmpty);
      final bytes = await peaks.directory
          .list()
          .where((entry) => entry is File)
          .asyncMap((entry) => (entry as File).length())
          .fold(0, (sum, size) => sum + size);
      debugPrint(
        'FASE08 FLAC 1 h estéreo: primer pico $firstMs ms, completo $durationMs ms, caché $bytes bytes.',
      );
    },
  );

  testWidgets(
    'Suspender conserva la posición y volver no reanuda automáticamente',
    (tester) async {
      final work = await _workspace();
      final file = File('${work.path}/track.wav');
      await writeFixture(file);
      final player = JustAudioPreview();
      addTearDown(player.close);
      await player.load(file);
      await player.seek(const Duration(seconds: 2));
      final advanced = player.positions.firstWhere(
        (pos) => pos.inMilliseconds > 2150,
      );
      unawaited(player.play());
      await advanced.timeout(const Duration(seconds: 8));
      final binding = tester.binding;
      binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
      binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
      try {
        await player.play().timeout(
          const Duration(seconds: 8),
        ); // Espera la liberación del decodificador.
        expect(player.playback.playing, isFalse);
      } finally {
        binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
        binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
        binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      }
      final position = player.position;
      expect(position.inMilliseconds, greaterThan(2150));
      expect(player.playback.playing, isFalse);
      final playing = player.positions.firstWhere(
        (pos) => pos > position + const Duration(milliseconds: 100),
      );
      unawaited(player.play());
      await playing.timeout(const Duration(seconds: 8));
      await player.pause();
    },
  );
}

Future<Directory> _workspace() async {
  final work = await (await getTemporaryDirectory()).createTemp(
    'spincut-phase08-test-',
  );
  addTearDown(() => work.delete(recursive: true));
  return work;
}
