import 'dart:async';
import 'dart:math' as math;

import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../audio_engine/audio_engine.dart';
import '../../audio_engine/track_player.dart';
import '../../audio_engine/waveform/waveform_cache.dart';
import '../../core/l10n/generated/app_localizations.dart';
import '../../core/theme/studio_theme.dart';
import '../application/beat_grid.dart';
import 'beat_grid_painter.dart';
import 'selection_overlay.dart';
import 'timeline_painter.dart';
import 'waveform_overview.dart';
import 'waveform_viewport.dart';

typedef _ViewRequest = ({
  WaveformCache cache,
  double start,
  double end,
  double width,
});

class WaveformTimeline extends StatefulWidget {
  const WaveformTimeline({
    super.key,
    required this.cache,
    required this.player,
    required this.duration,
    required this.seek,
    required this.selection,
    this.positionOffset = Duration.zero,
    this.moveMarker,
    this.editMarker,
    this.splits = const [],
    this.compact = false,
    this.beatGrid,
    this.snapEnabled = false,
    this.toggleSnap,
  });

  final WaveformCache cache;
  final TrackPlayer player;
  final Duration duration;
  final ValueChanged<Duration> seek;
  final AudioRange selection;
  final Duration positionOffset;
  final void Function(bool start, Duration position)? moveMarker;
  final VoidCallback? editMarker;
  final List<Duration> splits;
  final bool compact;
  final BeatGrid? beatGrid;
  final bool snapEnabled;
  final VoidCallback? toggleSnap;

  @override
  State<WaveformTimeline> createState() => _WaveformTimelineState();
}

