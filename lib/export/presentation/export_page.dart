import 'dart:async';

import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../audio_engine/audio_engine.dart';
import '../../audio_engine/encoding_options.dart';
import '../../audio_engine/ffmpeg_audio.dart';
import '../../audio_engine/waveform/waveform_cache.dart';
import '../../core/l10n/generated/app_localizations.dart';
import '../../core/theme/studio_theme.dart';
import '../../core/widgets/studio_page.dart';
import '../../core/widgets/studio_primary_action.dart';
import '../../library/domain/imported_track.dart';
import '../application/export_controller.dart';
import '../data/export_destination.dart';
import 'export_format_choices.dart';
import 'export_status.dart';
import 'export_summary.dart';

class ExportPage extends StatelessWidget {
  const ExportPage({
    super.key,
    this.track,
    this.range,
    this.waveform,
    this.audio = const FfmpegAudio(KitAudioCommands()),
    this.destination = const NativeExportDestination(),
  });

  final ImportedTrack? track;
  final AudioRange? range;
  final WaveformCache? waveform;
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
        waveform: waveform,
        audio: audio,
        destination: destination,
      );
    }
    return StudioPage(
      compact: true,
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
    required this.waveform,
    required this.audio,
    required this.destination,
  });

  final ImportedTrack track;
  final AudioRange? range;
  final WaveformCache? waveform;
  final FfmpegAudio audio;
  final ExportDestination destination;

  @override
  State<_ExportForm> createState() => _ExportFormState();
}

class _ExportFormState extends State<_ExportForm> {
  final _form = GlobalKey<FormState>();
  final _nameField = GlobalKey<FormFieldState<String>>();
  final _status = GlobalKey();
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
      child: StudioPage(
        compact: true,
        children: [LayoutBuilder(builder: _layout)],
      ),
    ),
  );

  Widget _layout(BuildContext context, BoxConstraints constraints) {
    const spacing = StudioLayout.medium;
    final width = constraints.maxWidth;
    final wide = width >= StudioLayout.wideNavigation - spacing * 2;
    final summaryWidth = wide ? (width - spacing) * .36 : width;
    return Flex(
      direction: wide ? Axis.horizontal : Axis.vertical,
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: spacing,
      children: [
        SizedBox(
          width: summaryWidth,
          child: ExportSummary(
            name: widget.track.name,
            duration: _job.duration,
            range: widget.range,
            waveform: widget.waveform,
          ),
        ),
        SizedBox(
          width: wide ? width - summaryWidth - spacing : width,
          child: _formContent(context),
        ),
      ],
    );
  }

  Widget _formContent(BuildContext context) {
    final strings = AppLocalizations.of(context);
    final formats = _job.formats;
    final options =
        _options ??
        (formats == null || formats.isEmpty
            ? null
            : EncodingOptions.defaults(formats.first, widget.track.info));
    return Column(
      spacing: StudioLayout.medium,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (formats == null) ...[
          LinearProgressIndicator(semanticsLabel: strings.exportFormatsLoading),
          Text(strings.exportFormatsLoading),
        ],
        if (formats != null && options != null)
          _settings(strings, options, formats),
        ExportStatus(key: _status, job: _job),
      ],
    );
  }

  Widget _settings(
    AppLocalizations strings,
    EncodingOptions options,
    List<AudioFormat> formats,
  ) {
    final format = options.format;
    final enabled = !_job.busy;
    return Form(
      key: _form,
      child: Column(
        spacing: StudioLayout.medium,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ExportFormatChoices(
            available: formats,
            selected: format,
            onChanged: enabled
                ? (value) => setState(
                    () => _options = EncodingOptions.defaults(
                      value,
                      widget.track.info,
                    ),
                  )
                : null,
          ),
          _choice(
            strings.exportQuality,
            options.quality,
            format.qualities(options.sampleRate),
            (value) => _quality(strings, format, value),
            (value) => _setOptions(options, quality: value),
          ),
          _filename(strings, format),
          _audioSettings(strings, options),
          StudioPrimaryAction(
            onPressed: enabled ? () => _render(options) : null,
            icon: Icons.file_upload_outlined,
            label: strings.exportGenerate,
          ),
        ],
      ),
    );
  }

  Widget _filename(AppLocalizations strings, AudioFormat format) {
    final suffix = '.${format.extension}';
    return TextFormField(
      key: _nameField,
      initialValue: _name,
      enabled: !_job.busy,
      decoration: _decoration(strings.exportName).copyWith(
        suffixIcon: _name.trim().toLowerCase().endsWith(suffix)
            ? null
            : Padding(
                padding: const EdgeInsetsDirectional.only(
                  end: StudioLayout.medium,
                ),
                child: Center(widthFactor: 1, child: Text(suffix)),
              ),
      ),
      onChanged: (value) => setState(() => _name = value),
      validator: (value) {
        try {
          exportFilename(value ?? '', format);
          return null;
        } on FormatException {
          return strings.exportInvalidName;
        }
      },
    );
  }

  Widget _audioSettings(AppLocalizations strings, EncodingOptions options) {
    final format = options.format;
    final number = NumberFormat.decimalPattern(
      Localizations.localeOf(context).toLanguageTag(),
    );
    String rateLabel(int rate) =>
        strings.audioSampleRateHz(number.format(rate));
    return Card(
      child: ExpansionTile(
        maintainState: true,
        shape: const Border(),
        collapsedShape: const Border(),
        title: Text(strings.exportAudioSettings),
        subtitle: Text(
          '${strings.exportChannelCount(options.channels)} · ${rateLabel(options.sampleRate)}',
        ),
        childrenPadding: const EdgeInsets.all(StudioLayout.medium),
        children: [
          _choice(
            strings.audioChannelsLabel,
            options.channels,
            format.channelCounts(widget.track.info.channels),
            strings.exportChannelCount,
            (value) => _setOptions(options, channels: value),
          ),
          const SizedBox(height: StudioLayout.small),
          _choice(
            strings.exportRate,
            options.sampleRate,
            format.sampleRates(widget.track.info.sampleRate),
            rateLabel,
            (value) => _setOptions(options, rate: value),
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
    isDense: MediaQuery.textScalerOf(context).scale(16) < 21,
    decoration: _decoration(label),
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

  InputDecoration _decoration(String label) => InputDecoration(
    labelText: label,
    errorMaxLines: 3,
    filled: true,
    fillColor: Theme.of(context).colorScheme.surfaceContainer,
    border: OutlineInputBorder(
      borderRadius: BorderRadius.circular(StudioLayout.medium),
    ),
  );

  Future<void> _render(EncodingOptions options) async {
    if (_form.currentState?.validate() != true) {
      _reveal(_nameField, ScrollPositionAlignmentPolicy.keepVisibleAtStart);
      return;
    }
    FocusScope.of(context).unfocus();
    final pending = _job.render(_name, options);
    _reveal(_status, ScrollPositionAlignmentPolicy.keepVisibleAtEnd);
    await pending;
    if (mounted) {
      _reveal(_status, ScrollPositionAlignmentPolicy.keepVisibleAtEnd);
    }
  }

  void _reveal(GlobalKey key, ScrollPositionAlignmentPolicy alignment) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final anchor = key.currentContext;
      if (anchor != null) {
        final duration = MediaQuery.disableAnimationsOf(anchor)
            ? Duration.zero
            : const Duration(milliseconds: 180);
        unawaited(
          Scrollable.ensureVisible(
            anchor,
            alignmentPolicy: alignment,
            duration: duration,
          ),
        );
      }
    });
  }
}
