import 'dart:math' as math;

import '../../audio_engine/audio_engine.dart';
import '../../audio_engine/beat_analysis.dart';

enum BeatResolution {
  quarter('¼', 1),
  half('½', 2),
  one('1', 4),
  two('2', 8),
  four('4', 16);

  const BeatResolution(this.label, this.ticks);
  final String label;
  final int ticks;
}

class BeatGrid {
  static const _ticksPerBeat = 4;
  static const _edgeToleranceMicros = 300000;

  BeatGrid.detected(BeatAnalysis analysis)
    : _beats = analysis.beats,
      _period = null,
      _origin = 0,
      _count = analysis.beats.length,
      _anchor = math.max(
        0,
        analysis.beats.indexWhere(
          (beat) => beat.confidence >= BeatAnalysis.reliable,
        ),
      ),
      _breaks = _linkBreaks(analysis.beats),
      _downbeats = [
        for (var i = 0; i < analysis.beats.length; i++)
          if (analysis.beats[i].downbeat) i,
      ];

  factory BeatGrid.manual(double bpm, Duration origin, Duration maximum) {
    final period = 60000000 / bpm;
    // Se conserva la fase aunque el usuario sitúe el ancla más adelante.
    final before = (origin.inMicroseconds / period).ceil();
    final first = origin.inMicroseconds - before * period;
    return BeatGrid._fixed(
      period,
      first,
      ((maximum.inMicroseconds - first) / period).ceil() + 1,
      before,
    );
  }

  BeatGrid._fixed(this._period, this._origin, this._count, this._anchor)
    : _breaks = const [],
      _downbeats = const [],
      _beats = const [];

  final List<DetectedBeat> _beats;
  final List<int> _breaks;
  final List<int> _downbeats;
  final double? _period;
  final double _origin;
  final int _count;
  final int _anchor;

  static List<int> _linkBreaks(List<DetectedBeat> beats) {
    var breaks = 0;
    return [for (final beat in beats) beat.linked ? breaks : ++breaks];
  }

  int _micros(int index) => _period == null
      ? _beats[index].micros
      : (_origin + index * _period).round();

  bool _trusted(int index) =>
      _period != null || _beats[index].confidence >= BeatAnalysis.reliable;

  bool _connected(int first, int last) =>
      _trusted(first) &&
      _trusted(last) &&
      (_period != null || _breaks[first] == _breaks[last]);

  int _lowerBound(int micros) => _search(_count, (i) => _micros(i) >= micros);

  int _search(int count, bool Function(int) matches) {
    var low = 0;
    var high = count;
    while (low < high) {
      final middle = (low + high) ~/ 2;
      if (matches(middle)) {
        high = middle;
      } else {
        low = middle + 1;
      }
    }
    return low;
  }

  int _tickTime(int tick) {
    final beat = tick ~/ _ticksPerBeat;
    final part = tick % _ticksPerBeat;
    final start = _micros(beat);
    if (part == 0) return start;
    return start + ((_micros(beat + 1) - start) * part / _ticksPerBeat).round();
  }

  bool _validTick(int tick) {
    final beat = tick ~/ _ticksPerBeat;
    return tick % _ticksPerBeat == 0
        ? _trusted(beat)
        : _connected(beat, beat + 1);
  }

  Duration? nearest(
    Duration time,
    Duration minimum,
    Duration maximum,
    BeatResolution resolution,
  ) {
    if (_count == 0 ||
        maximum < minimum ||
        _inUncertainGap(time.inMicroseconds)) {
      return null;
    }
    final step = resolution.ticks;
    final first = (_anchor * _ticksPerBeat) % step;
    final last = (_count - 1) * _ticksPerBeat;
    if (first > last) return null;
    final slots = (last - first) ~/ step + 1;
    int tick(int slot) => first + slot * step;
    final low = _search(
      slots,
      (i) => _tickTime(tick(i)) >= minimum.inMicroseconds,
    );
    final high = _search(
      slots,
      (i) => _tickTime(tick(i)) > maximum.inMicroseconds,
    );
    final target = time.inMicroseconds.clamp(
      minimum.inMicroseconds,
      maximum.inMicroseconds,
    );
    final middle = _search(
      slots,
      (i) => _tickTime(tick(i)) >= target,
    ).clamp(low, high);
    final before = _candidate(middle - 1, low - 1, -1, tick, target);
    final after = _candidate(middle, high, 1, tick, target);
    if (before == null && after == null) return null;
    final chosen =
        after == null || (before != null && target - before <= after - target)
        ? before!
        : after;
    return Duration(microseconds: chosen);
  }

