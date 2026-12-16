import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:spin_cut_studio/audio_engine/audio_engine.dart';
import 'package:spin_cut_studio/projects/data/project_store.dart';

const _range = AudioRange(
  Duration(milliseconds: 1237),
  Duration(milliseconds: 4863),
);
const _position = Duration(milliseconds: 2501);

void main() {
  test(
    'Conserva el origen al sustituir y retirar un render de un proyecto v2',
    () async {
      final support = await _workspace();
      final input = await File('${support.path}/mezcla.mp3')
          .writeAsBytes([7, 2, 5]);
      final mix = await File('${support.path}/mezcla.wav').writeAsBytes([8]);
      final store = ProjectStore(supportDirectory: () async => support);
      final project = await store.create(
        name: 'mezcla.mp3',
        source: input,
        range: _range,
        position: _position,
        editedSource: mix,
        splits: const [Duration(seconds: 2)],
      );
      final restored = (await store.list()).projects.single.project;
      expect(restored.splits, [const Duration(seconds: 2)]);
      final previous = await store.source(restored);
      expect(previous.path, endsWith('/audio.wav'));
      expect(await previous.readAsBytes(), [8]);

      await mix.writeAsBytes([9]);
      final next = await store.update(project, editedSource: mix);
      expect(await previous.exists(), isFalse);
      expect(await (await store.source(next)).readAsBytes(), [9]);
      final original = await store.update(next, clearEdited: true);
      expect(await (await store.source(original)).readAsBytes(), [7, 2, 5]);
      expect(await input.readAsBytes(), [7, 2, 5]);
    },
  );

  test(
    'Reabre y actualiza proyectos sin modificar ni duplicar el audio original',
    () async {
      final support = await _workspace();
      final input = await File('${support.path}/mezcla.wav')
          .writeAsBytes([7, 2, 5]);
      final store = ProjectStore(supportDirectory: () async => support);
      final first = await store.create(
        name: 'mezcla.wav',
        source: input,
        range: _range,
        position: _position,
      );
      final second = await store.create(
        name: 'otra.wav',
        source: input,
        range: _range,
        position: Duration.zero,
      );

      final reopened = ProjectStore(supportDirectory: () async => support);
      final listing = await reopened.list();
      expect(listing.projects.map((entry) => entry.project.id), [
        second.id,
        first.id,
      ]);
      expect(listing.projects.last.project.range.start, _range.start);
      expect(listing.projects.last.project.range.end, _range.end);
      expect(listing.projects.last.project.position, _position);
      final savedAudio = await reopened.source(first);
      expect(await savedAudio.readAsBytes(), [7, 2, 5]);
      final recent = first.withActivity(
        second.recentAt.add(const Duration(seconds: 1)),
        range: const AudioRange(Duration.zero, Duration(seconds: 2)),
      );
      await reopened.update(recent);
      final updated = await store.list();
      expect(updated.projects.first.project.id, first.id);
      expect(
        updated.projects.first.project.range.end,
        const Duration(seconds: 2),
      );
      expect(await savedAudio.readAsBytes(), [7, 2, 5]);
      await reopened.delete(recent);
      expect(await savedAudio.exists(), isFalse);
      expect(await input.readAsBytes(), [7, 2, 5]);
      expect((await store.list()).projects.single.project.id, second.id);
    },
  );

  test('Un guardado fallido no publica un proyecto incompleto', () async {
    final support = await _workspace();
    final store = ProjectStore(supportDirectory: () async => support);
    await expectLater(
      store.create(
        name: 'ausente.wav',
        source: File('${support.path}/ausente.wav'),
        range: _range,
        position: _position,
      ),
      throwsA(isA<FileSystemException>()),
    );
    expect((await store.list()).projects, isEmpty);
    expect(await Directory('${support.path}/projects').list().isEmpty, isTrue);
  });

  test('Distingue un audio ausente de metadatos ilegibles y conserva ambos registros', () async {
    final support = await _workspace();
    final input = await File('${support.path}/origen.wav').writeAsBytes([3]);
    final store = ProjectStore(supportDirectory: () async => support);
    final missing = await store.create(
      name: 'ausente.wav',
      source: input,
      range: _range,
      position: _position,
    );
    final invalid = await store.create(
      name: 'incompatible.wav',
      source: input,
      range: _range,
      position: _position,
    );
    await (await store.source(missing)).delete();
    final manifest = File(
      '${(await store.source(invalid)).parent.path}/project.json',
    );
    await manifest.writeAsString('{"version":2}');
    final listing = await store.list();
    expect(listing.projects.single.project.id, missing.id);
    expect(listing.projects.single.available, isFalse);
    expect(listing.unreadable, 1);
    expect(await manifest.readAsString(), '{"version":2}');
  });
}

Future<Directory> _workspace() async {
  final directory = await Directory.systemTemp.createTemp(
    'spincut-project-test-',
  );
  addTearDown(() => directory.delete(recursive: true));
  return directory;
}
