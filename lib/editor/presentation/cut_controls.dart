import 'package:material_ui/material_ui.dart';

import '../../audio_engine/track_player.dart';
import '../../core/l10n/generated/app_localizations.dart';
import '../../core/theme/studio_theme.dart';
import '../application/cut_controller.dart';

class CutControls extends StatelessWidget {
  const CutControls({super.key, required this.cut});

  final CutController cut;

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    final range = cut.range;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(StudioLayout.medium),
        child: Column(
          spacing: StudioLayout.small,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              strings.cutTitle,
              style: Theme.of(context).textTheme.titleMedium,
            ),
            Text(
              strings.cutTimes(
                _time(range.start),
                _time(range.end),
                _time(range.end - range.start),
              ),
              style: const TextStyle(fontFamily: StudioTheme.timeFontFamily),
            ),
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: TextButton.icon(
                onPressed: cut.editable ? () => _editTimes(context) : null,
                icon: const Icon(Icons.edit_outlined),
                label: Text(strings.cutEditTimes),
              ),
            ),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(strings.cutLoop),
              value: cut.loop,
              onChanged: cut.busy ? null : cut.setLoop,
            ),
            if (cut.failed)
              Semantics(liveRegion: true, child: Text(strings.cutFailure)),
            if (cut.rendering) ...[
              const LinearProgressIndicator(),
              Text(strings.cutPreparing),
              OutlinedButton(
                onPressed: cut.cancel,
                child: Text(strings.cutCancel),
              ),
            ] else if (cut.preview case final player?)
              _previewControls(strings, player)
            else
              FilledButton.icon(
                onPressed: cut.busy ? null : cut.listen,
                icon: const Icon(Icons.content_cut),
                label: Text(strings.cutListen),
              ),
          ],
        ),
      ),
    );
  }

  Widget _previewControls(AppLocalizations strings, FragmentPlayer player) =>
      Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(strings.cutReady),
          StreamBuilder<TrackPlayback>(
            stream: player.playbackChanges,
            initialData: player.playback,
            builder: (context, snapshot) {
              final playing = snapshot.data?.playing ?? false;
              return FilledButton.icon(
                onPressed: cut.busy ? null : cut.togglePlayback,
                icon: Icon(playing ? Icons.pause : Icons.play_arrow),
                label: Text(playing ? strings.cutPause : strings.cutPlay),
              );
            },
          ),
          TextButton(
            onPressed: cut.busy ? null : cut.backToTrack,
            child: Text(strings.cutBack),
          ),
        ],
      );

  Future<void> _editTimes(BuildContext context) => showDialog<void>(
    context: context,
    builder: (context) => _CutTimeDialog(cut: cut),
  );
}

class _CutTimeDialog extends StatefulWidget {
  const _CutTimeDialog({required this.cut});

  final CutController cut;

  @override
  State<_CutTimeDialog> createState() => _CutTimeDialogState();
}

class _CutTimeDialogState extends State<_CutTimeDialog> {
  late final _original = widget.cut.range;
  late String _start = '${_original.start.inMilliseconds}';
  late String _end = '${_original.end.inMilliseconds}';
  bool _invalid = false;

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    return AlertDialog(
      title: Text(strings.cutEditTimes),
      scrollable: true,
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: StudioLayout.small,
        children: [
          Text(strings.cutTimeLimit(widget.cut.maximum.inMilliseconds)),
          TextFormField(
            initialValue: _start,
            keyboardType: TextInputType.number,
            decoration: InputDecoration(labelText: strings.cutStartInput),
            onChanged: (value) => _start = value,
          ),
          TextFormField(
            initialValue: _end,
            keyboardType: TextInputType.number,
            decoration: InputDecoration(labelText: strings.cutEndInput),
            onChanged: (value) => _end = value,
          ),
          if (_invalid)
            Semantics(
              liveRegion: true,
              child: Text(
                strings.cutInvalidRange,
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
            ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(MaterialLocalizations.of(context).cancelButtonLabel),
        ),
        FilledButton(onPressed: _apply, child: Text(strings.cutApply)),
      ],
    );
  }

  void _apply() {
    final start = _parse(_start);
    final end = _parse(_end);
    if (start == null ||
        end == null ||
        !widget.cut.setRange(
          start == _original.start.inMilliseconds
              ? _original.start
              : Duration(milliseconds: start),
          end == _original.end.inMilliseconds
              ? _original.end
              : end == widget.cut.maximum.inMilliseconds
              ? widget.cut.maximum
              : Duration(milliseconds: end),
        )) {
      setState(() => _invalid = true);
      return;
    }
    Navigator.of(context).pop();
  }

  int? _parse(String text) {
    final value = int.tryParse(text.trim(), radix: 10);
    return value != null &&
            value >= 0 &&
            value <= widget.cut.maximum.inMilliseconds
        ? value
        : null;
  }
}

String _time(Duration duration) {
  final hours = duration.inHours;
  final minutes = (duration.inMinutes % 60).toString().padLeft(2, '0');
  final seconds = (duration.inSeconds % 60).toString().padLeft(2, '0');
  final milliseconds = (duration.inMilliseconds % 1000).toString().padLeft(
    3,
    '0',
  );
  final prefix = hours > 0 ? '$hours:' : '';
  return '$prefix$minutes:$seconds.$milliseconds';
}
