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
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: StudioLayout.small,
      children: [
        Semantics(
          header: true,
          child: Text(strings.activeTrack, style: theme.textTheme.titleMedium),
        ),
        Card(
          clipBehavior: Clip.antiAlias,
          child: Column(
            children: [
              _trackHeader(context, strings),
              _Transport(track: track, controller: controller),
              const Divider(height: 1),
              ExpansionTile(
                title: Text(strings.trackDetails),
                shape: const Border(),
                collapsedShape: const Border(),
                childrenPadding: const EdgeInsets.fromLTRB(
                  StudioLayout.medium,
                  0,
                  StudioLayout.medium,
                  StudioLayout.medium,
                ),
                expandedCrossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _metadata(context, strings),
                  if (track.usesPlaybackCopy) Text(strings.playbackCopy),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _trackHeader(BuildContext context, AppLocalizations strings) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final time = _time(track.info.duration);
    return ListTile(
      leading: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(StudioLayout.small),
          gradient: StudioTheme.brandActionGradient,
        ),
        child: Padding(
          padding: const EdgeInsets.all(StudioLayout.small),
          child: Icon(Icons.music_note, color: colors.onSurface),
        ),
      ),
      title: Tooltip(
        message: track.name,
        excludeFromSemantics: true,
        child: Text(
          track.name,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: theme.textTheme.titleMedium,
        ),
      ),
      subtitle: Text(
        '$_format · $time',
        style: const TextStyle(fontFamily: StudioTheme.timeFontFamily),
      ),
      trailing: IconButton(
        tooltip: strings.removeAudio,
        onPressed: controller.importing ? null : controller.removeTrack,
        icon: const Icon(Icons.close),
      ),
    );
  }

  String get _format {
    final container = track.info.container.split(',').first;
    return container == 'mov' ? 'M4A/MP4' : container.toUpperCase();
  }

  Widget _metadata(BuildContext context, AppLocalizations strings) {
    final info = track.info;
    final number = NumberFormat.decimalPattern(
      Localizations.localeOf(context).toLanguageTag(),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: StudioLayout.small,
      children: [
        Text(
          '${strings.audioFormatLabel}: $_format · ${info.codec.toUpperCase()}',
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
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: StudioLayout.medium),
      child: Column(
        children: [
          StreamBuilder<TrackPlayback>(
            stream: player.playbackChanges,
            initialData: player.playback,
            builder: (context, snapshot) =>
                _playButton(strings, snapshot.data ?? player.playback, enabled),
          ),
          StreamBuilder<Duration>(
            stream: player.positions,
            initialData: player.position,
            builder: (context, snapshot) =>
                _progress(strings, snapshot.data ?? player.position, enabled),
          ),
        ],
      ),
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
        Text(
          '${_time(selected)} / ${_time(duration)}',
          textAlign: TextAlign.center,
          style: const TextStyle(fontFamily: StudioTheme.timeFontFamily),
        ),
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
          label: Text(
            state.playing ? strings.pauseAudio : strings.playAudio,
            textAlign: TextAlign.center,
          ),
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
