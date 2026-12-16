import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path_provider/path_provider.dart';
import 'package:spin_cut_studio/app/spin_cut_app.dart';
import 'package:spin_cut_studio/audio_engine/advanced_audio.dart';
import 'package:spin_cut_studio/audio_engine/audio_engine.dart';
import 'package:spin_cut_studio/audio_engine/beat_analysis_service.dart';
import 'package:spin_cut_studio/audio_engine/ffmpeg_audio.dart';
import 'package:spin_cut_studio/audio_engine/just_audio_preview.dart';
import 'package:spin_cut_studio/editor/presentation/beat_grid_painter.dart';
import 'package:spin_cut_studio/editor/presentation/waveform_timeline.dart';
import 'package:spin_cut_studio/library/data/local_library_importer.dart';

import '../test/support/beat_fixture.dart';

const _commands = KitAudioCommands();
const _audio = FfmpegAudio(_commands);

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('Analiza más de 90 segundos y reutiliza la caché del audio', (
    _,
  ) async {
    final work = await _workspace();
    final owner = await Directory('${work.path}/owner').create();
    final input = File('${work.path}/larga.wav');
    await writeClicks(input, 105000, [
      for (var i = 0; i < 208; i++) (337 + i * 500, 12000),
    ], wave: true);
    const service = BeatAnalysisService(AdvancedAudio(_audio));
    final elapsed = Stopwatch()..start();
    final analysis = await service.analyze(input, owner, ExportCancellation());
    expect(analysis.bpm, 120);
    expect(analysis.beats.last.micros, greaterThan(100000000));
    final restored = await service.cached(input, owner);
    expect(restored?.beats, analysis.beats);
    final cache = File('${owner.path}/beat-grid-v1.json');
    final modified = await cache.lastModified();
    expect(
      (await service.analyze(input, owner, ExportCancellation())).beats,
      analysis.beats,
    );
    expect(await cache.lastModified(), modified);
    expect(work.listSync().whereType<Directory>().map((entry) => entry.path), [
      owner.path,
    ]);
    debugPrint(
      'BEAT GRID 105 s analizados y recuperados en ${elapsed.elapsedMilliseconds} ms.',
    );
  });

  testWidgets(
    'Cuadrícula y ajuste en el editor; loop y exportación PCM exacta',
    (tester) async {
      final work = await _workspace();
      final input = File('${work.path}/pulsos.wav');
      await writeClicks(input, 18000, [
        for (var i = 0; i < 34; i++) (337 + i * 500, i % 4 == 0 ? 19000 : 8500),
      ], wave: true);
      final original = await input.readAsBytes();
      final importer = LocalLibraryImporter(
        pickDocument: () async =>
            (name: 'pulsos.wav', path: input.path, read: input.openRead),
        cacheDirectory: () async => work,
        audio: _audio,
        createPlayer: JustAudioPreview.new,
      );
      await tester.pumpWidget(SpinCutApp(libraryImporter: importer));
      await tester.pumpAndSettle();
      await _tap(tester, find.text('Importar audio'));
      await _tap(tester, find.text('Editor de audio'));
      final editor = find.byType(WaveformTimeline);
      WaveformTimeline timeline() => tester.widget<WaveformTimeline>(editor);
      final grid = find.byWidgetPredicate(
        (widget) => widget is CustomPaint && widget.painter is BeatGridPainter,
      );
      await _tap(tester, find.text('BPM'));
      await _tap(tester, find.text('Analizar pulsos'));
      expect(find.text('Tempo estimado: 120 BPM'), findsOneWidget);
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(grid, findsOneWidget);
      expect(timeline().snapEnabled, isFalse);
      final originalRange = timeline().selection;
      await _tap(tester, find.byTooltip('Activar ajuste al pulso'));
      expect(timeline().selection, same(originalRange));
      final width = tester.getSize(grid).width;
      await tester.drag(
        find.byIcon(Icons.first_page),
        Offset(width / 18 * 2, 0),
      );
      await tester.pumpAndSettle();
      final snapped = timeline().selection.start;
      expect(snapped, greaterThan(const Duration(seconds: 1)));
      expect(snapped.inMilliseconds % 500, closeTo(337, 15));
      await tester.drag(
        find.byIcon(Icons.last_page),
        Offset(-width / 18 * 2, 0),
      );
      await tester.pumpAndSettle();
      expect(timeline().selection.end, lessThan(const Duration(seconds: 17)));
      expect(timeline().selection.end.inMilliseconds % 500, closeTo(337, 15));
      final beforeZoom =
          tester.widget<CustomPaint>(grid).painter! as BeatGridPainter;
      await _tap(tester, find.byTooltip('Acercar'));
      final afterZoom =
          tester.widget<CustomPaint>(grid).painter! as BeatGridPainter;
      expect(afterZoom.view.length, beforeZoom.view.length / 2);
      expect(afterZoom.grid, same(beforeZoom.grid));
      await _toggleVisibilityAndSetManual(tester);
      expect(grid, findsNothing);
      expect(timeline().snapEnabled, isTrue);
      expect(timeline().selection.start, snapped);
      await _tap(tester, find.text('BPM'));
      await _tap(tester, find.text('4').last);
      final range = timeline().selection;
      expect(range.end - range.start, const Duration(seconds: 2));
      expect(range.start.inMilliseconds % 500, 250);
      expect(find.text('4 beats'), findsOneWidget);
      expect(find.byIcon(Icons.repeat_on), findsOneWidget);
      await _assertExactExport(input, work, range, original);
      await _tap(tester, find.byTooltip('Desactivar ajuste al pulso'));
      expect(timeline().snapEnabled, isFalse);
      expect(timeline().selection, same(range));
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pumpAndSettle();
    },
  );
}

Future<void> _toggleVisibilityAndSetManual(WidgetTester tester) async {
  await _tap(tester, find.text('BPM'));
  await _tap(tester, find.text('Mostrar cuadrícula'));
  final fields = find.byType(TextFormField);
  await tester.ensureVisible(fields.at(0));
  await tester.enterText(fields.at(0), '120');
  await tester.ensureVisible(fields.at(1));
  await tester.enterText(fields.at(1), '250');
  await _tap(tester, find.text('Aplicar cuadrícula manual'));
  await tester.binding.handlePopRoute();
  await tester.pumpAndSettle();
  if (find.text('Mostrar cuadrícula').evaluate().isNotEmpty) {
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
  }
}

Future<void> _assertExactExport(
  File input,
  Directory work,
  AudioRange range,
  Uint8List original,
) async {
  final source = await _audio.inspect(input);
  final output = await _audio.export(
    input: input,
    source: source,
    range: range,
    format: AudioFormat.wav,
    workspace: work,
  );
  final pcm = File('${work.path}/loop.pcm');
  await _commands.execute([
    '-v',
    'error',
    '-i',
    output.path,
    '-c:a',
    'pcm_s16le',
    '-f',
    's16le',
    pcm.path,
  ]);
  final samples = range.samples(source);
  expect(
    await pcm.readAsBytes(),
    Uint8List.sublistView(
      original,
      44 + samples.start * 2,
      44 + samples.end * 2,
    ),
  );
  expect(await input.readAsBytes(), original);
}

Future<void> _tap(WidgetTester tester, Finder finder) async {
  if (finder.hitTestable().evaluate().isEmpty) {
    await tester.ensureVisible(finder);
  }
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

Future<Directory> _workspace() async {
  final work = await (await getTemporaryDirectory()).createTemp(
    'spincut-beat-test-',
  );
  addTearDown(() async {
    if (await work.exists()) await work.delete(recursive: true);
  });
  return work;
}
