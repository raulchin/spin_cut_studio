import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../audio_engine/audio_engine.dart';
import '../../audio_engine/waveform/waveform_cache.dart';
import '../../core/l10n/generated/app_localizations.dart';
import 'editor_time.dart';
import 'waveform_viewport.dart';

class WaveformOverview extends StatefulWidget {
  const WaveformOverview({
    super.key,
    required this.cache,
    required this.view,
    required this.total,
    required this.selection,
    required this.centerOn,
  });

  final WaveformCache cache;
  final WaveformViewport view;
  final double total;
  final AudioRange selection;
  final ValueChanged<double> centerOn;

  @override
  State<WaveformOverview> createState() => _WaveformOverviewState();
}

class _WaveformOverviewState extends State<WaveformOverview> {
  static const _inset = 4.0;
  late Future<WaveformSlice?> _peaks = _read(widget.cache);
  double _grabOffset = 0;

  @override
  void didUpdateWidget(covariant WaveformOverview oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.cache != widget.cache) _peaks = _read(widget.cache);
  }

  Future<WaveformSlice?> _read(WaveformCache cache) async {
    if (!cache.complete || cache.frames <= 0) return null;
    try {
      return await cache.read(0, cache.frames.toDouble(), 96);
    } on Exception {
      // El mapa conserva la ventana y la selección aunque falten los picos.
      return null;
    }
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    final colors = Theme.of(context).colorScheme;
    final view = widget.view;
    final middle = view.start + view.length / 2;
    final last = widget.total - view.length;
    final previous = math.max(0.0, view.start - view.length / 2);
    final next = math.min(last, view.start + view.length / 2);
    String range(double start) =>
        strings.waveformVisibleRange(_time(start), _time(start + view.length));
    return Semantics(
      container: true,
      label: strings.waveformOverview,
      value: range(view.start),
      decreasedValue: previous < view.start ? range(previous) : null,
      increasedValue: next > view.start ? range(next) : null,
      onDecrease: previous < view.start
          ? () => widget.centerOn(previous + view.length / 2)
          : null,
      onIncrease: next > view.start
          ? () => widget.centerOn(next + view.length / 2)
          : null,
      child: LayoutBuilder(
        builder: (context, bounds) =>
            _gesture(bounds.maxWidth, middle, last > 0, colors),
      ),
    );
  }

  Widget _gesture(
    double width,
    double middle,
    bool canPan,
    ColorScheme colors,
  ) {
    final usableWidth = math.max(0.0, width - 2 * _inset);
    if (usableWidth == 0) return const SizedBox.shrink();
    double frame(double x) => (x - _inset) * widget.total / usableWidth;
    final scale = usableWidth / widget.total;
    return GestureDetector(
      excludeFromSemantics: true,
      behavior: HitTestBehavior.opaque,
      onTapUp: canPan
          ? (details) => widget.centerOn(frame(details.localPosition.dx))
          : null,
      onHorizontalDragStart: canPan
          ? (details) {
              final hit = frame(details.localPosition.dx);
              _grabOffset = hit >= widget.view.start && hit <= widget.view.end
                  ? middle - hit
                  : 0;
              widget.centerOn(hit + _grabOffset);
            }
          : null,
      onHorizontalDragUpdate: canPan
          ? (details) =>
                widget.centerOn(frame(details.localPosition.dx) + _grabOffset)
          : null,
      child: SizedBox(
        height: 48,
        width: width,
        child: Stack(
          fit: StackFit.expand,
          children: [
            RepaintBoundary(
              child: FutureBuilder<WaveformSlice?>(
                future: _peaks,
                builder: (context, snapshot) => CustomPaint(
                  painter: _OverviewPainter(
                    widget.cache.channels,
                    widget.total,
                    snapshot.data,
                    _frame(widget.selection.start),
                    _frame(widget.selection.end),
                    colors,
                  ),
                ),
              ),
            ),
            Positioned(
              left: _inset + widget.view.start * scale,
              width: widget.view.length * scale,
              top: _inset,
              bottom: _inset,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: colors.primary.withValues(alpha: .10),
                  border: Border.all(color: colors.primary),
                  borderRadius: BorderRadius.circular(6),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _time(double frame) => editorTime(
    Duration(
      microseconds:
          (frame * Duration.microsecondsPerSecond / widget.cache.sampleRate)
              .round(),
    ),
    precise: false,
  );

  double _frame(Duration time) =>
      time.inMicroseconds *
      widget.cache.sampleRate /
      Duration.microsecondsPerSecond;
}

class _OverviewPainter extends CustomPainter {
  const _OverviewPainter(
    this.channels,
    this.total,
    this.peaks,
    this.start,
    this.end,
    this.colors,
  );

  final int channels;
  final double total;
  final WaveformSlice? peaks;
  final double start;
  final double end;
  final ColorScheme colors;

  @override
  void paint(Canvas canvas, Size size) {
    final area = (Offset.zero & size).deflate(_WaveformOverviewState._inset);
    final outline = RRect.fromRectAndRadius(area, const Radius.circular(6));
    canvas.save();
    canvas.clipRRect(outline);
    canvas.drawRect(area, Paint()..color = colors.surface);
    canvas.drawRect(
      _range(area, start, end),
      Paint()..color = colors.primary.withValues(alpha: .16),
    );
    _paintPeaks(canvas, area);
    canvas.restore();
  }

  Rect _range(Rect area, double start, double end) =>
      Rect.fromLTRB(_x(area, start), area.top, _x(area, end), area.bottom);

  double _x(Rect area, double frame) =>
      area.left + (frame / total).clamp(0.0, 1.0) * area.width;

  void _paintPeaks(Canvas canvas, Rect area) {
    final data = peaks;
    if (data == null) return;
    final path = Path();
    final stride = channels * 2;
    final scale = area.height * .43 / 32768;
    for (var i = 0; i + stride <= data.values.length; i += stride) {
      var low = 0;
      var high = 0;
      for (var channel = 0; channel < stride; channel += 2) {
        low = math.min(low, data.values[i + channel]);
        high = math.max(high, data.values[i + channel + 1]);
      }
      final x = _x(
        area,
        (data.firstPeak + i ~/ stride + .5) * data.framesPerPeak,
      );
      path.moveTo(x, area.center.dy - high * scale);
      path.lineTo(x, area.center.dy - low * scale);
    }
    canvas.drawPath(
      path,
      Paint()
        ..style = PaintingStyle.stroke
        ..color = colors.secondary,
    );
  }

  @override
  bool shouldRepaint(_OverviewPainter oldDelegate) =>
      oldDelegate.total != total ||
      oldDelegate.channels != channels ||
      oldDelegate.peaks != peaks ||
      oldDelegate.start != start ||
      oldDelegate.end != end ||
      oldDelegate.colors != colors;
}
