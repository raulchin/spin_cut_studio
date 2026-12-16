import 'package:material_ui/material_ui.dart';

import '../../core/l10n/generated/app_localizations.dart';
import '../application/beat_grid.dart';
import '../application/beat_grid_controller.dart';
import '../application/cut_controller.dart';

class BeatGridPanel extends StatefulWidget {
  const BeatGridPanel({super.key, required this.beats, required this.cut});

  final BeatGridController beats;
  final CutController cut;

  static Future<void> show(
    BuildContext context,
    BeatGridController beats,
    CutController cut,
  ) => showDialog<void>(
    context: context,
    builder: (context) => BeatGridPanel(beats: beats, cut: cut),
  );

  @override
  State<BeatGridPanel> createState() => _BeatGridPanelState();
}

class _BeatGridPanelState extends State<BeatGridPanel> {
  late final _bpm = TextEditingController(
    text: widget.beats.manualBpm?.toString(),
  );
  late final _origin = TextEditingController(
    text: widget.beats.manualOrigin?.inMilliseconds.toString(),
  );
  late final _changes = Listenable.merge([widget.beats, widget.cut]);
  final _form = GlobalKey<FormState>();
  bool _loopFailed = false;

  @override
  void dispose() {
    _bpm.dispose();
    _origin.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    return AlertDialog(
      title: Text(strings.beatGridTitle),
      scrollable: true,
      content: SizedBox(
        width: 420,
        child: ListenableBuilder(
          listenable: _changes,
          builder: (context, _) => Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 12,
            children: [
              ..._analysis(strings),
              _options(strings),
              _manual(strings),
              _loops(strings),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(MaterialLocalizations.of(context).closeButtonLabel),
        ),
      ],
    );
  }

  List<Widget> _analysis(AppLocalizations strings) {
    final beats = widget.beats;
    final bpm = beats.bpm;
    return [
      Wrap(
        spacing: 8,
        children: [
          FilledButton.tonal(
            onPressed: beats.analyzing || beats.measured ? null : beats.analyze,
            child: Text(strings.beatAnalyze),
          ),
          if (beats.analyzing)
            TextButton(
              onPressed: beats.cancel,
              child: Text(strings.beatCancelAnalysis),
            ),
        ],
      ),
      if (beats.analyzing)
        LinearProgressIndicator(semanticsLabel: strings.beatAnalyzing),
      if (beats.failed || beats.measured)
        Semantics(
          liveRegion: true,
          child: Text(
            beats.failed
                ? strings.beatAnalysisFailed
                : (bpm == null
                      ? strings.editTempoUnknown
                      : strings.editTempoResult(bpm)),
          ),
        ),
    ];
  }

  Widget _options(AppLocalizations strings) {
    final beats = widget.beats;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: Text(strings.beatShowGrid),
          value: beats.visible,
          onChanged: beats.setVisible,
        ),
        DropdownButtonFormField<BeatResolution>(
          initialValue: beats.resolution,
          isExpanded: true,
          decoration: InputDecoration(labelText: strings.beatResolution),
          items: [
            for (final resolution in BeatResolution.values)
              DropdownMenuItem(
                value: resolution,
                child: Text(strings.beatCount(resolution.label)),
              ),
          ],
          onChanged: (value) {
            if (value != null) beats.setResolution(value);
          },
        ),
      ],
    );
  }

  Widget _manual(AppLocalizations strings) => Form(
    key: _form,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 8,
      children: [
        TextFormField(
          controller: _bpm,
          decoration: InputDecoration(
            labelText: strings.beatManualBpm,
            hintText: widget.beats.bpm?.toString(),
          ),
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          validator: (value) =>
              _readBpm() == null ? strings.beatBpmError : null,
        ),
        TextFormField(
          controller: _origin,
          decoration: InputDecoration(
            labelText: strings.beatOrigin,
            hintText: widget.beats.firstBeat?.inMilliseconds.toString(),
          ),
          keyboardType: TextInputType.number,
          validator: (value) =>
              _readOrigin() == null ? strings.beatOriginError : null,
        ),
        Wrap(
          spacing: 8,
          children: [
            TextButton(
              onPressed: _applyManual,
              child: Text(strings.beatApplyManual),
            ),
            if (widget.beats.manualBpm != null)
              TextButton(
                onPressed: () {
                  _bpm.clear();
                  _origin.clear();
                  widget.beats.useDetected();
                },
                child: Text(strings.beatUseDetected),
              ),
          ],
        ),
      ],
    ),
  );

  double? _readBpm() {
    final input = _bpm.text.trim();
    final value = input.isEmpty
        ? widget.beats.bpm?.toDouble()
        : double.tryParse(input.replaceAll(',', '.'));
    return value != null && value.isFinite && value >= 30 && value <= 300
        ? value
        : null;
  }

  Duration? _readOrigin() {
    final input = _origin.text.trim();
    final milliseconds = input.isEmpty
        ? widget.beats.firstBeat?.inMilliseconds
        : int.tryParse(input);
    if (milliseconds == null ||
        milliseconds < 0 ||
        milliseconds > widget.cut.maximum.inMilliseconds) {
      return null;
    }
    return Duration(milliseconds: milliseconds);
  }

  void _applyManual() {
    if (!_form.currentState!.validate()) return;
    widget.beats.setManual(_readBpm()!, _readOrigin()!, widget.cut.maximum);
    setState(() => _loopFailed = false);
  }

  Widget _loops(AppLocalizations strings) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(strings.beatLoops),
      Wrap(
        spacing: 6,
        children: [
          for (final count in [4, 8, 16, 32])
            OutlinedButton(
              onPressed: widget.cut.editable && widget.beats.grid != null
                  ? () => _createLoop(count)
                  : null,
              child: Text('$count'),
            ),
        ],
      ),
      if (_loopFailed)
        Semantics(liveRegion: true, child: Text(strings.beatLoopUnavailable)),
    ],
  );

  void _createLoop(int count) {
    final cut = widget.cut;
    final range = widget.beats.grid?.loop(cut.range.start, count, cut.maximum);
    if (range != null && cut.setBeatLoop(range)) {
      Navigator.pop(context);
    } else {
      setState(() => _loopFailed = true);
    }
  }
}
