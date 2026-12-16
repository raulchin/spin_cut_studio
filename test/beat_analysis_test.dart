import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:spin_cut_studio/audio_engine/beat_analysis.dart';

import 'support/beat_fixture.dart';

void main() {
  late File file;
  setUp(() async {
    final work = await Directory.systemTemp.createTemp('beat-analysis-');
    addTearDown(() => work.delete(recursive: true));
    file = File('${work.path}/mono.pcm');
  });

  test('Conserva fase y distingue el compás de los ataques débiles', () async {
    final expected = [for (var i = 0; i < 28; i++) 337 + i * 500];
    await writeClicks(file, 14500, [
      for (var i = 0; i < expected.length; i++) ...[
        (expected[i], i % 4 == 0 ? 20000 : 8500),
        (expected[i] + 250, 1800),
      ],
    ]);
    final result = await analyzeBeatPcm(file);
    final reliable = result.beats
        .where((point) => point.confidence >= BeatAnalysis.reliable)
        .toList();
    expect(result.bpm, 120);
    expect(reliable, hasLength(expected.length));
    final errors = [
      for (var i = 0; i < expected.length; i++)
        (reliable[i].micros / 1000 - expected[i]).abs(),
    ]..sort();
    expect(errors[errors.length ~/ 2], lessThanOrEqualTo(25));
    expect(reliable.first.micros / 1000, closeTo(337, 25));
    expect(
      [
        for (final point in reliable)
          if (point.downbeat) ((point.micros / 1000 - 337) / 500).round(),
      ],
      [0, 4, 8, 12, 16, 20, 24],
    );
  });

  test('Sigue un cambio de 120 a 100 BPM sin reiniciar la fase', () async {
    final expected = [
      for (var i = 0; i < 24; i++) 410 + i * 500,
      for (var i = 0; i < 22; i++) 12410 + i * 600,
    ];
    await writeClicks(file, 25800, [
      for (final time in expected) (time, 13000),
    ]);
    final analysis = await analyzeBeatPcm(file);
    final positions = [
      for (final point in analysis.beats)
        if (point.confidence >= BeatAnalysis.reliable) point.micros / 1000,
    ];
    expect(
      positions.where((time) => time > 4500 && time < 9500),
      hasLength(10),
    );
    expect(
      positions.where((time) => time > 17500 && time < 23500),
      hasLength(10),
    );
    for (final time in [5410, 10410, 18410, 24410]) {
      expect(
        positions.any((position) => (position - time).abs() <= 25),
        isTrue,
      );
    }
    expect(analysis.beats.where((point) => point.downbeat), isEmpty);
  });

  test('El silencio intermedio no se rellena con pulsos fiables', () async {
    await writeClicks(file, 14000, [
      for (var i = 0; i < 8; i++) (200 + i * 500, 10000),
      for (var i = 0; i < 8; i++) (9200 + i * 500, 10000),
    ]);
    final analysis = await analyzeBeatPcm(file);
    expect(analysis.bpm, 120);
    expect(
      analysis.beats.where(
        (beat) => beat.micros > 4000000 && beat.micros < 9000000,
      ),
      isEmpty,
    );
    final restart = analysis.beats.firstWhere((beat) => beat.micros > 9000000);
    expect(restart.linked, isFalse);
    await writeClicks(file, 5000, []);
    expect((await analyzeBeatPcm(file)).bpm, isNull);
  });
}
