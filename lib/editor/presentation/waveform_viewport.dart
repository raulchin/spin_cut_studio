import 'dart:math' as math;

import '../../audio_engine/waveform/waveform_cache.dart';

class WaveformViewport {
  const WaveformViewport(this.start, this.length);

  final double start;
  final double length;

  double get end => start + length;

  static double minimum(double total, double width) =>
      math.min(total, waveformLevels.first * width);

  WaveformViewport transform({
    required double total,
    required double width,
    required double from,
    required double to,
    required double scale,
  }) {
    final anchor = start + length * from / width;
    final visible = (length / scale).clamp(minimum(total, width), total);
    final offset = (anchor - visible * to / width).clamp(0.0, total - visible);
    return WaveformViewport(offset, visible);
  }
}
