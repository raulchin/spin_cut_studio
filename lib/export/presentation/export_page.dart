import 'dart:async';

import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../audio_engine/audio_engine.dart';
import '../../audio_engine/encoding_options.dart';
import '../../audio_engine/ffmpeg_audio.dart';
import '../../core/l10n/generated/app_localizations.dart';
import '../../core/theme/studio_theme.dart';
import '../../core/widgets/studio_page.dart';
import '../../library/domain/imported_track.dart';
import '../application/export_controller.dart';
import '../data/export_destination.dart';

class ExportPage extends StatelessWidget {
  const ExportPage({
    super.key,
    this.track,
    this.range,
    this.audio = const FfmpegAudio(KitAudioCommands()),
    this.destination = const NativeExportDestination(),
  });

  final ImportedTrack? track;
  final AudioRange? range;
  final FfmpegAudio audio;
  final ExportDestination destination;

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    final current = track;
    if (current != null && current.source != null) {
      return _ExportForm(
        track: current,
        range: range,
        audio: audio,
        destination: destination,
      );
    }
    return StudioPage(
      children: [
        StudioPanel(
          icon: Icons.file_upload_outlined,
          title: strings.exportEmptyTitle,
          description: strings.exportEmptyDescription,
        ),
      ],
    );
  }
}

class _ExportForm extends StatefulWidget {
  const _ExportForm({
    required this.track,
    required this.range,
    required this.audio,
    required this.destination,
  });

  final ImportedTrack track;
  final AudioRange? range;
  final FfmpegAudio audio;
  final ExportDestination destination;

  @override
  State<_ExportForm> createState() => _ExportFormState();
}

class _ExportFormState extends State<_ExportForm> {
  final _form = GlobalKey<FormState>();
  late final _job = ExportController(
    track: widget.track,
    range: widget.range,
    audio: widget.audio,
    destination: widget.destination,
  );
  late String _name = _initialName();
  EncodingOptions? _options;

  @override
  void initState() {
    super.initState();
    unawaited(_job.loadFormats());
  }

  @override
  void dispose() {
    _job.dispose();
    super.dispose();
  }

  String _initialName() {
    final base = widget.track.name.replaceFirst(RegExp(r'\.[^.]+$'), '');
    final candidate = widget.range == null ? base : '$base-recorte';
    try {
      exportFilename(candidate, AudioFormat.wav);
      return candidate;
    } on FormatException {
      return 'SpinCut';
    }
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: _job,
    builder: (context, _) => PopScope(
      canPop: !_job.delivering,
      child: StudioPage(children: _content(context)),
    ),
  );

  List<Widget> _content(BuildContext context) {
    final strings = AppLocalizations.of(context);
    final range = widget.range;
    final formats = _job.formats;
    final options =
        _options ??
        (formats == null || formats.isEmpty
            ? null
            : EncodingOptions.defaults(formats.first, widget.track.info));
    return [
      Text(widget.track.name, style: Theme.of(context).textTheme.headlineSmall),
      Text(
        range == null
            ? strings.exportWholeTrack
            : strings.exportRange(
                _timestamp(range.start),
                _timestamp(range.end),
              ),
      ),
      if (formats == null) const LinearProgressIndicator(),
      if (options != null) _settings(strings, options),
      ExportStatus(job: _job),
    ];
  }

