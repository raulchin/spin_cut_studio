import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../audio_engine/audio_engine.dart';
import '../../audio_engine/waveform/waveform_cache.dart';
import '../../core/l10n/generated/app_localizations.dart';
import '../../core/theme/studio_theme.dart';

class ExportSummary extends StatelessWidget {
  const ExportSummary({
    super.key,
    required this.name,
    required this.duration,
    this.range,
    this.waveform,
  });

  final String name;
  final Duration duration;
  final AudioRange? range;
  final WaveformCache? waveform;

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final selection = range;
    final cache = waveform;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(StudioLayout.medium),
        child: Column(
          spacing: StudioLayout.medium,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              spacing: StudioLayout.small,
              children: [
                CircleAvatar(
                  backgroundColor: colors.primary.withValues(alpha: .14),
                  foregroundColor: colors.primary,
                  child: Icon(
                    selection == null
                        ? Icons.audio_file_outlined
                        : Icons.content_cut,
                  ),
                ),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Semantics(
                        header: true,
                        child: Text(
                          selection == null
                              ? strings.exportWholeTrack
                              : strings.exportSelectedRange,
                          style: theme.textTheme.titleMedium,
                        ),
                      ),
                      Tooltip(
                        message: name,
                        excludeFromSemantics: true,
                        child: Text(
                          name,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(color: colors.onSurfaceVariant),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            if (cache != null && cache.complete && selection != null)
              _CachedWaveform(cache: cache, range: selection),
            Wrap(
              alignment: WrapAlignment.spaceBetween,
              spacing: StudioLayout.small,
              runSpacing: StudioLayout.small,
              children: [
                if (selection != null) ...[
                  _metric(theme, strings.cutStart, selection.start),
                  _metric(theme, strings.cutEnd, selection.end),
                ],
                _metric(
                  theme,
                  strings.audioDurationLabel,
                  duration,
                  emphasize: true,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _metric(
    ThemeData theme,
    String label,
    Duration time, {
    bool emphasize = false,
  }) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    mainAxisSize: MainAxisSize.min,
    children: [
      Text(label, style: theme.textTheme.labelMedium),
      Text(
        _timestamp(time),
        style: theme.textTheme.bodyMedium?.copyWith(
          fontFamily: StudioTheme.timeFontFamily,
          color: emphasize ? theme.colorScheme.tertiary : null,
        ),
      ),
    ],
  );
}

class _CachedWaveform extends StatefulWidget {
  const _CachedWaveform({required this.cache, required this.range});

  final WaveformCache cache;
  final AudioRange range;

  @override
  State<_CachedWaveform> createState() => _CachedWaveformState();
}

class _CachedWaveformState extends State<_CachedWaveform> {
  static const _previewWidth = 96.0;
  late Future<WaveformSlice?> _slice = _read();

  @override
  void didUpdateWidget(covariant _CachedWaveform oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.cache != oldWidget.cache ||
        widget.range.start != oldWidget.range.start ||
        widget.range.end != oldWidget.range.end) {
      _slice = _read();
    }
  }

  double _frame(Duration time) =>
      (time.inMicroseconds *
              widget.cache.sampleRate /
              Duration.microsecondsPerSecond)
          .clamp(0.0, widget.cache.frames.toDouble())
          .toDouble();

  Future<WaveformSlice?> _read() async {
    final start = _frame(widget.range.start);
    final end = _frame(widget.range.end);
    if (end <= start) return null;
    try {
      return await widget.cache.read(start, end, _previewWidth);
    } on Exception {
      // El resumen sigue siendo usable si la miniatura no está disponible.
      return null;
    }
  }

  @override
  Widget build(BuildContext context) => FutureBuilder<WaveformSlice?>(
    future: _slice,
    builder: (context, snapshot) {
      final slice = snapshot.data;
      if (slice == null || slice.values.isEmpty) return const SizedBox.shrink();
      return RepaintBoundary(
        child: SizedBox(
          height: 42,
          child: CustomPaint(
            painter: _PreviewPainter(
              slice,
              widget.cache.channels,
              Theme.of(context).colorScheme.primary,
            ),
          ),
        ),
      );
    },
  );
}

class _PreviewPainter extends CustomPainter {
  const _PreviewPainter(this.slice, this.channels, this.color);

  final WaveformSlice slice;
  final int channels;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final stride = channels * 2;
    final count = slice.values.length ~/ stride;
    final step = size.width / count;
    final mid = size.height / 2;
    final scale = mid / 32768;
    final path = Path();
    for (var peak = 0; peak < count; peak++) {
      var low = 0;
      var high = 0;
      for (var channel = 0; channel < stride; channel += 2) {
        final index = peak * stride + channel;
        low = math.min(low, slice.values[index]);
        high = math.max(high, slice.values[index + 1]);
      }
      final x = (peak + .5) * step;
      path.moveTo(x, mid - high * scale);
      path.lineTo(x, math.max(mid - high * scale + 1, mid - low * scale));
    }
    canvas.drawPath(
      path,
      Paint()
        ..color = color
        ..strokeWidth = math.min(step, 2)
        ..style = PaintingStyle.stroke,
    );
  }

  @override
  bool shouldRepaint(_PreviewPainter oldDelegate) =>
      slice != oldDelegate.slice ||
      channels != oldDelegate.channels ||
      color != oldDelegate.color;
}

String _timestamp(Duration time) {
  final hour = time.inHours.toString().padLeft(2, '0');
  final minute = (time.inMinutes % 60).toString().padLeft(2, '0');
  final second = (time.inSeconds % 60).toString().padLeft(2, '0');
  final millis = (time.inMilliseconds % 1000).toString().padLeft(3, '0');
  return '$hour:$minute:$second.$millis';
}
