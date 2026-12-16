import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path_provider/path_provider.dart';
import 'package:spin_cut_studio/app/spin_cut_app.dart';
import 'package:spin_cut_studio/audio_engine/audio_engine.dart';
import 'package:spin_cut_studio/audio_engine/encoding_options.dart';
import 'package:spin_cut_studio/audio_engine/ffmpeg_audio.dart';
import 'package:spin_cut_studio/audio_engine/just_audio_preview.dart';
import 'package:spin_cut_studio/editor/presentation/waveform_timeline.dart';
import 'package:spin_cut_studio/library/data/local_library_importer.dart';

import '../test/support/audio_fixture.dart';

const _commands = KitAudioCommands();
const _audio = FfmpegAudio(_commands);

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('Codifica y vuelve a decodificar los formatos detectados', (
    _,
  ) async {
    final work = await _workspace();
    final input = File('${work.path}/entrada.wav');
    await writeFixture(input);
    final info = await _audio.inspect(input);
    final supported = await _audio.exportFormats();
    if (!supported.toSet().containsAll(AudioFormat.standard)) {
      for (final flag in ['-encoders', '-muxers']) {
        final listing = await _commands.execute(['-hide_banner', flag]);
        final fragments = RegExp(
          r'.{0,20}(?:libmp3lame|pcm_s16le|wav|mp4|flac).{0,20}',
        ).allMatches(listing).take(6).map((match) => match[0]).join(' / ');
        debugPrint('FASE05 $flag: ${listing.length} caracteres; $fragments');
      }
    }
    expect(supported, containsAll(AudioFormat.standard));
    for (final format in supported) {
      final rate = format == AudioFormat.opus ? 48000 : 44100;
      final options = EncodingOptions(
        format: format,
        sampleRate: rate,
        channels: 1,
        quality: format.qualities(rate).last,
      );
      final progress = <Duration>[];
      final output = await _audio.export(
        input: input,
        source: info,
        range: fixtureRange,
        format: format,
        encoding: options,
        workspace: work,
        onPosition: progress.add,
      );
      final result = await _audio.inspect(output);
      expect(result.channels, 1);
      expect(result.sampleRate, rate);
      expect(
        progress.any((value) => value > Duration.zero),
        isTrue,
        reason: format.name,
      );
      expect(
        (result.duration - (fixtureRange.end - fixtureRange.start)).abs(),
        lessThan(const Duration(milliseconds: 100)),
        reason: format.name,
      );
      debugPrint(
        'FASE05 ${format.name}: ${result.codec}, ${result.sampleRate} Hz, ${result.channels} canal, ${progress.length} actualizaciones.',
      );
    }
  });

  testWidgets(
    'Exporta el rango del Editor con el nombre elegido y conserva el original',
    (tester) async {
      final work = await _workspace();
      final input = File('${work.path}/fixture.wav');
      await writeFixture(input);
      final original = await input.readAsBytes();
      final importer = LocalLibraryImporter(
        pickDocument: () async =>
            (name: 'fixture.wav', path: input.path, read: input.openRead),
        cacheDirectory: () async => work,
        audio: _audio,
        createPlayer: JustAudioPreview.new,
      );
      await tester.pumpWidget(SpinCutApp(libraryImporter: importer));
      await tester.pumpAndSettle();
      await _tap(tester, find.text('Importar audio'));
      await _tap(tester, find.text('Exportación'));
      expect(find.text('Pista completa'), findsOneWidget);
      expect(find.text('00:00:10.000'), findsOneWidget);
      expect(find.text('Inicio'), findsNothing);
      await _tap(tester, find.text('WAV'));
      await tester.enterText(find.byType(TextFormField), 'pista completa');
      await _tap(tester, find.text('Exportar'));
      expect(find.text('Archivo listo'), findsOneWidget);
      final whole = await work
          .list(recursive: true)
          .where((item) => item.path.endsWith('/pista completa.wav'))
          .single;
      final track = await _audio.inspect(File(whole.path));
      expect(track.duration, const Duration(seconds: 10));
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();

      await _tap(tester, find.text('Editor de audio'));
      await _tap(tester, find.text('Inicio'));
      final fields = find.byType(TextFormField);
      await tester.enterText(fields.at(0), '1237');
      await tester.enterText(fields.at(1), '4863');
      await _tap(tester, find.text('Aplicar'));
      final editor = find.byType(WaveformTimeline);
      final player = tester.widget<WaveformTimeline>(editor).player;
      const position = Duration(seconds: 2);
      await player.seek(position);
      await _tap(tester, find.byTooltip('Exportar selección'));
      expect(find.text('Recorte seleccionado'), findsOneWidget);
      expect(find.text('00:00:01.237'), findsOneWidget);
      expect(find.text('00:00:04.863'), findsOneWidget);
      expect(find.text('00:00:03.626'), findsOneWidget);
      await _tap(tester, find.text('WAV'));
      await tester.enterText(find.byType(TextFormField), 'mezcla final');
      await _tap(tester, find.text('Exportar'));
      expect(find.text('Archivo listo'), findsOneWidget);
      expect(find.text('mezcla final.wav'), findsOneWidget);
      expect(find.text('Guardar'), findsOneWidget);
      expect(find.text('Compartir'), findsOneWidget);

      final result = await work
          .list(recursive: true)
          .where((item) => item.path.endsWith('/mezcla final.wav'))
          .single;
      final pcm = File('${work.path}/resultado.pcm');
      await _commands.execute([
        '-v',
        'error',
        '-i',
        result.path,
        '-c:a',
        'pcm_s16le',
        '-f',
        's16le',
        pcm.path,
      ]);
      expect(
        await pcm.readAsBytes(),
        Uint8List.sublistView(original, 44 + rangeStart * 4, 44 + rangeEnd * 4),
      );
      expect(await input.readAsBytes(), original);
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      final resumed = tester.widget<WaveformTimeline>(editor);
      expect(resumed.player, same(player));
      expect(resumed.player.position, position);
      expect(resumed.selection.start, fixtureRange.start);
      expect(resumed.selection.end, fixtureRange.end);
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pumpAndSettle();
    },
  );
}

Future<void> _tap(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

Future<Directory> _workspace() async {
  final work = await (await getTemporaryDirectory()).createTemp(
    'spincut-phase05-test-',
  );
  addTearDown(() => work.delete(recursive: true));
  return work;
}
