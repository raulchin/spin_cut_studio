import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../audio_engine/waveform/waveform_cache.dart';
import '../../core/theme/studio_theme.dart';
import 'waveform_viewport.dart';

class TimelinePainter extends CustomPainter {
  const TimelinePainter(this.view, this.cache, this.slice, this.colors);

  static const rulerHeight = 32.0;
  static const _tickSpacing = 92.0;
  final WaveformViewport view;
  final WaveformCache cache;
  final WaveformSlice? slice;
  final ColorScheme colors;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.clipRect(Offset.zero & size);
    _drawRuler(canvas, size);
    final channelHeight = (size.height - rulerHeight) / cache.channels;
    for (var channel = 0; channel < cache.channels; channel++) {
      _drawChannel(
        canvas,
        size.width,
        rulerHeight + channelHeight * (channel + .5),
        channelHeight,
        channel,
      );
    }
  }

  double _x(double frame, double width) =>
      (frame - view.start) * width / view.length;

  void _drawRuler(Canvas canvas, Size size) {
    final secondsPerTick =
        view.length / cache.sampleRate / math.max(1, size.width / _tickSpacing);
    final magnitude = math
        .pow(10, (math.log(secondsPerTick) / math.ln10).floor())
        .toDouble();
    final interval = [1, 2, 5, 10]
        .map((value) => value * magnitude)
        .firstWhere((value) => value >= secondsPerTick);
    final grid = Paint()..color = colors.outlineVariant;
    final first = (view.start / cache.sampleRate / interval).ceil();
    final last = (view.end / cache.sampleRate / interval).floor();
    for (var tick = first; tick <= last; tick++) {
      final seconds = tick * interval;
      final x = _x(seconds * cache.sampleRate, size.width);
      canvas.drawLine(Offset(x, 20), Offset(x, size.height), grid);
      final label = TextPainter(
        text: TextSpan(
          text: _timeLabel((seconds * 1000).round(), interval < 1),
          style: TextStyle(
            color: colors.onSurfaceVariant,
            fontSize: 10,
            fontFamily: StudioTheme.timeFontFamily,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      if (x + label.width + 3 <= size.width) {
        label.paint(canvas, Offset(x + 3, 3));
      }
      label.dispose();
    }
  }

  void _drawChannel(
    Canvas canvas,
    double width,
    double center,
    double height,
    int channel,
  ) {
    canvas.drawLine(
      Offset(0, center),
      Offset(width, center),
      Paint()..color = colors.outlineVariant,
    );
    final peaks = slice;
    if (peaks == null) return;
    final stride = 2 * cache.channels;
    final path = Path();
    for (
      var index = 0;
      index + stride <= peaks.values.length;
      index += stride
    ) {
      final frame = (peaks.firstPeak + index ~/ stride) * peaks.framesPerPeak;
      if (frame + peaks.framesPerPeak <= view.start || frame >= view.end) {
        continue;
      }
      final x = _x(math.max(frame.toDouble(), view.start), width);
      final low = peaks.values[index + channel * 2];
      final high = peaks.values[index + channel * 2 + 1];
      final scale = height * .46 / 32768;
      final top = center - high * scale;
      path.moveTo(x, top);
      path.lineTo(x, math.max(top + 1, center - low * scale));
    }
    canvas.drawPath(
      path,
      Paint()
        ..color = channel.isEven ? colors.primary : colors.secondary
        ..style = PaintingStyle.stroke
        ..isAntiAlias = false,
    );
  }

  @override
  bool shouldRepaint(TimelinePainter oldDelegate) =>
      oldDelegate.view.start != view.start ||
      oldDelegate.view.length != view.length ||
      oldDelegate.cache.channels != cache.channels ||
      oldDelegate.cache.sampleRate != cache.sampleRate ||
      oldDelegate.slice != slice ||
      oldDelegate.colors != colors;
}

class PlayheadPainter extends CustomPainter {
  const PlayheadPainter(this.fraction, this.color);

  final double fraction;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    if (fraction < 0 || fraction > 1) return;
    final x = fraction * size.width;
    canvas.drawLine(
      Offset(x, TimelinePainter.rulerHeight),
      Offset(x, size.height),
      Paint()
        ..color = color
        ..strokeWidth = 2,
    );
  }

  @override
  bool shouldRepaint(PlayheadPainter oldDelegate) =>
      fraction != oldDelegate.fraction || color != oldDelegate.color;
}

String _timeLabel(int milliseconds, bool precise) {
  final duration = Duration(milliseconds: milliseconds);
  final hours = duration.inHours;
  final minutes = (duration.inMinutes % 60).toString().padLeft(2, '0');
  final seconds = (duration.inSeconds % 60).toString().padLeft(2, '0');
  final time = hours == 0 ? '$minutes:$seconds' : '$hours:$minutes:$seconds';
  return precise
      ? '$time.${(milliseconds % 1000).toString().padLeft(3, '0')}'
      : time;
}
