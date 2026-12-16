import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path_provider/path_provider.dart';
import 'package:spin_cut_studio/app/spin_cut_app.dart';
import 'package:spin_cut_studio/audio_engine/advanced_audio.dart';
import 'package:spin_cut_studio/audio_engine/audio_engine.dart';
import 'package:spin_cut_studio/audio_engine/ffmpeg_audio.dart';
import 'package:spin_cut_studio/audio_engine/just_audio_preview.dart';
import 'package:spin_cut_studio/editor/presentation/waveform_timeline.dart';
import 'package:spin_cut_studio/library/data/local_library_importer.dart';
import 'package:spin_cut_studio/projects/data/project_store.dart';

import '../test/support/audio_fixture.dart';

const _ffmpeg = FfmpegAudio(KitAudioCommands());

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets(
    'Comprueba PCM de fades, eliminación, pico de normalización y mezcla desplazada',
    (_) async {
      final work = await _workspace();
      final source = File('${work.path}/in.wav');
      await writeFixture(source);
      final input = await source.readAsBytes();
      final pcmInput = Uint8List.sublistView(input, 44);
      final meta = await _ffmpeg.inspect(source);
      const advanced = AdvancedAudio(_ffmpeg);

      Future<({AudioInfo info, Uint8List data})> render(
        AudioEdit edit, {
        List<MixLayer> layers = const [],
      }) async {
        final output = File('${work.path}/${edit.name}.wav');
        final info = await advanced.render(
          source: source,
          info: meta,
          selection: fixtureRange,
          edit: edit,
          output: output,
          cancellation: ExportCancellation(),
          layers: layers,
        );
        final pcm = File('${work.path}/${edit.name}.pcm');
        await _ffmpeg.commands.execute([
          '-v',
          'error',
          '-i',
          output.path,
          '-f',
          's16le',
          pcm.path,
        ]);
        return (info: info, data: await pcm.readAsBytes());
      }

      for (final edit in [AudioEdit.fadeIn, AudioEdit.fadeOut]) {
        final result = await render(edit);
        expect(result.info.duration, meta.duration);
        expect(
          Uint8List.sublistView(result.data, 0, rangeStart * 4),
          Uint8List.sublistView(pcmInput, 0, rangeStart * 4),
        );
        expect(
          Uint8List.sublistView(result.data, rangeEnd * 4),
          Uint8List.sublistView(pcmInput, rangeEnd * 4),
        );
        final frame = edit == AudioEdit.fadeIn ? rangeStart : rangeEnd - 1;
        expect(
          ByteData.sublistView(result.data)
              .getInt16(frame * 4, Endian.little)
              .abs(),
          lessThan(10),
        );
      }
      final removed = await render(AudioEdit.remove);
      expect(
        removed.data.length,
        pcmInput.length - (rangeEnd - rangeStart) * 4,
      );
      expect(
        Uint8List.sublistView(removed.data, rangeStart * 4),
        Uint8List.sublistView(pcmInput, rangeEnd * 4),
      );

      final normalized = await render(AudioEdit.normalize);
      final samples = ByteData.sublistView(normalized.data);
      var peak = 0;
      for (var offset = 0; offset < samples.lengthInBytes; offset += 2) {
        peak = math.max(peak, samples.getInt16(offset, Endian.little).abs());
      }
      expect(peak, closeTo(32768 * math.pow(10, -1 / 20), 4));

      final mixed = await render(
        AudioEdit.mix,
        layers: [
          (
            source: source,
            info: meta,
            offset: const Duration(seconds: 2),
            gain: .5,
          ),
        ],
      );
      expect(mixed.info.duration, const Duration(seconds: 12));
      expect(mixed.info.channels, 2);
      final single = ByteData.sublistView(pcmInput).getInt16(44, Endian.little);
      expect(
        ByteData.sublistView(mixed.data).getInt16(44, Endian.little),
        closeTo(single / 1.5, 2),
      );
      expect(await source.readAsBytes(), input);
      final pulse = File('${work.path}/pulse.wav');
      await _ffmpeg.commands.execute([
        '-v',
        'error',
        '-f',
        'lavfi',
        '-i',
        r'aevalsrc=if(lt(mod(t\,0.5)\,0.01)\,0.6*sin(2*PI*440*t)\,0):s=8000:d=8',
        pulse.path,
      ]);
      expect(
        await advanced.estimateTempo(
          pulse,
          File('${work.path}/pulse.pcm'),
          ExportCancellation(),
        ),
        120,
      );
    },
  );

  testWidgets('Divide, elimina, deshace, mezcla y reabre un proyecto editado', (
    tester,
  ) async {
    final work = await _workspace();
    final input = File('${work.path}/pista.wav');
    await writeFixture(input);
    final library = LocalLibraryImporter(
      pickDocument: () async =>
          (name: 'pista.wav', path: input.path, read: input.openRead),
      cacheDirectory: () async => work,
      audio: _ffmpeg,
      createPlayer: JustAudioPreview.new,
    );
    final store = ProjectStore(supportDirectory: () async => work);
    await tester.pumpWidget(
      SpinCutApp(libraryImporter: library, projectStore: store),
    );
    await tester.pumpAndSettle();
    await _tap(tester, 'Importar audio');
    await _tap(tester, 'Editor de audio');
    final timeline = find.byType(WaveformTimeline);
    WaveformTimeline view() => tester.widget<WaveformTimeline>(timeline);
    await view().player.seek(const Duration(seconds: 2));
    await _tap(tester, 'Dividir');
    expect(view().splits, [const Duration(seconds: 2)]);
    await _tap(tester, 'Más');
    await _tap(tester, 'Segmento 2');
    await _tap(tester, 'Eliminar');
    expect(view().duration, const Duration(seconds: 2));
    await _tap(tester, 'Deshacer', tooltip: true);
    expect(view().duration, const Duration(seconds: 10));
    expect(view().splits, [const Duration(seconds: 2)]);
    await _tap(tester, 'Rehacer', tooltip: true);
    expect(view().duration, const Duration(seconds: 2));
    await _tap(tester, 'Mezclar');
    await _tap(tester, 'Añadir pista');
    await tester.enterText(find.byType(TextFormField), '1000');
    await _tap(tester, 'Aplicar mezcla');
    expect(view().duration, const Duration(seconds: 11));
    await _tap(tester, 'Guardar proyecto', tooltip: true);
    final project = (await store.list()).projects.single.project;
    expect(project.rendered, isNotNull);
    expect(
      (await _ffmpeg.inspect(await store.source(project))).duration,
      const Duration(seconds: 11),
    );
    expect(
      (await _ffmpeg.inspect(input)).duration,
      const Duration(seconds: 10),
    );
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    await _tap(tester, 'Proyectos');
    await _tap(tester, 'pista.wav');
    expect(view().duration, const Duration(seconds: 11));
    await _tap(tester, 'Inicio');
    final times = find.byType(TextFormField);
    await tester.enterText(times.first, '10000');
    await tester.enterText(times.last, '11000');
    await _tap(tester, 'Aplicar');
    await _tap(tester, 'Exportar selección', tooltip: true);
    expect(find.text('Recorte seleccionado'), findsOneWidget);
    expect(find.text('00:00:10.000'), findsOneWidget);
    expect(find.text('00:00:11.000'), findsOneWidget);
    await _tap(tester, 'Exportar');
    expect(find.text('pista-recorte.mp3'), findsOneWidget);
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pumpAndSettle();
  });
}

Future<void> _tap(
  WidgetTester tester,
  String label, {
  bool tooltip = false,
}) async {
  final control = tooltip ? find.byTooltip(label) : find.text(label);
  await tester.ensureVisible(control);
  await tester.tap(control);
  await tester.pumpAndSettle();
}

Future<Directory> _workspace() async {
  final work = await (await getTemporaryDirectory()).createTemp(
    'spincut-phase07-test-',
  );
  addTearDown(() => work.delete(recursive: true));
  return work;
}
