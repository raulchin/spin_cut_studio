import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path_provider/path_provider.dart';
import 'package:spin_cut_studio/app/spin_cut_app.dart';
import 'package:spin_cut_studio/audio_engine/audio_engine.dart';
import 'package:spin_cut_studio/audio_engine/ffmpeg_audio.dart';
import 'package:spin_cut_studio/audio_engine/just_audio_preview.dart';
import 'package:spin_cut_studio/audio_engine/waveform/waveform_service.dart';
import 'package:spin_cut_studio/editor/presentation/timeline_painter.dart';
import 'package:spin_cut_studio/library/data/local_library_importer.dart';

import '../test/support/audio_fixture.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  const commands = KitAudioCommands();
  const audio = FfmpegAudio(commands);

  testWidgets('Genera y lee la onda al final de una pista FLAC de una hora', (
    _,
  ) async {
    final work = await _workspace();
    final source = File('${work.path}/larga.flac');
    await commands.execute([
      '-v',
      'error',
      '-f',
      'lavfi',
      '-i',
      'sine=frequency=440:sample_rate=8000:duration=3600',
      '-c:a',
      'flac',
      source.path,
    ]);
    final info = await audio.inspect(source);
    final stopwatch = Stopwatch()..start();
    int? firstUpdate;
    final cache = await const WaveformService(audio).load(
      source: source,
      owner: work,
      info: info,
      cancellation: ExportCancellation(),
      onProgress: (_) => firstUpdate ??= stopwatch.elapsedMilliseconds,
    );
    stopwatch.stop();
    expect(firstUpdate, isNotNull);
    expect(cache.frames, 8000 * 3600);
    final overview = await cache.read(0, cache.frames.toDouble(), 360);
    final tail = await cache.read(
      cache.frames - 8000,
      cache.frames.toDouble(),
      360,
    );
    expect(tail.framesPerPeak, lessThan(overview.framesPerPeak));
    expect(tail.values.first, lessThan(0));
    expect(tail.values.last, greaterThan(0));
    var cacheBytes = 0;
    await for (final entry in cache.directory.list()) {
      cacheBytes += (await entry.stat()).size;
    }
    debugPrint(
      'FASE03 FLAC 1 h: ${stopwatch.elapsedMilliseconds} ms, '
      'primer avance: $firstUpdate ms; $cacheBytes bytes de caché; '
      '${overview.values.length ~/ 2} picos en la vista.',
    );
  });

  testWidgets('Abre la pista de Biblioteca, hace zoom, desplaza y busca', (
    tester,
  ) async {
    final work = await _workspace();
    final source = File('${work.path}/pista.wav');
    await writeFixture(source);
    final importer = LocalLibraryImporter(
      pickDocument: () async =>
          (name: 'pista.wav', path: source.path, read: source.openRead),
      cacheDirectory: () async => work,
      audio: audio,
      createPlayer: JustAudioPreview.new,
    );
    await tester.pumpWidget(SpinCutApp(libraryImporter: importer));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Importar audio'));
    await tester.pumpAndSettle();
    final link = find.text('Editor de audio');
    await tester.ensureVisible(link);
    await tester.tap(link);
    await tester.pumpAndSettle();

    final canvas = find.byWidgetPredicate(
      (widget) => widget is CustomPaint && widget.painter is TimelinePainter,
    );
    TimelinePainter waveform() =>
        tester.widget<CustomPaint>(canvas).painter! as TimelinePainter;
    expect(waveform().view.length, fixtureFrames);
    expect(waveform().slice!.values, isNotEmpty);
    final initialLevel = waveform().slice!.framesPerPeak;
    await tester.tap(find.byTooltip('Acercar'));
    await tester.pumpAndSettle();
    expect(waveform().view.length, fixtureFrames / 2);
    expect(waveform().slice!.framesPerPeak, lessThanOrEqualTo(initialLevel));
    final start = waveform().view.start;
    await tester.drag(canvas, const Offset(-45, 0));
    await tester.pumpAndSettle();
    expect(waveform().view.start, greaterThan(start));
    await tester.tap(canvas);
    await tester.pumpAndSettle();
    final cursor =
        tester
                .widget<CustomPaint>(
                  find.byWidgetPredicate(
                    (widget) =>
                        widget is CustomPaint &&
                        widget.painter is PlayheadPainter,
                  ),
                )
                .painter!
            as PlayheadPainter;
    expect(cursor.fraction, closeTo(.5, .02));
    await tester.tap(find.byTooltip('Alejar'));
    await tester.pumpAndSettle();
    expect(waveform().view.length, fixtureFrames);
    final center = tester.getCenter(canvas);
    final left = await tester.startGesture(center - const Offset(30, 0));
    final right = await tester.startGesture(center + const Offset(30, 0));
    for (var step = 0; step < 4; step++) {
      await left.moveBy(const Offset(-15, 0));
      await right.moveBy(const Offset(15, 0));
      await tester.pump();
    }
    await left.up();
    await right.up();
    await tester.pumpAndSettle();
    expect(waveform().view.length, lessThan(fixtureFrames));
    await tester.pumpWidget(const SizedBox.shrink());
  });
}

Future<Directory> _workspace() async {
  final work = await (await getTemporaryDirectory()).createTemp(
    'spincut-phase03-test-',
  );
  addTearDown(() => work.delete(recursive: true));
  return work;
}
