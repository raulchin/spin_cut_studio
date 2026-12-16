import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:spin_cut_studio/app/workspace_recovery.dart';

void main() {
  test(
    'Retira temporales abandonados y conserva archivos y proyectos ajenos',
    () async {
      final root = await Directory.systemTemp.createTemp(
        'spincut-recovery-test-',
      );
      addTearDown(() async {
        if (await root.exists()) await root.delete(recursive: true);
      });
      final cache = await Directory('${root.path}/cache').create();
      final projects = await Directory('${root.path}/projects').create();
      final track = await cache.createTemp('spincut-track-');
      final render = await cache.createTemp('spincut-export-');
      final draft = await projects.createTemp('.draft-');
      final deleted = await Directory(
        '${projects.path}/.deleted-project-42-aBc123',
      ).create();
      final project = await Directory('${projects.path}/project-42-aBc123')
          .create();
      final original = await File('${project.path}/audio.wav')
          .writeAsString('audio');
      final other = await cache.createTemp('export-');
      await Link('${cache.path}/spincut-edit-ABC123').create(project.path);

      await recoverInterruptedWork(
        cacheDirectory: () async => cache,
        supportDirectory: () async => root,
      );
      for (final removed in [track, render, draft, deleted]) {
        expect(await removed.exists(), isFalse);
      }
      expect(await Link('${cache.path}/spincut-edit-ABC123').exists(), isTrue);
      expect(await original.readAsString(), 'audio');
      expect(await other.exists(), isTrue);

      final link = await Link('${root.path}/linked-cache').create(cache.path);
      final another = await cache.createTemp('spincut-edit-');
      await recoverInterruptedWork(
        cacheDirectory: () async => Directory(link.path),
        supportDirectory: () async => root,
      );
      expect(await another.exists(), isTrue);
    },
  );
}
