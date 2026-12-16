import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path_provider/path_provider.dart';
import 'package:spin_cut_studio/app/spin_cut_app.dart';
import 'package:spin_cut_studio/audio_engine/ffmpeg_audio.dart';
import 'package:spin_cut_studio/audio_engine/just_audio_preview.dart';
import 'package:spin_cut_studio/editor/presentation/waveform_timeline.dart';
import 'package:spin_cut_studio/library/data/local_library_importer.dart';
import 'package:spin_cut_studio/projects/data/project_store.dart';

import '../test/support/audio_fixture.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets(
    'Guarda, reabre después de limpiar caché, actualiza y elimina un proyecto',
    (tester) async {
      final root = await (await getApplicationSupportDirectory()).createTemp(
        'phase06-test-',
      );
      final cache = await (await getTemporaryDirectory()).createTemp(
        'phase06-cache-',
      );
      addTearDown(() => root.delete(recursive: true));
      addTearDown(() => cache.delete(recursive: true));
      final original = File('${root.path}/pista.wav');
      await writeFixture(original);
      final bytes = await original.readAsBytes();
      final store = ProjectStore(supportDirectory: () async => root);
      final importer = LocalLibraryImporter(
        pickDocument: () async =>
            (name: 'pista.wav', path: original.path, read: original.openRead),
        cacheDirectory: () async => cache,
        audio: const FfmpegAudio(KitAudioCommands()),
        createPlayer: JustAudioPreview.new,
      );
      Future<void> launch() async {
        await tester.pumpWidget(
          SpinCutApp(libraryImporter: importer, projectStore: store),
        );
        await tester.pumpAndSettle();
      }

      await launch();
      await _tap(tester, find.text('Importar audio'));
      await _tap(tester, find.text('Editor de audio'));
      await _times(tester, '1237', '4863');
      final waveform = find.byType(WaveformTimeline);
      const position = Duration(milliseconds: 2750);
      await tester.widget<WaveformTimeline>(waveform).player.seek(position);
      await _save(tester);
      expect(find.text('Proyecto guardado.'), findsOneWidget);
      final entry = (await store.list()).projects.single;
      expect(entry.project.range.start, fixtureRange.start);
      expect(entry.project.range.end, fixtureRange.end);
      expect(entry.project.position, position);

      // Nueva sesión de la aplicación sin pista, picos ni copias de reproducción.
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pumpAndSettle();
      await cache.delete(recursive: true);
      await cache.create();
      await launch();
      await _tap(tester, find.text('Proyectos'));
      await _tap(tester, find.text('pista.wav'));
      final reopened = tester.widget<WaveformTimeline>(waveform);
      expect(reopened.selection.start, fixtureRange.start);
      expect(reopened.selection.end, fixtureRange.end);
      expect(reopened.player.position, position);
      expect(reopened.player.playback.playing, isFalse);

      await _times(tester, '2000', '4000');
      await _save(tester);
      final updated = (await store.list()).projects.single.project;
      expect(updated.id, entry.project.id);
      expect(updated.range.start, const Duration(seconds: 2));
      expect(updated.range.end, const Duration(seconds: 4));

      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      await _tap(tester, find.byTooltip('Eliminar proyecto'));
      await _tap(
        tester,
        find.widgetWithText(FilledButton, 'Eliminar proyecto'),
      );
      expect(find.text('Todavía no hay proyectos'), findsOneWidget);
      expect((await store.list()).projects, isEmpty);
      expect(await original.readAsBytes(), bytes);
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pumpAndSettle();
    },
  );
}

Future<void> _times(WidgetTester tester, String start, String end) async {
  await _tap(tester, find.text('Inicio'));
  final fields = find.byType(TextFormField);
  await tester.enterText(fields.first, start);
  await tester.enterText(fields.last, end);
  await _tap(tester, find.text('Aplicar'));
}

Future<void> _save(WidgetTester tester) async {
  await _tap(tester, find.byTooltip('Guardar proyecto'));
}

Future<void> _tap(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.tap(finder);
  await tester.pumpAndSettle();
}
