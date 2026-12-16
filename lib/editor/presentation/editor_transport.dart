import 'package:material_ui/material_ui.dart';

import '../../audio_engine/track_player.dart';
import '../../core/l10n/generated/app_localizations.dart';
import '../../core/theme/studio_theme.dart';
import 'editor_time.dart';

class EditorTransport extends StatefulWidget {
  const EditorTransport({
    super.key,
    required this.player,
    required this.duration,
    required this.fragment,
    required this.enabled,
    required this.loop,
    required this.toggle,
    required this.setLoop,
    required this.seek,
    required this.selectionStart,
    required this.selectionEnd,
    this.back,
    this.compact = false,
  });

  final TrackPlayer player;
  final Duration duration;
  final bool fragment;
  final bool enabled;
  final bool loop;
  final VoidCallback toggle;
  final ValueChanged<bool>? setLoop;
  final Future<void> Function(Duration) seek;
  final Duration selectionStart;
  final Duration selectionEnd;
  final VoidCallback? back;
  final bool compact;

  @override
  State<EditorTransport> createState() => _EditorTransportState();
}

class _EditorTransportState extends State<EditorTransport> {
  double? _dragPosition;

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    final controls = StreamBuilder<TrackPlayback>(
      stream: widget.player.playbackChanges,
      initialData: widget.player.playback,
      builder: (context, snapshot) =>
          _controls(strings, snapshot.data ?? widget.player.playback),
    );
    final position = StreamBuilder<Duration>(
      stream: widget.player.positions,
      initialData: widget.player.position,
      builder: (context, snapshot) =>
          _position(strings, snapshot.data ?? widget.player.position),
    );
    return Column(
      children: [
        if (!widget.compact)
          Text(
            widget.fragment ? strings.editorFragment : strings.exportWholeTrack,
            style: Theme.of(context).textTheme.labelLarge,
          ),
        Flex(
          direction: widget.compact ? Axis.horizontal : Axis.vertical,
          children: [
            controls,
            if (widget.compact) Expanded(child: position) else position,
          ],
        ),
      ],
    );
  }

  Widget _controls(AppLocalizations strings, TrackPlayback playback) {
    final label = widget.fragment
        ? (playback.playing ? strings.cutPause : strings.cutPlay)
        : (playback.playing ? strings.pauseAudio : strings.playAudio);
    final setLoop = widget.setLoop;
    return Column(
      children: [
        Wrap(
          alignment: WrapAlignment.center,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Semantics(
              toggled: widget.loop,
              child: IconButton(
                tooltip: strings.cutLoop,
                isSelected: widget.loop,
                onPressed: setLoop == null ? null : () => setLoop(!widget.loop),
                icon: const Icon(Icons.repeat),
                selectedIcon: Icon(
                  Icons.repeat_on,
                  color: Theme.of(context).colorScheme.primary,
                ),
              ),
            ),
            IconButton(
              tooltip: strings.editorPlaybackStart,
              onPressed: widget.enabled
                  ? () => widget.seek(widget.selectionStart)
                  : null,
              icon: const Icon(Icons.skip_previous),
            ),
            IconButton.filled(
              tooltip: label,
              style: IconButton.styleFrom(
                minimumSize: Size.square(
                  widget.compact ? 48 : StudioLayout.primaryActionHeight,
                ),
              ),
              onPressed: widget.enabled ? widget.toggle : null,
              icon: Icon(playback.playing ? Icons.pause : Icons.play_arrow),
            ),
            IconButton(
              tooltip: strings.editorPlaybackEnd,
              onPressed: widget.enabled
                  ? () => widget.seek(widget.selectionEnd)
                  : null,
              icon: const Icon(Icons.skip_next),
            ),
            if (widget.compact && widget.fragment)
              IconButton(
                tooltip: strings.cutBack,
                onPressed: widget.back,
                icon: const Icon(Icons.keyboard_return),
              ),
          ],
        ),
        if (playback.buffering && !widget.compact)
          Text(strings.playbackLoading),
      ],
    );
  }

  Widget _position(AppLocalizations strings, Duration position) {
    final maximum = widget.duration.inMicroseconds.toDouble();
    final value = (_dragPosition ?? position.inMicroseconds.toDouble()).clamp(
      0.0,
      maximum,
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(
          label: widget.compact
              ? (widget.fragment
                    ? strings.editorFragment
                    : strings.exportWholeTrack)
              : null,
          child: Text(
            widget.compact
                ? _label(value)
                : '${_label(value)} / ${editorTime(widget.duration)}',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontFamily: StudioTheme.timeFontFamily,
              fontSize: widget.compact ? 11 : null,
            ),
          ),
        ),
        Semantics(
          label: strings.seekAudioLabel,
          child: Slider(
            value: value,
            max: maximum,
            onChanged: widget.enabled && maximum > 0
                ? (value) => setState(() => _dragPosition = value)
                : null,
            onChangeEnd: widget.enabled && maximum > 0 ? _seek : null,
            semanticFormatterCallback: _label,
          ),
        ),
      ],
    );
  }

  String _label(double value) =>
      editorTime(Duration(microseconds: value.round()));

  Future<void> _seek(double value) async {
    try {
      await widget.seek(Duration(microseconds: value.round()));
    } finally {
      if (mounted && _dragPosition == value) {
        setState(() => _dragPosition = null);
      }
    }
  }
}
