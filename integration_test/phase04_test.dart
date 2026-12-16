import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/rendering.dart' show RenderParagraph;
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path_provider/path_provider.dart';
import 'package:spin_cut_studio/app/spin_cut_app.dart';
import 'package:spin_cut_studio/audio_engine/audio_engine.dart';
import 'package:spin_cut_studio/audio_engine/ffmpeg_audio.dart';
import 'package:spin_cut_studio/audio_engine/just_audio_preview.dart';
import 'package:spin_cut_studio/editor/presentation/waveform_timeline.dart';
import 'package:spin_cut_studio/library/data/local_library_importer.dart';

import '../test/support/audio_fixture.dart';

const _commands = KitAudioCommands();
const _audio = FfmpegAudio(_commands);

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('Arrastra marcadores, edita tiempos, recorta y escucha en bucle', (
    tester,
  ) async {
    final work = await _workspace();
    final original = File('${work.path}/original.wav');
    await writeFixture(original);
    final originalBytes = await original.readAsBytes();
    final originalPlayer = JustAudioPreview();
    final importer = LocalLibraryImporter(
      pickDocument: () async =>
          (name: 'original.wav', path: original.path, read: original.openRead),
      cacheDirectory: () async => work,
      audio: _audio,
      createPlayer: () => originalPlayer,
    );
    await tester.pumpWidget(SpinCutApp(libraryImporter: importer));
    await tester.pumpAndSettle();
    await _tap(tester, 'Importar audio');
    await _tap(tester, 'Editor de audio');
    final timeline = find.byType(WaveformTimeline);
    WaveformTimeline waveform() => tester.widget<WaveformTimeline>(timeline);
    expect(waveform().selection.end, const Duration(seconds: 10));
    await _checkLargeToolbar(tester);

    await tester.drag(find.byIcon(Icons.first_page), const Offset(50, 0));
    await tester.pumpAndSettle();
    expect(waveform().selection.start, greaterThan(Duration.zero));
    await tester.drag(find.byIcon(Icons.last_page), const Offset(-50, 0));
    await tester.pumpAndSettle();
    expect(waveform().selection.end, lessThan(const Duration(seconds: 10)));

    tester.semantics.tap(find.semantics.byLabel('Marcador de inicio'));
    await tester.pumpAndSettle();
    expect(find.text('Editar tiempos'), findsOneWidget);
    final fields = find.byType(TextFormField);
    await tester.enterText(fields.at(0), '1237');
    await tester.enterText(fields.at(1), '1000');
    await _tap(tester, 'Aplicar');
    expect(find.textContaining('El inicio debe ser anterior'), findsOneWidget);
    await tester.enterText(fields.at(1), '1240');
    await _tap(tester, 'Aplicar');
    final startHandle = find.byIcon(Icons.first_page);
    final endHandle = find.byIcon(Icons.last_page);
    expect(
      tester.getCenter(startHandle).dx,
      lessThan(tester.getCenter(endHandle).dx),
    );
    await tester.drag(endHandle, const Offset(25, 0));
    await tester.pumpAndSettle();
    expect(waveform().selection.start, fixtureRange.start);
    expect(
      waveform().selection.end,
      greaterThan(const Duration(milliseconds: 1240)),
    );

    await _tap(tester, 'Fin');
    await tester.enterText(fields.at(1), '4863');
    await _tap(tester, 'Aplicar');
    expect(waveform().selection.start, fixtureRange.start);
    expect(waveform().selection.end, fixtureRange.end);

    await _tapTooltip(tester, 'Ir al inicio de la selección');
    expect(originalPlayer.position, fixtureRange.start);
    await _tapTooltip(tester, 'Ir al final de la selección');
    expect(originalPlayer.position, fixtureRange.end);
    await originalPlayer.seek(const Duration(seconds: 7));
    await _tapTooltip(tester, 'Repetir selección en bucle');
    expect(find.byIcon(Icons.repeat_on), findsOneWidget);
    await tester.ensureVisible(find.text('Recortar'));
    expect(find.semantics.byLabel('Recortar'), findsNothing);
    tester.semantics.tap(find.semantics.byLabel('Recortar y escuchar'));
    await tester.pumpAndSettle();
    expect(waveform().player.duration, fixtureRange.end - fixtureRange.start);
    expect(waveform().positionOffset, fixtureRange.start);
    final preview = waveform().player;
    final end = preview.duration!;
    final wrapped = preview.positions
        .skipWhile(
          (position) => position < end - const Duration(milliseconds: 650),
        )
        .firstWhere((position) => position < const Duration(seconds: 1));
    final cut = await work
        .list(recursive: true)
        .where((file) => file.path.endsWith('/recorte.wav'))
        .single;
    final actual = await _decode(
      File(cut.path),
      File('${work.path}/recorte.pcm'),
    );
    expect(
      actual,
      Uint8List.sublistView(
        originalBytes,
        44 + rangeStart * 4,
        44 + rangeEnd * 4,
      ),
    );
    expect(originalPlayer.playback.playing, isFalse);
    expect(originalPlayer.position, const Duration(seconds: 7));

    expect(preview.playback.playing, isTrue);
    await wrapped.timeout(
      const Duration(seconds: 8),
      onTimeout: () => throw StateError(
        'El bucle no volvió al inicio: ${preview.position}, ${preview.playback}.',
      ),
    );
    await _tapTooltip(tester, 'Pausar fragmento');
    expect(preview.playback.playing, isFalse);
    final slider = find.byType(Slider);
    await tester.ensureVisible(slider);
    await tester.tap(slider);
    await tester.pumpAndSettle();
    expect(
      preview.position.inMilliseconds,
      closeTo(end.inMilliseconds / 2, 80),
    );
    await _tapTooltip(tester, 'Ir al inicio de la selección');
    expect(preview.position, Duration.zero);
    await _tapTooltip(tester, 'Ir al final de la selección');
    expect(preview.position, end);
    final back = find.byTooltip('Volver a la pista completa');
    await _tapControl(
      tester,
      back.evaluate().isEmpty ? find.text('Volver a la pista completa') : back,
    );
    expect(waveform().player, same(originalPlayer));
    expect(await original.readAsBytes(), originalBytes);
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pumpAndSettle();
  });

  testWidgets(
    'Los recortes WAV desde MP3 y AAC coinciden con el PCM decodificado',
    (_) async {
      final work = await _workspace();
      final seed = File('${work.path}/señal.wav');
      await writeFixture(seed);
      for (final format in [AudioFormat.mp3, AudioFormat.aac]) {
        final input = File('${work.path}/entrada.${format.extension}');
        await _commands.execute([
          '-v',
          'error',
          '-i',
          seed.path,
          '-c:a',
          format.encoder,
          ...format.options,
          input.path,
        ]);
        final result = await _audio.export(
          input: input,
          source: await _audio.inspect(input),
          range: fixtureRange,
          format: AudioFormat.wav,
          workspace: work,
        );
        final pcm = await _decode(
          input,
          File('${work.path}/source-${format.extension}.pcm'),
        );
        final cut = await _decode(
          result,
          File('${work.path}/cut-${format.extension}.pcm'),
        );
        expect(cut, Uint8List.sublistView(pcm, rangeStart * 4, rangeEnd * 4));
      }
    },
  );
}