class _WaveformTimelineState extends State<WaveformTimeline> {
  WaveformViewport? _view;
  WaveformViewport? _gestureView;
  double _gestureOrigin = 0;
  _ViewRequest? _wanted;
  _ViewRequest? _requested;
  WaveformSlice? _slice;
  bool _reading = false;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final width = constraints.maxWidth;
      if (width <= 0) return const SizedBox.shrink();
      final cache = widget.cache;
      final total = math.max(
        cache.frames.toDouble(),
        widget.duration.inMicroseconds *
            cache.sampleRate /
            Duration.microsecondsPerSecond,
      );
      if (total <= 0) return const SizedBox.shrink();
      final view = (_view ?? WaveformViewport(0, total)).transform(
        total: total,
        width: width,
        from: 0,
        to: 0,
        scale: 1,
      );
      _request((cache: cache, start: view.start, end: view.end, width: width));
      return _timeline(context, view, total, width, constraints.maxHeight);
    },
  );

  Widget _timeline(
    BuildContext context,
    WaveformViewport view,
    double total,
    double width,
    double availableHeight,
  ) {
    final strings = AppLocalizations.of(context);
    final colors = Theme.of(context).colorScheme;
    final chrome =
        TimelinePainter.rulerHeight + TimelinePainter.markerBandHeight;
    const minimumWaveformHeight = 8.0;
    final height = widget.compact && availableHeight.isFinite
        ? math.max(chrome + minimumWaveformHeight, availableHeight - 48)
        : chrome + math.max(168, widget.cache.channels * 42);
    final gap = MediaQuery.orientationOf(context) == Orientation.landscape
        ? (height - chrome - minimumWaveformHeight).clamp(
            0.0,
            StudioLayout.small,
          )
        : 0.0;
    final waveformTop = TimelinePainter.rulerHeight + gap;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Semantics(
          label: strings.waveformTitle,
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTapUp: (details) => _seek(view, width, details.localPosition.dx),
            onScaleStart: (details) {
              _gestureView = view;
              _gestureOrigin = details.localFocalPoint.dx;
            },
            onScaleUpdate: (details) => _transform(
              _gestureView ?? view,
              total,
              width,
              _gestureOrigin,
              details.localFocalPoint.dx,
              details.scale,
            ),
            child: SizedBox(
              width: width,
              height: height,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  RepaintBoundary(
                    child: CustomPaint(
                      painter: TimelinePainter(
                        view,
                        widget.cache,
                        _slice?.framesPerPeak ==
                                WaveformCache.levelFor(view.length / width)
                            ? _slice
                            : null,
                        colors,
                        selection: widget.selection,
                        waveformTop: waveformTop,
                        textScaler: MediaQuery.textScalerOf(context)
                            .clamp(maxScaleFactor: 1.8),
                      ),
                    ),
                  ),
                  if (widget.beatGrid case final grid?)
                    IgnorePointer(
                      child: CustomPaint(
                        painter: BeatGridPainter(
                          grid,
                          view,
                          widget.cache.sampleRate,
                          waveformTop,
                          colors.secondary,
                        ),
                      ),
                    ),
                  CutSelectionOverlay(
                    range: widget.selection,
                    view: view,
                    sampleRate: widget.cache.sampleRate,
                    width: width,
                    move: widget.moveMarker,
                    edit: widget.editMarker,
                    waveformTop: waveformTop,
                  ),
                  if (widget.splits.isNotEmpty)
                    IgnorePointer(
                      child: CustomPaint(
                        painter: SplitPainter(
                          view,
                          widget.splits,
                          widget.cache.sampleRate,
                          colors.secondary,
                          waveformTop: waveformTop,
                        ),
                      ),
                    ),
                  _cursor(view, colors.onSurface, waveformTop),
                ],
              ),
            ),
          ),
        ),
        _navigation(context, view, total, width),
      ],
    );
  }

  Widget _navigation(
    BuildContext context,
    WaveformViewport view,
    double total,
    double width,
  ) {
    final overview = WaveformOverview(
      cache: widget.cache,
      view: view,
      total: total,
      selection: widget.selection,
      centerOn: (middle) {
        final start = (middle - view.length / 2).clamp(
          0.0,
          total - view.length,
        );
        setState(() => _view = WaveformViewport(start, view.length));
      },
    );
    final zoom = _zoomControls(context, view, total, width);
    final zoomWidth = widget.compact
        ? math.min(width, (width * .44).clamp(272.0, 328.0))
        : width;
    return Flex(
      direction: widget.compact ? Axis.horizontal : Axis.vertical,
      children: [
        SizedBox(
          width: widget.compact ? width - zoomWidth : width,
          child: overview,
        ),
        SizedBox(width: zoomWidth, child: zoom),
      ],
    );
  }

  Widget _zoomControls(
    BuildContext context,
    WaveformViewport view,
    double total,
    double width,
  ) {
    final strings = AppLocalizations.of(context);
    final percent = NumberFormat.percentPattern(
      Localizations.localeOf(context).toLanguageTag(),
    ).format(total / view.length);
    return Wrap(
      crossAxisAlignment: WrapCrossAlignment.center,
      alignment: WrapAlignment.center,
      children: [
        IconButton(
          tooltip: strings.waveformZoomOut,
          onPressed: view.length < total
              ? () => _zoom(view, total, width, .5)
              : null,
          icon: const Icon(Icons.zoom_out),
        ),
        Semantics(
          label: strings.waveformZoomValue(percent),
          excludeSemantics: true,
          child: Text(
            percent,
            style: const TextStyle(fontFamily: StudioTheme.timeFontFamily),
          ),
        ),
        IconButton(
          tooltip: strings.waveformZoomIn,
          onPressed: view.length > WaveformViewport.minimum(total, width)
              ? () => _zoom(view, total, width, 2)
              : null,
          icon: const Icon(Icons.zoom_in),
        ),
        IconButton(
          tooltip: strings.waveformFit,
          onPressed: view.length < total
              ? () => setState(() => _view = null)
              : null,
          icon: const Icon(Icons.fit_screen_outlined),
        ),
        if (widget.toggleSnap != null)
          IconButton(
            tooltip: widget.snapEnabled
                ? strings.beatSnapOn
                : strings.beatSnapOff,
            isSelected: widget.snapEnabled,
            onPressed: widget.toggleSnap,
            icon: const MagnetIcon(),
          ),
      ],
    );
  }

  Widget _cursor(WaveformViewport view, Color color, double waveformTop) =>
      StreamBuilder<Duration>(
        key: ObjectKey(widget.player),
        stream: widget.player.positions,
        initialData: widget.player.position,
        builder: (context, snapshot) {
          final time =
              widget.positionOffset + (snapshot.data ?? widget.player.position);
          final frame =
              time.inMicroseconds *
              widget.cache.sampleRate /
              Duration.microsecondsPerSecond;
          return IgnorePointer(
            child: RepaintBoundary(
              child: CustomPaint(
                painter: PlayheadPainter(
                  (frame - view.start) / view.length,
                  color,
                  waveformTop: waveformTop,
                ),
              ),
            ),
          );
        },
      );

  void _seek(WaveformViewport view, double width, double x) => widget.seek(
    Duration(
      microseconds:
          ((view.start + x / width * view.length) *
                  Duration.microsecondsPerSecond /
                  widget.cache.sampleRate)
              .round(),
    ),
  );

  void _zoom(WaveformViewport view, double total, double width, double scale) =>
      _transform(view, total, width, width / 2, width / 2, scale);

  void _transform(
    WaveformViewport view,
    double total,
    double width,
    double from,
    double to,
    double scale,
  ) => setState(() {
    _view = view.transform(
      total: total,
      width: width,
      from: from,
      to: to,
      scale: scale,
    );
  });

  void _request(_ViewRequest wanted) {
    _wanted = wanted;
    if (!_reading && _requested != wanted) {
      _reading = true;
      unawaited(_read());
    }
  }

  Future<void> _read() async {
    while (mounted && _requested != _wanted) {
      final request = _wanted!;
      _requested = request;
      try {
        final slice = await request.cache.read(
          request.start,
          request.end,
          request.width,
        );
        if (mounted && _wanted == request) setState(() => _slice = slice);
      } on Exception {
        // Una lectura antigua puede coincidir con la publicación de la caché.
        // La siguiente ventana se lee de la nueva ruta.
      }
    }
    _reading = false;
  }
}
