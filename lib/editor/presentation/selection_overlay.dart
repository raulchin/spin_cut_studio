import 'package:material_ui/material_ui.dart';

import '../../audio_engine/audio_engine.dart';
import '../../core/l10n/generated/app_localizations.dart';
import 'timeline_painter.dart';
import 'waveform_viewport.dart';

class CutSelectionOverlay extends StatelessWidget {
  const CutSelectionOverlay({
    super.key,
    required this.range,
    required this.view,
    required this.sampleRate,
    required this.width,
    required this.move,
  });

  final AudioRange range;
  final WaveformViewport view;
  final int sampleRate;
  final double width;
  final void Function(bool start, Duration position)? move;

  double _x(Duration position) =>
      (position.inMicroseconds * sampleRate / Duration.microsecondsPerSecond -
          view.start) *
      width /
      view.length;

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    final colors = Theme.of(context).colorScheme;
    final start = _x(range.start);
    final end = _x(range.end);
    return Stack(
      children: [
        Positioned.fill(
          child: IgnorePointer(
            child: CustomPaint(
              painter: _SelectionPainter(start, end, colors.tertiary),
            ),
          ),
        ),
        if (start >= 0 && start <= width)
          _handle(true, start, range.start, colors, strings.cutStartMarker),
        if (end >= 0 && end <= width)
          _handle(false, end, range.end, colors, strings.cutEndMarker),
      ],
    );
  }

  Widget _handle(
    bool start,
    double x,
    Duration time,
    ColorScheme colors,
    String label,
  ) {
    const target = 44.0;
    final size = width < target ? width : target;
    return Positioned(
      left: (x - size / 2).clamp(0.0, width - size),
      top: start ? TimelinePainter.rulerHeight : null,
      bottom: start ? null : 0,
      width: size,
      height: target,
      child: _Marker(
        key: ValueKey(start),
        time: time,
        label: label,
        color: colors.tertiary,
        foreground: colors.onTertiary,
        icon: start ? Icons.first_page : Icons.last_page,
        microsPerPixel:
            view.length * Duration.microsecondsPerSecond / width / sampleRate,
        move: move == null ? null : (position) => move!(start, position),
      ),
    );
  }
}

class _Marker extends StatefulWidget {
  const _Marker({
    super.key,
    required this.time,
    required this.label,
    required this.color,
    required this.foreground,
    required this.icon,
    required this.microsPerPixel,
    required this.move,
  });

  final Duration time;
  final String label;
  final Color color;
  final Color foreground;
  final IconData icon;
  final double microsPerPixel;
  final ValueChanged<Duration>? move;

  @override
  State<_Marker> createState() => _MarkerState();
}

class _MarkerState extends State<_Marker> {
  double _dragTime = 0;

  @override
  Widget build(BuildContext context) => Semantics(
    label: widget.label,
    child: GestureDetector(
      behavior: widget.move == null
          ? HitTestBehavior.deferToChild
          : HitTestBehavior.opaque,
      onHorizontalDragStart: widget.move == null
          ? null
          : (_) {
              _dragTime = widget.time.inMicroseconds.toDouble();
            },
      onHorizontalDragUpdate: widget.move == null
          ? null
          : (details) {
              _dragTime += details.delta.dx * widget.microsPerPixel;
              widget.move!(Duration(microseconds: _dragTime.round()));
            },
      child: Center(
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: widget.color,
            shape: BoxShape.circle,
          ),
          child: Icon(widget.icon, size: 24, color: widget.foreground),
        ),
      ),
    ),
  );
}

class _SelectionPainter extends CustomPainter {
  const _SelectionPainter(this.start, this.end, this.color);

  final double start;
  final double end;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    const top = TimelinePainter.rulerHeight;
    final left = start.clamp(0.0, size.width);
    final right = end.clamp(0.0, size.width);
    canvas.drawRect(
      Rect.fromLTRB(left, top, right, size.height),
      Paint()..color = color.withValues(alpha: .16),
    );
    final line = Paint()
      ..color = color
      ..strokeWidth = 2;
    for (final x in [start, end]) {
      if (x >= 0 && x <= size.width) {
        final inside = x.clamp(1.0, size.width < 2 ? 1.0 : size.width - 1);
        canvas.drawLine(Offset(inside, top), Offset(inside, size.height), line);
      }
    }
  }

  @override
  bool shouldRepaint(_SelectionPainter oldDelegate) =>
      start != oldDelegate.start ||
      end != oldDelegate.end ||
      color != oldDelegate.color;
}
