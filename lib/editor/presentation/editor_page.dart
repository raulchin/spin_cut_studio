import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../audio_engine/advanced_audio.dart';
import '../../audio_engine/audio_engine.dart';
import '../../audio_engine/beat_analysis_service.dart';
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
import '../../library/data/local_library_importer.dart';
import '../../library/domain/imported_track.dart';
import '../application/cut_controller.dart';
import '../application/beat_grid_controller.dart';
import '../application/edit_history.dart';
import 'advanced_tools.dart';
import 'beat_grid_panel.dart';
import 'cut_controls.dart';
import 'editor_transport.dart';
import 'editor_workspace.dart';
import 'mix_dialog.dart';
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
    this.savedSplits,
    this.saveProject,
    this.pickLayer,
  });

  final LibraryController library;
  final WaveformService waveforms;
  final FfmpegAudio audio;
  final FragmentPlayer Function() createFragmentPlayer;
  final void Function(ImportedTrack, AudioRange, WaveformCache?)? openExport;
  final AudioRange? Function(ImportedTrack)? savedSelection;
  final List<Duration> Function(ImportedTrack)? savedSplits;
  final Future<void> Function(
    ImportedTrack,
    ImportedTrack,
    AudioRange,
    List<Duration>,
  )?
  saveProject;
  final Future<ImportedTrack?> Function()? pickLayer;

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    return ListenableBuilder(
      listenable: library,
      builder: (context, _) {
        final track = library.track;
        return track == null
            ? Scaffold(
                appBar: AppBar(title: Text(strings.editorTitle)),
                body: StudioPage(
                  children: [
                    StudioPanel(
                      icon: Icons.graphic_eq,
                      title: strings.editorEmptyTitle,
                      description: strings.editorEmptyDescription,
                    ),
                  ],
                ),
              )
            : _EditorSession(
                key: ObjectKey(track),
                original: track,
                page: this,
              );
      },
    );
  }
}

class _EditorSession extends StatefulWidget {
  const _EditorSession({super.key, required this.original, required this.page});

  final ImportedTrack original;
  final EditorPage page;

  @override
  State<_EditorSession> createState() => _EditorSessionState();
}