  int? _candidate(
    int start,
    int stop,
    int step,
    int Function(int) tick,
    int target,
  ) {
    for (var i = start; i != stop; i += step) {
      final micros = _tickTime(tick(i));
      if (_inUncertainGap((micros + target) ~/ 2) ||
          !_sameRun(target, micros)) {
        return null;
      }
      if (_validTick(tick(i))) return micros;
    }
    return null;
  }

  bool _sameRun(int target, int candidate) {
    if (_period != null) return true;
    final a = _lowerBound(math.min(target, candidate)).clamp(0, _count - 1);
    final b = _lowerBound(math.max(target, candidate)).clamp(0, _count - 1);
    return _breaks[a] == _breaks[b];
  }

  bool _inUncertainGap(int micros) {
    if (_period != null || _count == 0) return false;
    final i = _lowerBound(micros);
    if (i < _count && micros == _micros(i)) return !_trusted(i);
    if (i == 0 || i == _count) {
      final edge = i == 0 ? 0 : _count - 1;
      return !_trusted(edge) ||
          (micros - _micros(edge)).abs() > _edgeToleranceMicros;
    }
    return !_connected(i - 1, i);
  }

  bool canSnapAt(Duration time) =>
      _count > 0 && !_inUncertainGap(time.inMicroseconds);

  AudioRange? loop(Duration around, int beats, Duration maximum) {
    if (_count == 0 || beats <= 0) return null;
    final firstReliable = Duration(microseconds: _micros(_anchor));
    final start = nearest(
      around < firstReliable ? firstReliable : around,
      Duration.zero,
      maximum,
      BeatResolution.one,
    );
    if (start == null) return null;
    final first = _lowerBound(start.inMicroseconds);
    final last = first + beats;
    if (last >= _count || !_connected(first, last)) return null;
    final end = Duration(microseconds: _micros(last));
    return end <= maximum ? AudioRange(start, end) : null;
  }

  double? count(AudioRange selection) {
    final start = _coordinate(selection.start.inMicroseconds);
    final end = _coordinate(selection.end.inMicroseconds);
    if (start == null ||
        end == null ||
        !_connected(start.floor(), end.ceil())) {
      return null;
    }
    return end - start;
  }

  double? _coordinate(int micros) {
    final i = _lowerBound(micros);
    if (i < _count && micros == _micros(i)) return i.toDouble();
    if (i == 0 || i == _count || !_connected(i - 1, i)) return null;
    return i - 1 + (micros - _micros(i - 1)) / (_micros(i) - _micros(i - 1));
  }

  Iterable<({int micros, bool downbeat, bool trusted})> lines(
    int from,
    int to,
    double width,
  ) sync* {
    final first = _lowerBound(from);
    final last = _lowerBound(to + 1);
    final stride = math.max(
      1,
      ((last - first) * 9 / math.max(1, width)).ceil(),
    );
    var i = first + (_anchor - first) % stride;
    for (; i < last; i += stride) {
      yield (micros: _micros(i), downbeat: false, trusted: _trusted(i));
    }
    final barStep = math.max(1, (stride / 3).ceil());
    var bar = _search(_downbeats.length, (i) => _downbeats[i] >= first);
    bar += (-bar) % barStep;
    for (; bar < _downbeats.length && _downbeats[bar] < last; bar += barStep) {
      yield (micros: _micros(_downbeats[bar]), downbeat: true, trusted: true);
    }
  }
}
