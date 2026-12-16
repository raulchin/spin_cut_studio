import 'package:material_ui/material_ui.dart';

import '../application/beat_grid.dart';
import 'timeline_painter.dart';
import 'waveform_viewport.dart';

class BeatGridPainter extends CustomPainter {
  const BeatGridPainter(
    this.grid,
    this.view,
    this.sampleRate,
    this.top,
    this.color,
  );

  final BeatGrid grid;
  final WaveformViewport view;
  final int sampleRate;
  final double top;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    const micros = Duration.microsecondsPerSecond;
    final from = (view.start * micros / sampleRate).ceil();
    final to = (view.end * micros / sampleRate).floor();
    final bottom = size.height - TimelinePainter.markerBandHeight;
    if (bottom <= top) return;
    canvas.clipRect(Rect.fromLTRB(0, top, size.width, bottom));
    final paint = Paint();
    for (final line in grid.lines(from, to, size.width)) {
      final x =
          (line.micros * sampleRate / micros - view.start) *
          size.width /
          view.length;
      paint
        ..color = color.withValues(
          alpha: line.downbeat ? .73 : (line.trusted ? .38 : .16),
        )
        ..strokeWidth = line.downbeat ? 1.5 : 1;
      canvas.drawLine(Offset(x, top), Offset(x, bottom), paint);
    }
  }

  @override
  bool shouldRepaint(BeatGridPainter oldDelegate) =>
      oldDelegate.grid != grid ||
      oldDelegate.view != view ||
      oldDelegate.sampleRate != sampleRate ||
      oldDelegate.top != top ||
      oldDelegate.color != color;
}

class MagnetIcon extends StatelessWidget {
  const MagnetIcon({super.key});

  @override
  Widget build(BuildContext context) => CustomPaint(
    size: const Size.square(24),
    painter: _MagnetPainter(
      IconTheme.of(context).color ?? Theme.of(context).colorScheme.onSurface,
    ),
  );
}

class _MagnetPainter extends CustomPainter {
  const _MagnetPainter(this.color);
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = 4
      ..style = PaintingStyle.stroke;
    canvas.save();
    canvas.scale(size.width / 24, size.height / 24);
    canvas.drawPath(
      Path()
        ..moveTo(5, 10)
        ..lineTo(5, 13)
        ..arcToPoint(
          const Offset(19, 13),
          radius: const Radius.circular(7),
          clockwise: false,
        )
        ..lineTo(19, 10),
      paint,
    );
    canvas.drawLine(const Offset(5, 3), const Offset(5, 8), paint);
    canvas.drawLine(const Offset(19, 3), const Offset(19, 8), paint);
    canvas.restore();
  }

  @override
  bool shouldRepaint(_MagnetPainter oldDelegate) => color != oldDelegate.color;
}
