import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';

import 'tempo_estimator.dart';

typedef DetectedBeat = ({
  int micros,
  double confidence,
  bool downbeat,
  bool linked,
});

class BeatAnalysis {
  BeatAnalysis(Iterable<DetectedBeat> beats) : beats = List.unmodifiable(beats);

  static const reliable = .45;
  final List<DetectedBeat> beats;

  int? get bpm {
    final intervals = <int>[
      for (var i = 1; i < beats.length; i++)
        if (beats[i].linked) beats[i].micros - beats[i - 1].micros,
    ]..sort();
    if (intervals.isEmpty) return null;
    return (60000000 / intervals[intervals.length ~/ 2]).round();
  }
}

const _hop = 80;
const _hopMicros = 10000;
const _fftSize = 512;
typedef _Onset = ({int frame, double strength, double bass});

Future<BeatAnalysis> analyzeBeatPcm(File file) async {
  final spectrum = _Spectrum();
  final novelty = <double>[];
  final bass = <double>[];
  final attacks = <double>[];
  var previous = 0.0;
  var energy = 0.0;
  var frames = 0;
  int? lowByte;
  await for (final bytes in file.openRead()) {
    for (final byte in bytes) {
      final low = lowByte;
      if (low == null) {
        lowByte = byte;
        continue;
      }
      lowByte = null;
      final sample = ((low | (byte << 8)).toSigned(16)) / 32768;
      spectrum.push(sample);
      energy += sample * sample;
      if (++frames % _hop != 0) continue;
      final level = math.sqrt(energy / _hop);
      attacks.add(math.max(0, level - previous));
      previous = level;
      energy = 0;
      final (flux, lowFlux) = spectrum.flux();
      novelty.add(flux);
      bass.add(lowFlux);
    }
  }
  return _trackBeats(_alignFlux(novelty, attacks), bass, attacks);
}

// La ventana FFT mira hacia atrás. Se centra su tiempo y se afina con
// el cambio de energía del bloque cercano, no con su muestra más alta.
List<double> _alignFlux(List<double> flux, List<double> attacks) => [
  for (var i = 0; i < flux.length; i++)
    flux[math.min(i + 2, flux.length - 1)] + 2 * attacks[i],
];

class _Spectrum {
  final _ring = Float64List(_fftSize);
  final _real = Float64List(_fftSize);
  final _imaginary = Float64List(_fftSize);
  final _last = Float64List(_fftSize ~/ 2);
  final _window = Float64List.fromList([
    for (var i = 0; i < _fftSize; i++)
      .5 - .5 * math.cos(2 * math.pi * i / (_fftSize - 1)),
  ]);
  final _reverse = [
    for (var i = 0; i < _fftSize; i++)
      int.parse(
        i.toRadixString(2).padLeft(9, '0').split('').reversed.join(),
        radix: 2,
      ),
  ];
  final _cos = [
    for (var i = 0; i < _fftSize ~/ 2; i++)
      math.cos(-2 * math.pi * i / _fftSize),
  ];
  final _sin = [
    for (var i = 0; i < _fftSize ~/ 2; i++)
      math.sin(-2 * math.pi * i / _fftSize),
  ];
  int _next = 0;

  void push(double sample) {
    _ring[_next] = sample;
    _next = (_next + 1) % _fftSize;
  }

  (double, double) flux() {
    for (var i = 0; i < _fftSize; i++) {
      _real[_reverse[i]] = _ring[(_next + i) % _fftSize] * _window[i];
      _imaginary[i] = 0;
    }
    for (var size = 2; size <= _fftSize; size *= 2) {
      for (var block = 0; block < _fftSize; block += size) {
        _butterflies(block, size);
      }
    }
    return _positiveFlux();
  }

  void _butterflies(int block, int size) {
    final half = size ~/ 2;
    for (var j = 0; j < half; j++) {
      final a = block + j;
      final b = a + half;
      final twiddle = j * (_fftSize ~/ size);
      final real = _real[b] * _cos[twiddle] - _imaginary[b] * _sin[twiddle];
      final imaginary =
          _real[b] * _sin[twiddle] + _imaginary[b] * _cos[twiddle];
      _real[b] = _real[a] - real;
      _imaginary[b] = _imaginary[a] - imaginary;
      _real[a] += real;
      _imaginary[a] += imaginary;
    }
  }

