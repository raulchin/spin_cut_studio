import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../audio_engine/audio_engine.dart';
import '../../audio_engine/waveform/waveform_cache.dart';
import '../../core/theme/studio_theme.dart';
import 'editor_time.dart';
import 'waveform_viewport.dart';

class TimelinePainter extends CustomPainter {
  const TimelinePainter(
    this.view,
    this.cache,
    this.slice,
    this.colors, {
    required this.selection,
    required this.textScaler,
    this.waveformTop = rulerHeight,
  });

  static const rulerHeight = 32.0;
  static const markerBandHeight = 24.0;
  static const _tickSpacing = 64.0;
  final WaveformViewport view;
  final WaveformCache cache;
  final WaveformSlice? slice;
  final ColorScheme colors;
  final AudioRange selection;
  final TextScaler textScaler;
  final double waveformTop;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.clipRect(Offset.zero & size);
    _drawRuler(canvas, size);
    final bottom = size.height - markerBandHeight;
    final channelHeight = (bottom - waveformTop) / cache.channels;
    final selectedArea = Rect.fromLTRB(
      _selectionX(selection.start, size.width),
      waveformTop,
      _selectionX(selection.end, size.width),
      bottom,
    );
    for (var channel = 0; channel < cache.channels; channel++) {
      _drawChannel(
        canvas,
        size.width,
        waveformTop + channelHeight * (channel + .5),
        channelHeight,
        channel,
        selectedArea,
      );
    }
  }

  double _x(double frame, double width) =>
      (frame - view.start) * width / view.length;

  double _selectionX(Duration time, double width) => _x(
    time.inMicroseconds * cache.sampleRate / Duration.microsecondsPerSecond,
    width,
  ).clamp(0.0, width);

  void _drawRuler(Canvas canvas, Size size) {
    final secondsPerTick =
        view.length /
        cache.sampleRate /
        math.max(1, size.width / (_tickSpacing * textScaler.scale(1)));
    final magnitude = math
        .pow(10, (math.log(secondsPerTick) / math.ln10).floor())
        .toDouble();
    final interval = [1, 2, 5, 10]
        .map((value) => value * magnitude)
        .firstWhere((value) => value >= secondsPerTick);
    final grid = Paint()..color = colors.outlineVariant.withValues(alpha: .65);
    final bottom = size.height - markerBandHeight;
    canvas.drawLine(
      Offset(0, rulerHeight),
      Offset(size.width, rulerHeight),
      grid,
    );
    final first = (view.start / cache.sampleRate / interval).ceil();
    final last = (view.end / cache.sampleRate / interval).floor();
    for (var tick = first; tick <= last; tick++) {
      final seconds = tick * interval;
      final x = _x(seconds * cache.sampleRate, size.width);
      if (waveformTop > rulerHeight) {
        canvas.drawLine(Offset(x, 23), Offset(x, rulerHeight), grid);
        canvas.drawLine(Offset(x, waveformTop), Offset(x, bottom), grid);
      } else {
        canvas.drawLine(Offset(x, 23), Offset(x, bottom), grid);
      }
      if (tick < last) {
        final minorX = _x(
          (seconds + interval / 2) * cache.sampleRate,
          size.width,
        );
        canvas.drawLine(Offset(minorX, 27), Offset(minorX, rulerHeight), grid);
      }
      final label = TextPainter(
        text: TextSpan(
          text: editorTime(
            Duration(milliseconds: (seconds * 1000).round()),
            precise: interval < 1,
          ),
          style: TextStyle(
            color: colors.onSurfaceVariant,
            fontSize: 11,
            fontFamily: StudioTheme.timeFontFamily,
          ),
        ),
        textDirection: TextDirection.ltr,
        textScaler: textScaler,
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
    Rect selectedArea,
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
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..isAntiAlias = false;
    if (selectedArea.width < width) {
      canvas.drawPath(
        path,
        paint
          ..color = colors.secondary.withValues(
            alpha: channel.isEven ? .95 : .86,
          ),
      );
    }
    if (!selectedArea.isEmpty) {
      canvas.save();
      canvas.clipRect(selectedArea, doAntiAlias: false);
      canvas.drawPath(
        path,
        paint
          ..color = colors.primary.withValues(alpha: channel.isEven ? 1 : .78),
      );
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(TimelinePainter oldDelegate) =>
      oldDelegate.view.start != view.start ||
      oldDelegate.view.length != view.length ||
      oldDelegate.cache.channels != cache.channels ||
      oldDelegate.cache.sampleRate != cache.sampleRate ||
      oldDelegate.slice != slice ||
      oldDelegate.selection.start != selection.start ||
      oldDelegate.selection.end != selection.end ||
      oldDelegate.textScaler != textScaler ||
      oldDelegate.waveformTop != waveformTop ||
      oldDelegate.colors != colors;
}

class PlayheadPainter extends CustomPainter {
  const PlayheadPainter(
    this.fraction,
    this.color, {
    this.waveformTop = TimelinePainter.rulerHeight,
  });

  final double fraction;
  final Color color;
  final double waveformTop;

  @override
  void paint(Canvas canvas, Size size) {
    if (fraction < 0 || fraction > 1) return;
    final x = (fraction * size.width)
        .clamp(1.0, math.max(1.0, size.width - 1))
        .toDouble();
    canvas.drawLine(
      Offset(x, waveformTop),
      Offset(x, size.height - TimelinePainter.markerBandHeight),
      Paint()
        ..color = color
        ..strokeWidth = 2,
    );
  }

  @override
  bool shouldRepaint(PlayheadPainter oldDelegate) =>
      fraction != oldDelegate.fraction ||
      color != oldDelegate.color ||
      waveformTop != oldDelegate.waveformTop;
}

class SplitPainter extends CustomPainter {
  const SplitPainter(
    this.view,
    this.splits,
    this.rate,
    this.color, {
    this.waveformTop = TimelinePainter.rulerHeight,
  });

  final WaveformViewport view;
  final List<Duration> splits;
  final int rate;
  final Color color;
  final double waveformTop;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = 1.5;
    for (final point in splits) {
      final frame =
          point.inMicroseconds * rate / Duration.microsecondsPerSecond;
      final x = (frame - view.start) * size.width / view.length;
      if (x < 0 || x > size.width) continue;
      final bottom = size.height - TimelinePainter.markerBandHeight;
      for (var y = waveformTop; y < bottom; y += 8) {
        canvas.drawLine(
          Offset(x, y),
          Offset(x, math.min(y + 4, bottom)),
          paint,
        );
      }
    }
  }

  @override
  bool shouldRepaint(SplitPainter oldDelegate) =>
      oldDelegate.view != view ||
      oldDelegate.splits != splits ||
      oldDelegate.rate != rate ||
      oldDelegate.waveformTop != waveformTop ||
      oldDelegate.color != color;
}