class _EditorSessionState extends State<_EditorSession> {
  late final _edits = EditHistory(
    widget.original,
    AdvancedAudio(widget.page.audio),
    widget.page.createFragmentPlayer,
    widget.page.savedSplits?.call(widget.original) ?? const [],
  );

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: _edits,
    builder: (context, _) {
      final page = widget.page;
      final track = _edits.track;
      return _TrackEditor(
        key: ObjectKey(track),
        track: track,
        library: page.library,
        waveforms: page.waveforms,
        audio: page.audio,
        createFragmentPlayer: page.createFragmentPlayer,
        openExport: page.openExport,
        initialRange:
            _edits.range ?? page.savedSelection?.call(widget.original),
        saveProject: page.saveProject,
        edits: _edits,
        pickLayer: page.pickLayer,
      );
    },
  );

  @override
  void dispose() {
    _edits.dispose();
    super.dispose();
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
    required this.edits,
    required this.pickLayer,
  });

  final ImportedTrack track;
  final LibraryController library;
  final WaveformService waveforms;
  final FfmpegAudio audio;
  final FragmentPlayer Function() createFragmentPlayer;
  final void Function(ImportedTrack, AudioRange, WaveformCache?)? openExport;
  final AudioRange? initialRange;
  final Future<void> Function(
    ImportedTrack,
    ImportedTrack,
    AudioRange,
    List<Duration>,
  )?
  saveProject;
  final EditHistory edits;
  final Future<ImportedTrack?> Function()? pickLayer;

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
  late final _beats = BeatGridController(
    widget.track,
    BeatAnalysisService(AdvancedAudio(widget.audio)),
  );
  late final _editorChanges = Listenable.merge([_cut, _beats]);
  ExportCancellation? _cancellation;
  WaveformCache? _cache;
  bool _loading = true;
  bool _saving = false;
  bool _playbackError = false;

  @override
  void initState() {
    super.initState();
    unawaited(_load());
    unawaited(_beats.restore());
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
    _beats.dispose();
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
      listenable: _editorChanges,
      builder: (context, _) => _content(context),
    ),
  );

  Widget _content(BuildContext context) {
    final track = widget.track;
    final available = track.source != null;
    final ready = !_saving && !_cut.busy && !widget.edits.busy;
    final editable = ready && _cut.editable;
    return EditorWorkspace(
      header: EditorTrackHeader(
        track: track,
        saving: _saving,
        previewing: _cut.preview != null,
        save: ready && available && widget.saveProject != null ? _save : null,
        export: ready && available && widget.openExport != null
            ? _export
            : null,
        undo: editable && widget.edits.canUndo ? () => _jump(-1) : null,
        redo: editable && widget.edits.canRedo ? () => _jump(1) : null,
      ),
      waveform: (compact) => _waveform(context, editable, compact),
      controls: (compact) => _controls(context, ready, compact),
      toolbar: available
          ? AdvancedTools(
              history: widget.edits,
              cut: _cut,
              enabled: editable,
              mix: _mix,
              tempo: () => BeatGridPanel.show(context, _beats, _cut),
            )
          : null,
    );
  }

  Widget _waveform(BuildContext context, bool editable, bool compact) {
    final strings = AppLocalizations.of(context);
    final track = widget.track;
    final cache = _cache;
    final fragment = _cut.preview;
    return Stack(
      fit: compact ? StackFit.expand : StackFit.passthrough,
      children: [
        if (cache != null)
          Card(
            clipBehavior: Clip.antiAlias,
            child: WaveformTimeline(
              cache: cache,
              player: fragment ?? track.player,
              duration: track.playbackDuration,
              seek: fragment != null ? _cut.seekPreview : _seekTrack,
              selection: _cut.range,
              positionOffset: fragment == null
                  ? Duration.zero
                  : _cut.range.start,
              splits: widget.edits.splits,
              compact: compact,
              beatGrid: _beats.visible ? _beats.grid : null,
              snapEnabled: _beats.snap,
              toggleSnap: _beats.grid == null
                  ? () => BeatGridPanel.show(context, _beats, _cut)
                  : _beats.toggleSnap,
              editMarker: editable
                  ? () => CutControls.showTimeEditor(context, _cut)
                  : null,
              moveMarker: editable
                  ? (start, position) => _cut.moveMarker(
                      start: start,
                      position: position,
                      snap: (time, minimum, maximum) => _beats.snapTime(
                        time,
                        minimum,
                        maximum,
                        start ? _cut.range.start : _cut.range.end,
                      ),
                    )
                  : null,
            ),
          ),
        if (cache == null)
          Padding(
            padding: const EdgeInsets.all(StudioLayout.medium),
            child: Text(
              _loading ? strings.waveformLoading : strings.waveformError,
            ),
          ),
        if (_loading)
          Positioned(
            left: 0,
            right: 0,
            top: 0,
            child: LinearProgressIndicator(
              semanticsLabel: strings.waveformLoading,
            ),
          ),
      ],
    );
  }

  Widget _controls(BuildContext context, bool ready, bool compact) {
    final strings = AppLocalizations.of(context);
    final track = widget.track;
    final fragment = _cut.preview;
    final player = fragment ?? track.player;
    final duration = fragment == null
        ? track.playbackDuration
        : fragment.duration ?? _cut.range.end - _cut.range.start;
    final selection = CutControls(
      cut: _cut,
      enabled: ready,
      compact: compact,
      beatGrid: _beats.grid,
    );
    final transport = EditorTransport(
      key: ObjectKey(player),
      player: player,
      duration: duration,
      fragment: fragment != null,
      enabled: ready && (fragment != null || !widget.library.importing),
      loop: _cut.loop,
      toggle: fragment == null ? _toggleTrack : _cut.togglePlayback,
      setLoop: ready ? _cut.setLoop : null,
      seek: fragment == null
          ? _seekTrack
          : (position) => _cut.seekPreview(_cut.range.start + position),
      selectionStart: fragment == null ? _cut.range.start : Duration.zero,
      selectionEnd: fragment == null && _cut.range.end < duration
          ? _cut.range.end
          : duration,
      back: ready ? _cut.backToTrack : null,
      compact: compact,
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: StudioLayout.small,
      children: [
        LayoutBuilder(
          builder: (context, size) {
            final left = compact ? (size.maxWidth - 8) * .58 : size.maxWidth;
            return Flex(
              direction: compact ? Axis.horizontal : Axis.vertical,
              spacing: StudioLayout.small,
              children: [
                SizedBox(width: left, child: transport),
                SizedBox(
                  width: compact ? size.maxWidth - left - 8 : left,
                  child: selection,
                ),
              ],
            );
          },
        ),
        if (widget.library.failure == LibraryFailure.playback || _playbackError)
          Semantics(liveRegion: true, child: Text(strings.playbackError)),
      ],
    );
  }

  Future<void> _jump(int offset) async {
    final previous = widget.edits.track;
    await widget.edits.jump(offset, _cut.range);
    final selection = widget.edits.range;
    if (mounted &&
        identical(previous, widget.edits.track) &&
        selection != null) {
      _cut.setRange(selection.start, selection.end);
    }
  }

  Future<void> _save() async {
    if (_saving || _cut.busy || widget.edits.busy) return;
    setState(() => _saving = true);
    try {
      await widget.saveProject?.call(
        widget.edits.original,
        widget.track,
        _cut.range,
        widget.edits.splits,
      );
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _export() async {
    if (_saving || widget.edits.busy) return;
    if (_cut.preview?.playback.playing == true) await _cut.togglePlayback();
    if (!mounted) return;
    final cache = _cache;
    widget.openExport?.call(
      widget.track,
      _cut.range,
      cache?.complete == true ? cache : null,
    );
  }

  Future<void> _seekTrack(Duration position) async {
    if (_cut.busy || widget.edits.busy) return;
    if (identical(widget.track, widget.edits.original)) {
      await widget.library.seek(position);
    } else {
      await _playback(() => widget.track.player.seek(position));
    }
  }

  Future<void> _mix() async {
    final layers = await showDialog<List<MixTrack>>(
      context: context,
      builder: (context) => MixDialog(
        baseName: widget.track.name,
        pickTrack: widget.pickLayer ?? LocalLibraryImporter.mobile().pickTrack,
      ),
    );
    if (layers == null) return;
    try {
      if (mounted) {
        await widget.edits.apply(
          AudioEdit.mix,
          _cut.range,
          layers.map((track) => track.layer).toList(),
        );
      }
    } finally {
      await releaseMixTracks(layers);
    }
  }

  Future<void> _toggleTrack() async {
    if (identical(widget.track, widget.edits.original)) {
      await widget.library.togglePlayback();
      return;
    }
    final player = widget.track.player;
    await _playback(() async {
      if (player.playback.playing) {
        await player.pause();
      } else {
        if (player.playback.completed) {
          await player.pause();
          await player.seek(Duration.zero);
        }
        await player.play();
      }
    });
  }

  Future<void> _playback(Future<void> Function() action) async {
    try {
      await action();
    } catch (_) {
      if (mounted) setState(() => _playbackError = true);
    }
  }
}