  (double, double) _positiveFlux() {
    final bands = List<double>.filled(3, 0);
    for (var i = 2; i < _last.length; i++) {
      final magnitude = math.log(
        1 + math.sqrt(_real[i] * _real[i] + _imaginary[i] * _imaginary[i]),
      );
      final band = i < 12 ? 0 : (i < 64 ? 1 : 2);
      bands[band] += math.max(0, magnitude - _last[i]);
      _last[i] = magnitude;
    }
    final low = bands[0] / 10;
    return (low + bands[1] / 52 + bands[2] / 192, low);
  }
}

BeatAnalysis _trackBeats(
  List<double> envelope,
  List<double> bass,
  List<double> attacks,
) {
  if (envelope.length < 400) return BeatAnalysis([]);
  final onsets = _findOnsets(envelope, bass, attacks);
  final guide = _tempoGuide(envelope);
  final beats = <DetectedBeat>[];
  var start = 0;
  for (var i = 1; i <= onsets.length; i++) {
    if (i < onsets.length && onsets[i].frame - onsets[i - 1].frame <= 120) {
      continue;
    }
    final segment = _bestPath(onsets.sublist(start, i), guide);
    if (segment.length >= 4) beats.addAll(_describe(segment, guide));
    start = i;
  }
  return BeatAnalysis(beats);
}

List<_Onset> _findOnsets(
  List<double> envelope,
  List<double> bass,
  List<double> attacks,
) {
  final sum = Float64List(envelope.length + 1);
  for (var i = 0; i < envelope.length; i++) {
    sum[i + 1] = sum[i] + envelope[i];
  }
  final onsets = <_Onset>[];
  for (var i = 0; i < envelope.length; i++) {
    final left = math.max(0, i - 20);
    final right = math.min(envelope.length, i + 21);
    final mean = (sum[right] - sum[left]) / (right - left);
    final value = envelope[i];
    if (value < math.max(.008, 2 * mean) ||
        (i > 0 && envelope[i - 1] >= value) ||
        (i + 1 < envelope.length && envelope[i + 1] > value)) {
      continue;
    }
    var frame = i;
    for (var j = math.max(0, i - 2); j <= math.min(i + 2, right - 1); j++) {
      if (attacks[j] > attacks[frame]) frame = j;
    }
    final onset = (
      frame: frame,
      strength: value,
      bass: bass[math.min(i + 2, bass.length - 1)],
    );
    if (onsets.isEmpty || frame - onsets.last.frame >= 8) {
      onsets.add(onset);
    } else if (onset.strength > onsets.last.strength) {
      onsets[onsets.length - 1] = onset;
    }
  }
  return onsets;
}

typedef _TempoWindow = ({int lag, Map<int, double> correlations});
const _tempoStep = 400;

List<_TempoWindow> _tempoGuide(List<double> envelope) {
  final windows = <_TempoWindow>[];
  for (var center = 0; center < envelope.length; center += _tempoStep) {
    final scores = tempoCorrelations(
      envelope,
      math.max(0, center - 450),
      math.min(envelope.length, center + 450),
    );
    final peak = scores.values.reduce(math.max);
    final lag = scores.keys.firstWhere((lag) => scores[lag]! >= peak * .95);
    windows.add((lag: lag, correlations: scores));
  }
  return windows;
}

_TempoWindow _localTempo(List<_TempoWindow> guide, int frame) =>
    guide[math.min((frame / _tempoStep).round(), guide.length - 1)];

double _support(_TempoWindow tempo, int interval) {
  var best = 0.0;
  for (
    var lag = math.max(30, interval - 3);
    lag <= math.min(100, interval + 3);
    lag++
  ) {
    best = math.max(best, tempo.correlations[lag]!);
  }
  return best;
}

