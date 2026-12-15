import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:spin_cut_studio/audio_engine/audio_engine.dart';
import 'package:spin_cut_studio/audio_engine/ffmpeg_audio.dart';
import 'package:spin_cut_studio/library/application/library_importer.dart';
import 'package:spin_cut_studio/library/data/local_library_importer.dart';

import 'support/fake_track_player.dart';

void main() {
  late Directory cache;

  setUp(
    () async => cache = await Directory.systemTemp.createTemp('library-test-'),
  );
  tearDown(() async => cache.delete(recursive: true));

  test(
    'Importa por bloques y conserva el documento original al retirar la pista',
    () async {
      final original = await File('${cache.path}/original.ogg')
          .writeAsBytes([1, 2, 3]);
      final player = FakeTrackPlayer();
      final track = (await _importer(
        cache,
        original,
        () => player,
      ).pickTrack())!;

      expect(track.info.duration, const Duration(seconds: 10));
      expect(track.info.sampleRate, 48000);
      expect(track.info.channels, 2);
      expect(await player.loaded!.readAsBytes(), [1, 2, 3]);
      expect(player.loaded!.path, isNot(original.path));
      await track.close();
      expect(player.closed, isTrue);
      expect(await track.directory.exists(), isFalse);
      expect(await original.readAsBytes(), [1, 2, 3]);
    },
  );

  test('Adopta la copia privada de Android sin pedir otro flujo', () async {
    final folder = await Directory('${cache.path}/file_picker/document')
        .create(recursive: true);
    final copy = await File('${folder.path}/selección.ogg')
        .writeAsBytes([1, 2, 3]);
    final track = (await _importer(
      cache,
      copy,
      FakeTrackPlayer.new,
      reuse: true,
      read: () => throw StateError('No debe releer la copia'),
    ).pickTrack())!;

    expect(await copy.exists(), isFalse);
    await track.close();
    expect(await track.directory.exists(), isFalse);
  });

  test(
    'Usa un WAV temporal si el decodificador nativo rechaza el original',
    () async {
      final original = await File('${cache.path}/original.ogg')
          .writeAsBytes([1, 2, 3]);
      final first = FakeTrackPlayer(rejectLoad: true);
      final fallback = FakeTrackPlayer();
      final players = [first, fallback];
      final track = (await _importer(
        cache,
        original,
        () => players.removeAt(0),
      ).pickTrack())!;

      expect(first.closed, isTrue);
      expect(track.usesPlaybackCopy, isTrue);
      expect(track.info.codec, 'vorbis');
      expect(fallback.loaded!.path, endsWith('/playback.wav'));
      await track.close();
    },
  );

  test('Clasifica disco lleno y limpia la copia parcial', () async {
    final original = await File('${cache.path}/original.ogg').writeAsBytes([1]);
    Stream<List<int>> broken() async* {
      yield [1];
      throw const FileSystemException(
        'disco lleno',
        null,
        OSError('ENOSPC', 28),
      );
    }

    await expectLater(
      _importer(cache, original, FakeTrackPlayer.new, read: broken).pickTrack(),
      throwsA(LibraryFailure.noSpace),
    );
    expect(await cache.list().map((entry) => entry.path).toList(), [
      original.path,
    ]);
  });
}

LocalLibraryImporter _importer(
  Directory cache,
  File original,
  FakeTrackPlayer Function() player, {
  bool reuse = false,
  Stream<List<int>> Function()? read,
}) => LocalLibraryImporter(
  pickDocument: () async => (
    name: 'selección.ogg',
    path: original.path,
    read: read ?? original.openRead,
  ),
  cacheDirectory: () async => cache,
  audio: const FfmpegAudio(_Commands()),
  createPlayer: player,
  adoptAndroidCache: reuse,
);

class _Commands implements AudioCommands {
  const _Commands();

  @override
  Future<String> probe(List<String> arguments) async =>
      '{"streams":[{"codec_name":"vorbis","sample_rate":"48000","channels":2}],'
      '"format":{"format_name":"ogg","duration":"10"}}';

  @override
  Future<String> execute(
    List<String> arguments, {
    ExportCancellation? cancellation,
    void Function(Duration)? onPosition,
  }) async {
    if (arguments.last.endsWith('playback.wav')) {
      await File(arguments.last).writeAsBytes([1]);
    }
    return '';
  }
}
