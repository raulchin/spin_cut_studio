import 'dart:async';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:spin_cut_studio/app/spin_cut_app.dart';
import 'package:spin_cut_studio/library/application/library_controller.dart';
import 'package:spin_cut_studio/library/application/library_importer.dart';
import 'package:spin_cut_studio/library/domain/imported_track.dart';

import 'support/fake_track_player.dart';

void main() {
  testWidgets('Importa, muestra metadatos, pausa y busca desde Biblioteca', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(320, 600);
    tester.platformDispatcher.textScaleFactorTestValue = 1.6;
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

    final directory = await tester.runAsync(
      () => Directory.systemTemp.createTemp('player-test-'),
    );
    addTearDown(() async {
      if (await directory!.exists()) await directory.delete(recursive: true);
    });
    final player = FakeTrackPlayer();
    final replacement = Completer<ImportedTrack?>();
    final importer = _Importer([
      _track(directory!, player),
      replacement.future,
      LibraryFailure.invalidAudio,
    ]);
    await tester.pumpWidget(SpinCutApp(libraryImporter: importer));
    await tester.pumpAndSettle();
    await _tap(tester, find.text('Importar audio'));

    expect(find.text('mezcla.wav'), findsOneWidget);
    expect(find.text('Pista activa'), findsOneWidget);
    expect(find.text('WAV · 00:10'), findsOneWidget);
    expect(find.textContaining('PCM_S16LE'), findsNothing);
    await _tap(tester, find.text('Detalles de la pista'));
    expect(find.textContaining('PCM_S16LE'), findsOneWidget);
    expect(find.text('Canales: 2'), findsOneWidget);
    expect(find.textContaining('Hz'), findsOneWidget);
    await _tap(tester, find.text('Detalles de la pista'));

    await _tap(tester, find.text('Reproducir'));
    expect(player.playback.playing, isTrue);
    await _tap(tester, find.text('Pausar'));
    expect(player.playback.playing, isFalse);
    final slider = find.byType(Slider);
    await tester.ensureVisible(slider);
    final rect = tester.getRect(slider);
    await tester.tapAt(rect.center);
    await tester.pumpAndSettle();
    expect(player.position.inSeconds, inInclusiveRange(4, 5));

    final position = player.position;
    final replace = find.text('Importar otra pista');
    await tester.ensureVisible(replace);
    await tester.tap(replace);
    await tester.pump();
    expect(find.text('Preparando audio…'), findsOneWidget);
    final button = tester.widget<FilledButton>(
      find.ancestor(of: replace, matching: find.byType(FilledButton)),
    );
    expect(button.onPressed, isNull);
    replacement.complete(null);
    await tester.pumpAndSettle();
    expect(find.text('Preparando audio…'), findsNothing);
    expect(find.text('mezcla.wav'), findsOneWidget);

    await _tap(tester, replace);
    expect(find.textContaining('no contiene audio válido'), findsOneWidget);
    expect(find.text('mezcla.wav'), findsOneWidget);
    expect(player.position, position);
    expect(tester.takeException(), isNull);

    tester.view.physicalSize = const Size(844, 390);
    await tester.pumpAndSettle();
    final editor = tester.getTopLeft(find.text('Editor de audio'));
    final export = tester.getTopLeft(find.text('Exportación'));
    expect(export.dx, greaterThan(editor.dx));
    expect(export.dy, closeTo(editor.dy, 1));
    expect(find.text('mezcla.wav'), findsOneWidget);
    expect(player.position, position);
    expect(tester.takeException(), isNull);

    await tester.pumpWidget(const SizedBox.shrink());
  });

  test('Cancelar o fallar el reemplazo conserva la pista activa', () async {
    final directory = await Directory.systemTemp.createTemp('player-test-');
    final player = FakeTrackPlayer();
    final track = _track(directory, player);
    final controller = LibraryController(
      _Importer([track, null, LibraryFailure.invalidAudio]),
    );

    await controller.importTrack();
    await controller.importTrack();
    expect(controller.track, same(track));
    expect(controller.failure, isNull);
    await controller.importTrack();
    expect(controller.track, same(track));
    expect(controller.failure, LibraryFailure.invalidAudio);
    await controller.removeTrack();
    expect(player.closed, isTrue);
    expect(await directory.exists(), isFalse);
    controller.dispose();
  });

  test(
    'Si se destruye Biblioteca durante una importación, libera la pista tardía',
    () async {
      final directory = await Directory.systemTemp.createTemp('player-test-');
      final track = _track(directory, FakeTrackPlayer());
      final selected = Completer<ImportedTrack?>();
      final controller = LibraryController(_Importer([selected.future]));
      final pending = controller.importTrack();
      controller.dispose();
      selected.complete(track);
      await pending;
      expect(await directory.exists(), isFalse);
    },
  );
}

ImportedTrack _track(Directory directory, FakeTrackPlayer player) =>
    ImportedTrack(
      name: 'mezcla.wav',
      info: (
        codec: 'pcm_s16le',
        container: 'wav',
        channels: 2,
        sampleRate: 48000,
        duration: const Duration(seconds: 10),
      ),
      player: player,
      directory: directory,
      usesPlaybackCopy: false,
    );

Future<void> _tap(WidgetTester tester, Finder target) async {
  await tester.ensureVisible(target);
  await tester.tap(target);
  await tester.pumpAndSettle();
}

class _Importer implements LibraryImporter {
  _Importer(this.results);

  final List<Object?> results;

  @override
  Future<ImportedTrack?> pickTrack() async {
    final next = results.removeAt(0);
    if (next is LibraryFailure) throw next;
    if (next is Future<ImportedTrack?>) return next;
    return next as ImportedTrack?;
  }
}
