import 'package:material_ui/material_ui.dart';

import '../../audio_engine/audio_engine.dart';
import '../../core/l10n/generated/app_localizations.dart';
import 'editor_time.dart';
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
    this.edit,
    this.waveformTop = TimelinePainter.rulerHeight,
  });

  final AudioRange range;
  final WaveformViewport view;
  final int sampleRate;
  final double width;
  final void Function(bool start, Duration position)? move;
  final VoidCallback? edit;
  final double waveformTop;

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
    final (startHandle, endHandle) = _handlePositions(start, end);
    return Stack(
      children: [
        Positioned.fill(
          child: IgnorePointer(
            child: CustomPaint(
              painter: _SelectionPainter(
                start,
                end,
                startHandle,
                endHandle,
                colors.tertiary,
                colors.primary,
                waveformTop,
              ),
            ),
          ),
        ),
        if (startHandle != null)
          _handle(
            true,
            startHandle,
            range.start,
            colors,
            strings.cutStartMarker,
          ),
        if (endHandle != null)
          _handle(false, endHandle, range.end, colors, strings.cutEndMarker),
      ],
    );
  }

  static const _target = 48.0;

  double get _handleWidth => width.clamp(0.0, _target);

  (double?, double?) _handlePositions(double start, double end) {
    final size = _handleWidth;
    final first = _handleCenter(start, size);
    final last = _handleCenter(end, size);
    if (first == null || last == null || last - first >= size) {
      return (first, last);
    }
    if (width < size * 2) return (width / 4, width * 3 / 4);
    // Los tiradores se separan en pantalla sin desplazar los límites del audio.
    final middle = ((start + end) / 2).clamp(size, width - size);
    return (middle - size / 2, middle + size / 2);
  }

  double? _handleCenter(double x, double size) =>
      x < 0 || x > width ? null : x.clamp(size / 2, width - size / 2);

  Widget _handle(
    bool start,
    double x,
    Duration time,
    ColorScheme colors,
    String label,
  ) {
    final size = width < _target * 2 ? width / 2 : _handleWidth;
    return Positioned(
      key: ValueKey(start),
      left: (x - size / 2).clamp(0.0, width - size),
      bottom: 0,
      width: size,
      height: _target,
      child: _Marker(
        time: time,
        label: label,
        edit: edit,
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
    required this.time,
    required this.label,
    required this.edit,
    required this.color,
    required this.foreground,
    required this.icon,
    required this.microsPerPixel,
    required this.move,
  });

  final Duration time;
  final String label;
  final VoidCallback? edit;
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
    value: editorTime(widget.time),
    button: widget.edit != null,
    onTap: widget.edit,
    hint: widget.edit == null
        ? null
        : AppLocalizations.of(context).cutEditTimes,
    child: GestureDetector(
      excludeFromSemantics: true,
      onTap: widget.edit,
      behavior: widget.move == null && widget.edit == null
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
          child: SizedBox.square(
            dimension: 28,
            child: Icon(widget.icon, size: 20, color: widget.foreground),
          ),
        ),
      ),
    ),
  );
}

class _SelectionPainter extends CustomPainter {
  const _SelectionPainter(
    this.start,
    this.end,
    this.startHandle,
    this.endHandle,
    this.marker,
    this.tint,
    this.waveformTop,
  );

  final double start;
  final double end;
  final double? startHandle;
  final double? endHandle;
  final Color marker;
  final Color tint;
  final double waveformTop;

  @override
  void paint(Canvas canvas, Size size) {
    final top = waveformTop;
    final left = start.clamp(0.0, size.width);
    final right = end.clamp(0.0, size.width);
    final bottom = size.height - TimelinePainter.markerBandHeight;
    canvas.drawRect(
      Rect.fromLTRB(left, top, right, bottom),
      Paint()..color = tint.withValues(alpha: .13),
    );
    final line = Paint()
      ..color = marker
      ..strokeWidth = 2;
    for (final (x, handle) in [(start, startHandle), (end, endHandle)]) {
      if (handle == null) continue;
      final inside = x.clamp(1.0, size.width < 2 ? 1.0 : size.width - 1);
      canvas.drawLine(Offset(inside, top), Offset(inside, bottom), line);
      canvas.drawLine(Offset(inside, bottom), Offset(handle, bottom), line);
    }
  }

  @override
  bool shouldRepaint(_SelectionPainter oldDelegate) =>
      start != oldDelegate.start ||
      end != oldDelegate.end ||
      startHandle != oldDelegate.startHandle ||
      endHandle != oldDelegate.endHandle ||
      waveformTop != oldDelegate.waveformTop ||
      marker != oldDelegate.marker ||
      tint != oldDelegate.tint;
}
