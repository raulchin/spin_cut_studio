import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../audio_engine/track_player.dart';
import '../../core/l10n/generated/app_localizations.dart';
import '../../core/theme/studio_theme.dart';
import '../application/library_controller.dart';
import '../domain/imported_track.dart';

class TrackPanel extends StatelessWidget {
  const TrackPanel({super.key, required this.track, required this.controller});

  final ImportedTrack track;
  final LibraryController controller;

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    final theme = Theme.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(StudioLayout.medium),
        child: Column(
          spacing: StudioLayout.small,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(track.name, style: theme.textTheme.titleLarge),
                ),
                IconButton(
                  tooltip: strings.removeAudio,
                  onPressed: controller.importing
                      ? null
                      : controller.removeTrack,
                  icon: const Icon(Icons.close),
                ),
              ],
            ),
            _metadata(context, strings),
            if (track.usesPlaybackCopy) Text(strings.playbackCopy),
            _Transport(track: track, controller: controller),
          ],
        ),
      ),
    );
  }

  Widget _metadata(BuildContext context, AppLocalizations strings) {
    final info = track.info;
    final container = info.container.split(',').first;
    final format = container == 'mov' ? 'M4A/MP4' : container.toUpperCase();
    final number = NumberFormat.decimalPattern(
      Localizations.localeOf(context).toLanguageTag(),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: StudioLayout.small,
      children: [
        Text(
          '${strings.audioFormatLabel}: $format · ${info.codec.toUpperCase()}',
        ),
        Text('${strings.audioDurationLabel}: ${_time(info.duration)}'),
        Text('${strings.audioChannelsLabel}: ${number.format(info.channels)}'),
        Text(
          '${strings.audioSampleRateLabel}: ${strings.audioSampleRateHz(number.format(info.sampleRate))}',
        ),
      ],
    );
  }
}

class _Transport extends StatefulWidget {
  const _Transport({required this.track, required this.controller});

  final ImportedTrack track;
  final LibraryController controller;

  @override
  State<_Transport> createState() => _TransportState();
}

class _TransportState extends State<_Transport> {
  double? _dragPosition;

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    final player = widget.track.player;
    final enabled = !widget.controller.importing;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        StreamBuilder<Duration>(
          stream: player.positions,
          initialData: player.position,
          builder: (context, snapshot) =>
              _progress(strings, snapshot.data ?? player.position, enabled),
        ),
        StreamBuilder<TrackPlayback>(
          stream: player.playbackChanges,
          initialData: player.playback,
          builder: (context, snapshot) =>
              _playButton(strings, snapshot.data ?? player.playback, enabled),
        ),
      ],
    );
  }

  Widget _progress(AppLocalizations strings, Duration position, bool enabled) {
    final duration = widget.track.playbackDuration;
    final maximum = duration.inMicroseconds.toDouble();
    final value = (_dragPosition ?? position.inMicroseconds.toDouble()).clamp(
      0.0,
      maximum,
    );
    final selected = Duration(microseconds: value.round());
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(
          label: strings.seekAudioLabel,
          child: Slider(
            value: value,
            max: maximum,
            onChanged: enabled
                ? (value) => setState(() => _dragPosition = value)
                : null,
            onChangeEnd: enabled ? _seek : null,
            semanticFormatterCallback: (value) =>
                _time(Duration(microseconds: value.round())),
          ),
        ),
        Text(
          '${_time(selected)} / ${_time(duration)}',
          style: const TextStyle(fontFamily: StudioTheme.timeFontFamily),
        ),
      ],
    );
  }

  Future<void> _seek(double value) async {
    await widget.controller.seek(Duration(microseconds: value.round()));
    if (mounted && _dragPosition == value) setState(() => _dragPosition = null);
  }

  Widget _playButton(
    AppLocalizations strings,
    TrackPlayback state,
    bool enabled,
  ) {
    return Column(
      spacing: StudioLayout.small,
      children: [
        if (state.buffering) Text(strings.playbackLoading),
        FilledButton.icon(
          onPressed: enabled ? widget.controller.togglePlayback : null,
          icon: Icon(state.playing ? Icons.pause : Icons.play_arrow),
          label: Text(state.playing ? strings.pauseAudio : strings.playAudio),
        ),
      ],
    );
  }
}

String _time(Duration value) {
  final hours = value.inHours;
  final minutes = (value.inMinutes % 60).toString().padLeft(2, '0');
  final seconds = (value.inSeconds % 60).toString().padLeft(2, '0');
  return hours == 0 ? '$minutes:$seconds' : '$hours:$minutes:$seconds';
}
