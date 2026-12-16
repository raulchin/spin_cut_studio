import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/l10n/generated/app_localizations.dart';
import '../../core/theme/studio_theme.dart';
import '../application/cut_controller.dart';
import '../application/beat_grid.dart';
import 'editor_time.dart';

class CutControls extends StatelessWidget {
  const CutControls({
    super.key,
    required this.cut,
    this.enabled = true,
    this.compact = false,
    this.beatGrid,
  });

  final CutController cut;
  final bool enabled;
  final bool compact;
  final BeatGrid? beatGrid;

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    final range = cut.range;
    if (compact) {
      return Row(
        spacing: 4,
        children: [
          Expanded(child: _timeButton(context, strings.cutStart, range.start)),
          Expanded(child: _timeButton(context, strings.cutEnd, range.end)),
          Expanded(child: _duration(context, strings, range.end - range.start)),
        ],
      );
    }
    return Column(
      spacing: StudioLayout.small,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _bounds(context, strings),
        _duration(context, strings, range.end - range.start),
        if (cut.preview != null) ...[
          Semantics(liveRegion: true, child: Text(strings.cutReady)),
          TextButton.icon(
            onPressed: cut.busy ? null : cut.backToTrack,
            icon: const Icon(Icons.keyboard_return),
            label: Text(strings.cutBack),
          ),
        ],
      ],
    );
  }

  Widget _bounds(BuildContext context, AppLocalizations strings) {
    final start = _timeButton(context, strings.cutStart, cut.range.start);
    final end = _timeButton(context, strings.cutEnd, cut.range.end);
    return LayoutBuilder(
      builder: (context, constraints) {
        final length = editorTime(cut.range.end).length;
        final minimum = MediaQuery.textScalerOf(context).scale(length * 9 + 48);
        return constraints.maxWidth < minimum * 2 + StudioLayout.small
            ? Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: StudioLayout.small,
                children: [start, end],
              )
            : Row(
                spacing: StudioLayout.small,
                children: [
                  Expanded(child: start),
                  Expanded(child: end),
                ],
              );
      },
    );
  }

  Widget _timeButton(BuildContext context, String label, Duration time) {
    final theme = Theme.of(context);
    return OutlinedButton(
      onPressed: enabled && cut.editable
          ? () => showTimeEditor(context, cut)
          : null,
      style: OutlinedButton.styleFrom(
        backgroundColor: theme.colorScheme.surfaceContainer,
        minimumSize: const Size(0, 48),
        padding: EdgeInsets.all(compact ? 2 : StudioLayout.small),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(StudioLayout.small),
        ),
      ),
      child: Column(
        spacing: 2,
        children: [
          Text(label, textAlign: TextAlign.center),
          Text(
            editorTime(time),
            textAlign: TextAlign.center,
            style: TextStyle(
              fontFamily: StudioTheme.timeFontFamily,
              fontSize: compact ? 11 : null,
            ),
          ),
        ],
      ),
    );
  }

  Widget _duration(
    BuildContext context,
    AppLocalizations strings,
    Duration time,
  ) {
    final beats = beatGrid?.count(cut.range);
    final locale = Localizations.localeOf(context).toLanguageTag();
    final beatLabel = beats == null
        ? (beatGrid == null ? null : strings.beatCountUnknown)
        : strings.beatCount(NumberFormat('0.##', locale).format(beats));
    return compact
        ? Card(
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 48),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    beatLabel ?? strings.audioDurationLabel,
                    textAlign: TextAlign.center,
                  ),
                  Text(
                    editorTime(time),
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.tertiary,
                      fontFamily: StudioTheme.timeFontFamily,
                      fontSize: 11,
                    ),
                  ),
                ],
              ),
            ),
          )
        : Card(
            child: Padding(
              padding: const EdgeInsets.all(StudioLayout.small),
              child: SizedBox(
                width: double.infinity,
                child: Wrap(
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: StudioLayout.small,
                  children: [
                    Text(strings.cutDuration),
                    if (beatLabel != null) Text(beatLabel),
                    Text(
                      editorTime(time),
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.tertiary,
                        fontFamily: StudioTheme.timeFontFamily,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
  }

  static Future<void> showTimeEditor(BuildContext context, CutController cut) =>
      showDialog<void>(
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
