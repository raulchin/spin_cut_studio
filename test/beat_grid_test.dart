import 'package:flutter_test/flutter_test.dart';
import 'package:spin_cut_studio/audio_engine/audio_engine.dart';
import 'package:spin_cut_studio/audio_engine/beat_analysis.dart';
import 'package:spin_cut_studio/editor/application/beat_grid.dart';

Duration ms(int value) => Duration(milliseconds: value);

void main() {
  test('Ajusta las cinco resoluciones respetando el ancla y los límites', () {
    final grid = BeatGrid.manual(120, ms(1250), ms(20000));
    Duration? snap(
      int value,
      BeatResolution resolution, {
      int min = 0,
      int max = 20000,
    }) => grid.nearest(ms(value), ms(min), ms(max), resolution);
    expect(snap(1396, BeatResolution.quarter), ms(1375));
    expect(snap(1440, BeatResolution.half), ms(1500));
    expect(snap(1440, BeatResolution.one), ms(1250));
    expect(snap(1910, BeatResolution.two), ms(2250));
    expect(snap(1910, BeatResolution.four), ms(1250));
    expect(snap(1440, BeatResolution.one, min: 1500, max: 1900), ms(1750));
    expect(snap(1440, BeatResolution.one, min: 1500, max: 1700), isNull);
    expect(grid.count(AudioRange(ms(0), ms(20000))), closeTo(40, .001));
    for (final beats in [4, 8, 16, 32]) {
      final loop = grid.loop(ms(1230), beats, ms(20000))!;
      expect(loop.start, ms(1250));
      expect(loop.end - loop.start, ms(beats * 500));
      expect(grid.count(loop), beats);
    }
    expect(grid.loop(ms(18700), 4, ms(20000)), isNull);
  });

  test('Interpola el tempo local y evita tramos inciertos', () {
    final grid = BeatGrid.detected(
      BeatAnalysis([
        for (final (time, linked) in [
          (200, false),
          (700, true),
          (1200, true),
          (1800, true),
          (2400, true),
          (4200, false),
          (4800, true),
        ])
          (
            micros: time * 1000,
            confidence: .9,
            downbeat: time == 200,
            linked: linked,
          ),
      ]),
    );
    expect(
      grid.nearest(ms(1480), ms(0), ms(6000), BeatResolution.half),
      ms(1500),
    );
    expect(grid.nearest(ms(3330), ms(0), ms(6000), BeatResolution.one), isNull);
    expect(grid.count(AudioRange(ms(950), ms(2100))), 2);
    expect(grid.count(AudioRange(ms(2400), ms(4200))), isNull);
    expect(grid.loop(ms(200), 4, ms(6000))?.end, ms(2400));
    expect(grid.loop(ms(700), 4, ms(6000)), isNull);
    final lines = grid.lines(0, 1700000, 200).toList();
    expect(lines.where((line) => line.downbeat).single.micros, 200000);
    expect(lines.every((line) => line.micros <= 1700000), isTrue);
  });
}
