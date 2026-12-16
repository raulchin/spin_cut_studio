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
import 'package:spin_cut_studio/editor/presentation/advanced_tools.dart';
import 'package:spin_cut_studio/editor/presentation/selection_overlay.dart';
import 'package:spin_cut_studio/editor/presentation/timeline_painter.dart';
import 'package:spin_cut_studio/editor/presentation/waveform_overview.dart';
import 'package:spin_cut_studio/editor/presentation/waveform_timeline.dart';
import 'package:spin_cut_studio/library/data/local_library_importer.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  const commands = KitAudioCommands();
  const audio = FfmpegAudio(commands);
  const frames = 8000 * 3600;

  Future<File> longTrack(Directory work) async {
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
    return source;
  }

  testWidgets('Genera y lee la onda al final de una pista FLAC de una hora', (
    _,
  ) async {
    final work = await _workspace();
    final source = await longTrack(work);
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
    expect(cache.frames, frames);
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

  testWidgets('Zoom y navegación en un FLAC de una hora', (tester) async {
    final work = await _workspace();
    final source = await longTrack(work);
    final importer = LocalLibraryImporter(
      pickDocument: () async =>
          (name: 'larga.flac', path: source.path, read: source.openRead),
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
    final editor = find.byType(WaveformTimeline);
    final view = tester.view.physicalSize;
    expect(view.width, greaterThan(view.height));
    expect(find.byTooltip('Exportar selección').hitTestable(), findsOneWidget);
    expect(find.byTooltip('Reproducir').hitTestable(), findsOneWidget);

    final canvas = find.byWidgetPredicate(
      (widget) => widget is CustomPaint && widget.painter is TimelinePainter,
    );
    TimelinePainter waveform() =>
        tester.widget<CustomPaint>(canvas).painter! as TimelinePainter;
    final selection = find.byType(CutSelectionOverlay);
    expect(waveform().waveformTop, TimelinePainter.rulerHeight + 8);
    expect(
      tester.widget<CutSelectionOverlay>(selection).waveformTop,
      waveform().waveformTop,
    );
    expect(waveform().view.length, frames);
    expect(waveform().slice!.values, isNotEmpty);
    final initialLevel = waveform().slice!.framesPerPeak;
    await tester.tap(find.byTooltip('Acercar'));
    await tester.pumpAndSettle();
    expect(waveform().view.length, frames / 2);
    expect(find.textContaining('200'), findsOneWidget);
    expect(waveform().slice!.framesPerPeak, lessThanOrEqualTo(initialLevel));
    final start = waveform().view.start;
    await tester.drag(canvas, const Offset(-45, 0));
    await tester.pumpAndSettle();
    expect(waveform().view.start, greaterThan(start));
    final overview = find.byType(WaveformOverview);
    final before = tester.widget<WaveformTimeline>(editor);
    final position = before.player.position;
    final rect = tester.getRect(overview);
    await tester.tapAt(Offset(rect.right - 12, rect.center.dy));
    await tester.pumpAndSettle();
    expect(waveform().view.start, closeTo(frames / 2, 1));
    expect(tester.widget<WaveformTimeline>(editor).player.position, position);
    expect(
      tester.widget<WaveformTimeline>(editor).selection,
      same(before.selection),
    );
    tester.semantics.decrease(find.semantics.byLabel('Minimapa de la pista'));
    await tester.pumpAndSettle();
    expect(waveform().view.start, closeTo(frames / 4, 1));
    expect(tester.widget<WaveformTimeline>(editor).player.position, position);
    final panned = waveform().view;
    final size = tester.view.physicalSize;
    addTearDown(tester.view.resetPhysicalSize);
    tester.view.physicalSize = Size(size.height, size.width);
    await tester.pumpAndSettle();
    expect(waveform().waveformTop, TimelinePainter.rulerHeight);
    expect(waveform().view.start, panned.start);
    expect(waveform().view.length, panned.length);
    expect(tester.takeException(), isNull);
    final ratio = tester.view.devicePixelRatio;
    tester.view.physicalSize = Size(640 * ratio, 360 * ratio);
    await tester.pumpAndSettle();
    expect(waveform().view.start, panned.start);
    expect(waveform().view.length, panned.length);
    expect(find.byTooltip('Reproducir').hitTestable(), findsOneWidget);
    expect(find.text('Inicio').hitTestable(), findsOneWidget);
    expect(find.text('Recortar').hitTestable(), findsOneWidget);
    expect(tester.takeException(), isNull);
    tester.view.resetPhysicalSize();
    await tester.pumpAndSettle();
    expect(
      tester.getBottomRight(find.byTooltip('Acercar')).dy,
      lessThanOrEqualTo(tester.getTopLeft(find.byType(AdvancedTools)).dy),
    );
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
    expect(cursor.waveformTop, waveform().waveformTop);
    await tester.tap(find.byTooltip('Alejar'));
    await tester.pumpAndSettle();
    expect(waveform().view.length, frames);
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
    expect(waveform().view.length, lessThan(frames));
    await tester.tap(find.byTooltip('Ajustar a la pista completa'));
    await tester.pumpAndSettle();
    expect(waveform().view.start, 0);
    expect(waveform().view.length, frames);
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