Future<void> _checkLargeToolbar(WidgetTester tester) async {
  final ratio = tester.view.devicePixelRatio;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
  tester.view.physicalSize = Size(320 * ratio, 600 * ratio);
  tester.platformDispatcher.textScaleFactorTestValue = 2;
  await tester.pumpAndSettle();
  for (final label in [
    'Recortar',
    'Dividir',
    'Eliminar',
    'Fade In',
    'Fade Out',
    'Normalizar',
    'BPM',
    'Mezclar',
    'Más',
  ]) {
    final text = find.text(label);
    await tester.ensureVisible(text);
    final paragraph = tester.renderObject<RenderParagraph>(text);
    expect(
      paragraph.size.width,
      greaterThanOrEqualTo(paragraph.getMaxIntrinsicWidth(double.infinity) - 1),
      reason: label,
    );
    expect(text.hitTestable(), findsOneWidget);
  }
  expect(tester.takeException(), isNull);
  tester.view.resetPhysicalSize();
  tester.platformDispatcher.clearTextScaleFactorTestValue();
  await tester.pumpAndSettle();
}

Future<void> _tap(WidgetTester tester, String label) =>
    _tapControl(tester, find.text(label));

Future<void> _tapTooltip(WidgetTester tester, String label) =>
    _tapControl(tester, find.byTooltip(label));

Future<void> _tapControl(WidgetTester tester, Finder target) async {
  await tester.ensureVisible(target);
  await tester.tap(target);
  await tester.pumpAndSettle();
}

Future<Uint8List> _decode(File input, File output) async {
  await _commands.execute([
    '-v',
    'error',
    '-i',
    input.path,
    '-c:a',
    'pcm_s16le',
    '-f',
    's16le',
    output.path,
  ]);
  return output.readAsBytes();
}

Future<Directory> _workspace() async {
  final work = await (await getTemporaryDirectory()).createTemp(
    'spincut-phase04-test-',
  );
  addTearDown(() => work.delete(recursive: true));
  return work;
}