  Widget _settings(AppLocalizations strings, EncodingOptions options) {
    final format = options.format;
    final enabled = !_job.busy;
    return Form(
      key: _form,
      child: Column(
        spacing: StudioLayout.medium,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TextFormField(
            initialValue: _name,
            enabled: enabled,
            decoration: InputDecoration(
              labelText: strings.exportName,
              suffixText: '.${format.extension}',
            ),
            onChanged: (value) => _name = value,
            validator: (value) {
              try {
                exportFilename(value ?? '', format);
                return null;
              } on FormatException {
                return strings.exportInvalidName;
              }
            },
          ),
          _choice(
            strings.exportFormat,
            format,
            _job.formats!,
            (value) => value.label,
            (value) => setState(
              () =>
                  _options = EncodingOptions.defaults(value, widget.track.info),
            ),
          ),
          _choice(
            strings.exportRate,
            options.sampleRate,
            format.sampleRates(widget.track.info.sampleRate),
            (value) => strings.audioSampleRateHz('$value'),
            (value) => _setOptions(options, rate: value),
          ),
          _choice(
            strings.audioChannelsLabel,
            options.channels,
            format.channelCounts(widget.track.info.channels),
            (value) => strings.exportChannelCount(value),
            (value) => _setOptions(options, channels: value),
          ),
          _choice(
            strings.exportQuality,
            options.quality,
            format.qualities(options.sampleRate),
            (value) => _quality(strings, format, value),
            (value) => _setOptions(options, quality: value),
          ),
          FilledButton.icon(
            onPressed: enabled ? () => _render(options) : null,
            icon: const Icon(Icons.file_upload_outlined),
            label: Text(strings.exportGenerate),
          ),
        ],
      ),
    );
  }

  String _quality(AppLocalizations strings, AudioFormat format, int value) =>
      switch (format) {
        AudioFormat.wav => strings.exportBits(value),
        AudioFormat.flac => strings.exportFlacLevel(value),
        AudioFormat.ogg => strings.exportVorbisLevel(value),
        _ => strings.exportBitrate(value),
      };

  void _setOptions(
    EncodingOptions previous, {
    int? rate,
    int? channels,
    int? quality,
  }) {
    final format = previous.format;
    final sampleRate = rate ?? previous.sampleRate;
    final qualities = format.qualities(sampleRate);
    final selected = quality ?? previous.quality;
    setState(
      () => _options = EncodingOptions(
        format: format,
        sampleRate: sampleRate,
        channels: channels ?? previous.channels,
        quality: qualities.contains(selected)
            ? selected
            : qualities[qualities.length ~/ 2],
      ),
    );
  }

  Widget _choice<T>(
    String label,
    T current,
    List<T> values,
    String Function(T) describe,
    ValueChanged<T> onChanged,
  ) => DropdownButtonFormField<T>(
    key: ValueKey((label, current)),
    initialValue: current,
    isExpanded: true,
    decoration: InputDecoration(labelText: label),
    items: [
      for (final value in values)
        DropdownMenuItem(value: value, child: Text(describe(value))),
    ],
    onChanged: _job.busy
        ? null
        : (value) {
            if (value != null) onChanged(value);
          },
  );

  void _render(EncodingOptions options) {
    if (_form.currentState?.validate() != true) return;
    FocusScope.of(context).unfocus();
    unawaited(_job.render(_name, options));
  }
}

class ExportStatus extends StatelessWidget {
  const ExportStatus({super.key, required this.job});

  final ExportController job;

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    final phase = job.stage;
    final failure = switch (job.failure) {
      ExportFailure.formats => strings.exportFormatsError,
      ExportFailure.render => strings.exportRenderError,
      ExportFailure.noSpace => strings.exportSpaceError,
      ExportFailure.save => strings.exportSaveError,
      ExportFailure.share => strings.exportShareError,
      null => null,
    };
    return Column(
      spacing: StudioLayout.small,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (phase != null) _progress(context, strings, phase),
        if (failure != null) Semantics(liveRegion: true, child: Text(failure)),
        if (job.cancelled)
          Semantics(liveRegion: true, child: Text(strings.exportCancelled)),
        if (job.result case final result?)
          _result(context, strings, result.file.uri.pathSegments.last),
        if (job.savedName != null)
          Semantics(liveRegion: true, child: Text(strings.exportSaved)),
      ],
    );
  }

  Widget _progress(
    BuildContext context,
    AppLocalizations strings,
    ExportStage phase,
  ) {
    final progress = phase == ExportStage.encoding ? job.progress : null;
    final label = switch (phase) {
      ExportStage.encoding =>
        progress == null
            ? strings.exportEncoding
            : strings.exportEncodingProgress(
                NumberFormat.percentPattern(
                  Localizations.localeOf(context).toLanguageTag(),
                ).format(progress),
              ),
      ExportStage.validating => strings.exportValidating,
      ExportStage.saving => strings.exportSaving,
      ExportStage.sharing => strings.exportSharing,
    };
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: StudioLayout.small,
      children: [
        LinearProgressIndicator(value: progress, semanticsLabel: label),
        Text(label),
        if (!job.delivering)
          OutlinedButton(
            onPressed: job.cancel,
            child: Text(strings.exportCancel),
          ),
      ],
    );
  }

  Widget _result(BuildContext context, AppLocalizations strings, String name) =>
      StudioPanel(
        icon: Icons.audio_file_outlined,
        title: name,
        description: strings.exportReady,
        action: Wrap(
          spacing: StudioLayout.small,
          children: [
            OutlinedButton.icon(
              onPressed: job.busy ? null : job.save,
              icon: const Icon(Icons.save_alt),
              label: Text(strings.exportSave),
            ),
            Builder(
              builder: (context) => OutlinedButton.icon(
                onPressed: job.busy
                    ? null
                    : () {
                        final button = context.findRenderObject()! as RenderBox;
                        unawaited(
                          job.share(
                            button.localToGlobal(Offset.zero) & button.size,
                          ),
                        );
                      },
                icon: const Icon(Icons.share_outlined),
                label: Text(strings.exportShare),
              ),
            ),
          ],
        ),
      );
}

String _timestamp(Duration time) {
  final hour = time.inHours.toString().padLeft(2, '0');
  final minute = (time.inMinutes % 60).toString().padLeft(2, '0');
  final second = (time.inSeconds % 60).toString().padLeft(2, '0');
  final millis = (time.inMilliseconds % 1000).toString().padLeft(3, '0');
  return '$hour:$minute:$second.$millis';
}
