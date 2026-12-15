import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../audio_engine/audio_engine.dart';
import '../../audio_engine/ffmpeg_audio.dart';
import '../../audio_engine/just_audio_preview.dart';
import '../../audio_engine/track_player.dart';
import '../../audio_engine/waveform/waveform_cache.dart';
import '../../audio_engine/waveform/waveform_service.dart';
import '../../core/l10n/generated/app_localizations.dart';
import '../../core/theme/studio_theme.dart';
import '../../core/widgets/studio_page.dart';
import '../../library/application/library_controller.dart';
import '../../library/application/library_importer.dart';
import '../../library/domain/imported_track.dart';
import '../application/cut_controller.dart';
import 'cut_controls.dart';
import 'waveform_timeline.dart';

class EditorPage extends StatelessWidget {
  const EditorPage({
    super.key,
    required this.library,
    this.waveforms = const WaveformService(FfmpegAudio(KitAudioCommands())),
    this.audio = const FfmpegAudio(KitAudioCommands()),
    this.createFragmentPlayer = JustAudioPreview.new,
    this.openExport,
    this.savedSelection,
    this.saveProject,
  });

  final LibraryController library;
  final WaveformService waveforms;
  final FfmpegAudio audio;
  final FragmentPlayer Function() createFragmentPlayer;
  final void Function(ImportedTrack, AudioRange)? openExport;
  final AudioRange? Function(ImportedTrack)? savedSelection;
  final Future<void> Function(ImportedTrack, AudioRange)? saveProject;

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    return ListenableBuilder(
      listenable: library,
      builder: (context, _) {
        final track = library.track;
        return StudioPage(
          children: [
            if (track == null)
              StudioPanel(
                icon: Icons.graphic_eq,
                title: strings.editorEmptyTitle,
                description: strings.editorEmptyDescription,
              )
            else
              _TrackEditor(
                key: ObjectKey(track),
                track: track,
                library: library,
                waveforms: waveforms,
                audio: audio,
                createFragmentPlayer: createFragmentPlayer,
                openExport: openExport,
                initialRange: savedSelection?.call(track),
                saveProject: saveProject,
              ),
          ],
        );
      },
    );
  }
}

class _TrackEditor extends StatefulWidget {
  const _TrackEditor({
    super.key,
    required this.track,
    required this.library,
    required this.waveforms,
    required this.audio,
    required this.createFragmentPlayer,
    required this.openExport,
    required this.initialRange,
    required this.saveProject,
  });

  final ImportedTrack track;
  final LibraryController library;
  final WaveformService waveforms;
  final FfmpegAudio audio;
  final FragmentPlayer Function() createFragmentPlayer;
  final void Function(ImportedTrack, AudioRange)? openExport;
  final AudioRange? initialRange;
  final Future<void> Function(ImportedTrack, AudioRange)? saveProject;

  @override
  State<_TrackEditor> createState() => _TrackEditorState();
}

class _TrackEditorState extends State<_TrackEditor> {
  late final _cut = CutController(
    widget.track,
    widget.audio,
    widget.createFragmentPlayer,
    initialRange: widget.initialRange,
  );
  ExportCancellation? _cancellation;
  WaveformCache? _cache;
  bool _loading = true;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    unawaited(_load());
  }

  Future<void> _load() async {
    final track = widget.track;
    final source = track.source;
    if (source == null) {
      _loading = false;
      return;
    }
    final cancellation = _cancellation = ExportCancellation();
    try {
      final cache = await widget.waveforms.load(
        source: source,
        owner: track.directory,
        info: track.info,
        cancellation: cancellation,
        onProgress: (cache) {
          if (mounted) setState(() => _cache = cache);
        },
      );
      if (mounted) {
        _cut.useDecodedLength(cache.frames);
        setState(() => _cache = cache);
      }
    } catch (error) {
      debugPrint('No se pudo generar la onda: $error');
      if (mounted) setState(() => _cache = null);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  void dispose() {
    final cancellation = _cancellation;
    if (_loading && cancellation != null) unawaited(_cancel(cancellation));
    _cut.dispose();
    super.dispose();
  }

  Future<void> _cancel(ExportCancellation cancellation) async {
    try {
      await cancellation.cancel();
    } catch (error) {
      debugPrint('No se pudo cancelar la extracción: $error');
    }
  }

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: !_saving,
    child: ListenableBuilder(
      listenable: _cut,
      builder: (context, _) => _content(context),
    ),
  );

  Widget _content(BuildContext context) {
    final strings = AppLocalizations.of(context);
    final track = widget.track;
    final cache = _cache;
    final fragment = _cut.preview;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: StudioLayout.small,
      children: [
        Text(track.name, style: Theme.of(context).textTheme.headlineSmall),
        if (cache != null)
          Card(
            clipBehavior: Clip.antiAlias,
            child: Padding(
              padding: const EdgeInsets.all(StudioLayout.small),
              child: WaveformTimeline(
                cache: cache,
                player: fragment ?? track.player,
                duration: track.playbackDuration,
                seek: fragment != null ? _cut.seekPreview : _seekTrack,
                selection: _cut.range,
                positionOffset: fragment == null
                    ? Duration.zero
                    : _cut.range.start,
                moveMarker: _cut.editable
                    ? (start, position) =>
                          _cut.moveMarker(start: start, position: position)
                    : null,
              ),
            ),
          ),
        if (_loading) ...[
          const LinearProgressIndicator(),
          Text(strings.waveformLoading),
        ] else if (cache == null)
          Text(strings.waveformError),
        if (widget.library.failure == LibraryFailure.playback)
          Text(strings.playbackError),
        if (fragment == null) _playbackButton(strings),
        CutControls(cut: _cut),
        if (widget.saveProject != null && track.source != null)
          OutlinedButton.icon(
            onPressed: _saving || _cut.busy ? null : _save,
            icon: const Icon(Icons.save_outlined),
            label: Text(_saving ? strings.projectSaving : strings.projectSave),
          ),
        if (widget.openExport != null && track.source != null)
          OutlinedButton.icon(
            onPressed: _saving || _cut.busy ? null : _export,
            icon: const Icon(Icons.file_upload_outlined),
            label: Text(strings.exportSelection),
          ),
      ],
    );
  }

  Future<void> _save() async {
    if (_saving || _cut.busy) return;
    setState(() => _saving = true);
    try {
      await widget.saveProject?.call(widget.track, _cut.range);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _export() async {
    if (_saving) return;
    if (_cut.preview?.playback.playing == true) await _cut.togglePlayback();
    if (mounted) widget.openExport?.call(widget.track, _cut.range);
  }

  void _seekTrack(Duration position) {
    if (!_cut.busy) unawaited(widget.library.seek(position));
  }

  Widget _playbackButton(AppLocalizations strings) => Center(
    child: StreamBuilder<TrackPlayback>(
      stream: widget.track.player.playbackChanges,
      initialData: widget.track.player.playback,
      builder: (context, snapshot) {
        final playing = snapshot.data?.playing ?? false;
        return FilledButton.icon(
          onPressed: widget.library.importing || _cut.busy
              ? null
              : widget.library.togglePlayback,
          icon: Icon(playing ? Icons.pause : Icons.play_arrow),
          label: Text(playing ? strings.pauseAudio : strings.playAudio),
        );
      },
    ),
  );
}