List<_Onset> _bestPath(List<_Onset> onsets, List<_TempoWindow> guide) {
  if (onsets.isEmpty) return [];
  final score = Float64List(onsets.length);
  final previous = Int32List(onsets.length)..fillRange(0, onsets.length, -1);
  var best = 0;
  for (var i = 0; i < onsets.length; i++) {
    final onset = onsets[i];
    final reward = .25 + math.min(.65, onset.strength);
    score[i] = reward;
    final tempo = _localTempo(guide, onset.frame);
    for (var j = i - 1; j >= 0; j--) {
      final gap = onset.frame - onsets[j].frame;
      if (gap > 120) break;
      if (gap < 30) continue;
      final (interval, missed) = gap > tempo.lag * 1.65 && gap >= 60
          ? ((gap / 2).round(), true)
          : (gap, false);
      final support = _support(tempo, interval);
      final distance = (math.log(interval / tempo.lag)).abs();
      final prior = previous[j];
      final lastGap = prior < 0
          ? interval
          : onsets[j].frame - onsets[prior].frame;
      final change = math.min(1.0, math.log(interval / lastGap).abs());
      final candidate =
          score[j] +
          reward +
          support -
          1.6 * distance -
          .50 * change -
          (missed ? .7 : 0);
      if (candidate > score[i]) {
        score[i] = candidate;
        previous[i] = j;
      }
    }
    if (score[i] > score[best]) best = i;
  }
  final path = <_Onset>[];
  for (var i = best; i >= 0; i = previous[i]) {
    path.add(onsets[i]);
  }
  return path.reversed.toList();
}

List<DetectedBeat> _describe(List<_Onset> path, List<_TempoWindow> guide) {
  final confidence = Float64List(path.length);
  final links = List<bool>.filled(path.length, false);
  for (var i = 1; i < path.length; i++) {
    final interval = path[i].frame - path[i - 1].frame;
    final tempo = _localTempo(guide, (path[i].frame + path[i - 1].frame) ~/ 2);
    final support = _support(tempo, interval);
    if (support < .22 || interval > tempo.lag * 1.55) continue;
    final value = (.32 + support * .60).clamp(0.0, 1.0);
    confidence[i] = math.max(value, confidence[i]);
    confidence[i - 1] = math.max(value, confidence[i - 1]);
    links[i] = value >= BeatAnalysis.reliable;
  }
  final downbeats = <int>{};
  var first = 0;
  for (var i = 1; i <= path.length; i++) {
    if (i < path.length && links[i]) continue;
    downbeats.addAll(_meter(path, first, i));
    first = i;
  }
  return [
    for (var i = 0; i < path.length; i++)
      (
        micros: path[i].frame * _hopMicros,
        confidence: confidence[i],
        downbeat: downbeats.contains(i),
        linked: links[i],
      ),
  ];
}

Iterable<int> _meter(List<_Onset> path, int start, int end) sync* {
  // Un acento aislado no basta: debe repetirse en la misma fase.
  final candidates = <({int size, int phase, double agreement})>[];
  for (final size in [3, 4]) {
    final measures = (end - start) ~/ size;
    if (measures < 4) continue;
    final votes = List<int>.filled(size, 0);
    for (var bar = 0; bar < measures; bar++) {
      final offset = start + bar * size;
      final accents = [
        for (var i = 0; i < size; i++)
          (index: i, level: path[offset + i].strength + path[offset + i].bass),
      ]..sort((a, b) => b.level.compareTo(a.level));
      if (accents.first.level > accents[1].level * 1.25) {
        votes[accents.first.index]++;
      }
    }
    final peak = votes.reduce(math.max);
    candidates.add((
      size: size,
      phase: votes.indexOf(peak),
      agreement: peak / measures,
    ));
  }
  candidates.sort((a, b) => b.agreement.compareTo(a.agreement));
  if (candidates.isEmpty ||
      candidates.first.agreement < .80 ||
      (candidates.length > 1 &&
          candidates.first.agreement - candidates[1].agreement < .20)) {
    return;
  }
  final meter = candidates.first;
  for (var i = start + meter.phase; i < end; i += meter.size) {
    yield i;
  }
}
