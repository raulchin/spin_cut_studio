import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import 'audio_engine.dart';
import 'waveform.dart';

class WaveformView extends StatefulWidget {
  const WaveformView({super.key, required this.wave, required this.range});

  final Waveform wave;
  final AudioRange range;

  @override
  State<WaveformView> createState() => _WaveformViewState();
}

class _WaveformViewState extends State<WaveformView> {
  double _zoom = 1;
  double _scroll = 0;

  @override
  Widget build(BuildContext context) {
    final visible = (widget.wave.sampleCount / _zoom).ceil();
    return Column(
      children: [
        SizedBox(
          height: 100,
          width: double.infinity,
          child: CustomPaint(
            painter: _WaveformPainter(
              widget.wave,
              widget.range,
              visible,
              _scroll,
            ),
          ),
        ),
        Row(
          children: [
            Text('Zoom ${_zoom.toStringAsFixed(0)}×'),
            Expanded(
              child: Slider(
                value: _zoom,
                min: 1,
                max: 8,
                divisions: 7,
                onChanged: (value) => setState(() => _zoom = value),
              ),
            ),
          ],
        ),
        if (_zoom > 1)
          Slider(
            value: _scroll,
            onChanged: (value) => setState(() => _scroll = value),
          ),
      ],
    );
  }
}

class _WaveformPainter extends CustomPainter {
  _WaveformPainter(this.wave, this.range, this.visible, this.scroll);

  final Waveform wave;
  final AudioRange range;
  final int visible;
  final double scroll;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    final start = ((wave.sampleCount - visible) * scroll).round();
    canvas.clipRect(Offset.zero & size);
    canvas.drawColor(const Color(0xff151c2c), BlendMode.src);
    _paintSelection(canvas, size, start);
    final coarse = visible / size.width >= Waveform.overviewSize;
    final step = coarse ? Waveform.overviewSize : Waveform.detailSize;
    final peaks = coarse ? wave.overview : wave.detail;
    final paint = Paint()..color = const Color(0xff00d9cf);
    final end = math.min(peaks.length, (start + visible + step - 1) ~/ step);
    for (var index = start ~/ step; index < end; index++) {
      final x = (index * step - start) * size.width / visible;
      final top = (1 - peaks[index].max / 32768) * size.height / 2;
      final bottom = (1 - peaks[index].min / 32768) * size.height / 2;
      canvas.drawLine(
        Offset(x, top),
        Offset(x, math.max(top + 1, bottom)),
        paint,
      );
    }
  }

  void _paintSelection(Canvas canvas, Size size, int start) {
    double position(Duration time) {
      final sample =
          time.inMicroseconds *
          wave.sampleRate /
          Duration.microsecondsPerSecond;
      return (sample - start) * size.width / visible;
    }

    canvas.drawRect(
      Rect.fromLTRB(position(range.start), 0, position(range.end), size.height),
      Paint()..color = const Color(0x447cfc50),
    );
  }

  @override
  bool shouldRepaint(_WaveformPainter oldDelegate) =>
      wave != oldDelegate.wave ||
      range != oldDelegate.range ||
      visible != oldDelegate.visible ||
      scroll != oldDelegate.scroll;
}
