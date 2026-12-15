import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:path_provider/path_provider.dart';
import 'package:spin_cut_studio/audio_engine/ffmpeg_audio.dart';
import 'package:spin_cut_studio/audio_engine/just_audio_preview.dart';
import 'package:spin_cut_studio/library/application/library_importer.dart';
import 'package:spin_cut_studio/library/data/local_library_importer.dart';

import '../test/support/audio_fixture.dart';
import '../test/support/fake_track_player.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  const commands = KitAudioCommands();

  testWidgets('Importación local real, metadatos, búsqueda y pausa', (_) async {
    final work = await _workspace();
    final original = File('${work.path}/pista estéreo.wav');
    await writeFixture(original);
    final bytes = await original.readAsBytes();

    final importer = LocalLibraryImporter(
      pickDocument: () async => _document(original, 'pista estéreo.wav'),
      cacheDirectory: () async => work,
      audio: const FfmpegAudio(commands),
      createPlayer: JustAudioPreview.new,
    );
    final track = (await importer.pickTrack())!;
    addTearDown(track.close);
    expect(track.info.codec, 'pcm_s16le');
    expect(track.info.sampleRate, fixtureRate);
    expect(track.info.channels, fixtureChannels);
    expect(track.info.duration, const Duration(seconds: 10));
    expect(track.usesPlaybackCopy, isFalse);
    await track.player.seek(const Duration(milliseconds: 2500));
    final advanced = track.player.positions
        .firstWhere((value) => value > const Duration(milliseconds: 2650))
        .timeout(const Duration(seconds: 15));
    final finished = track.player.play();
    await advanced;
    await track.player.pause();
    await finished;
    expect(track.player.playback.playing, isFalse);
    expect(await original.readAsBytes(), bytes);
  });

  testWidgets('Decodifica Vorbis y carga un WAV si se rechaza el original', (
    _,
  ) async {
    final work = await _workspace();
    final seed = File('${work.path}/origen.wav');
    final ogg = File('${work.path}/original.ogg');
    final invalid = await File('${work.path}/dañado.wav').writeAsString('RIFF');
    await writeFixture(seed);
    await commands.execute([
      '-v',
      'error',
      '-i',
      seed.path,
      '-c:a',
      'libvorbis',
      ogg.path,
    ]);

    var current = ogg;
    var first = true;
    final importer = LocalLibraryImporter(
      pickDocument: () async =>
          _document(current, current.uri.pathSegments.last),
      cacheDirectory: () async => work,
      audio: const FfmpegAudio(commands),
      createPlayer: () {
        if (!first) return JustAudioPreview();
        first = false;
        return FakeTrackPlayer(rejectLoad: true);
      },
    );
    final track = (await importer.pickTrack())!;
    addTearDown(track.close);
    expect(track.usesPlaybackCopy, isTrue);
    expect(track.info.codec, 'vorbis');
    expect(
      await File('${track.directory.path}/playback.wav').length(),
      greaterThan(1000),
    );
    expect(track.player.duration, greaterThan(const Duration(seconds: 9)));
    current = invalid;
    final before = await work.list().length;
    await expectLater(
      importer.pickTrack(),
      throwsA(LibraryFailure.invalidAudio),
    );
    expect(await work.list().length, before);
  });
}

AudioDocument _document(File file, String name) =>
    (name: name, path: file.path, read: file.openRead);

Future<Directory> _workspace() async {
  final directory = await (await getTemporaryDirectory()).createTemp(
    'spincut-phase02-test-',
  );
  addTearDown(() => directory.delete(recursive: true));
  return directory;
}
