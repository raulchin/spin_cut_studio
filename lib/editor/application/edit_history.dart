import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';

import '../../audio_engine/advanced_audio.dart';
import '../../audio_engine/audio_engine.dart';
import '../../audio_engine/track_player.dart';
import '../../library/domain/imported_track.dart';

typedef _Revision = ({
  File? source,
  Directory directory,
  AudioInfo info,
  List<Duration> splits,
  AudioRange? range,
  Duration position,
});

class EditHistory extends ChangeNotifier {
  EditHistory(
    this.original,
    this.audio,
    this.createPlayer,
    List<Duration> splits,
  ) : track = original,
      _versions = [
        (
          source: original.source,
          directory: original.directory,
          info: original.info,
          splits: List.unmodifiable(splits),
          range: null,
          position: original.player.position,
        ),
      ];

  static const _historyLimit = 9;
  final ImportedTrack original;
  final AdvancedAudio audio;
  final TrackPlayer Function() createPlayer;
  final List<_Revision> _versions;
  ImportedTrack track;
  int _cursor = 0;
  bool _closed = false;
  Future<void>? _pending;
  ExportCancellation? _cancellation;
  bool failed = false;
  bool noSpace = false;

  _Revision get _current => _versions[_cursor];
  List<Duration> get splits => _current.splits;
  AudioRange? get range => _current.range;
  bool get busy => _pending != null;
  bool get canCancel => _cancellation != null;
  bool get canUndo => _cursor > 0;
  bool get canRedo => _cursor + 1 < _versions.length;

  Future<void> split(AudioRange range, Duration maximum) => _run(() async {
    if (splits.length >= 100) return;
    final position = track.player.position;
    final source = _current.info;
    if (position <= Duration.zero || position >= maximum) {
      throw const FormatException(
        'La división debe quedar dentro de la pista.',
      );
    }
    final frame = AudioRange(Duration.zero, position).samples(source).end;
    final last = AudioRange(Duration.zero, maximum).samples(source).end;
    if (frame >= last) {
      throw const FormatException('División fuera de la pista.');
    }
    final snapped = Duration(
      microseconds: (frame * Duration.microsecondsPerSecond / source.sampleRate)
          .round(),
    );
    if (splits.contains(snapped)) return;
    _remember(range);
    final revised = [...splits, snapped]..sort();
    await _append(_snapshot(splits: revised, range: range));
  });

  Future<void> apply(AudioEdit edit, AudioRange range, List<MixLayer> layers) =>
      _run(() async {
        final source = track.source;
        if (source == null) throw StateError('Pista sin origen.');
        final cancellation = _cancellation = ExportCancellation();
        _notify();
        await track.player.pause();
        cancellation.check();
        _remember(range);
        final work = await original.directory.parent.createTemp(
          'spincut-edit-',
        );
        try {
          final output = File('${work.path}/edit.wav');
          final info = await audio.render(
            source: source,
            info: track.info,
            selection: range,
            edit: edit,
            output: output,
            cancellation: cancellation,
            layers: layers,
          );
          final revision = _editedVersion(output, work, info, edit, range);
          await _activate(revision, cancellation);
          await _append(revision);
        } catch (_) {
          // Tras activar, la versión pasa a ser propiedad del historial.
          if (track.directory.path != work.path) await _remove(work);
          rethrow;
        }
      });

  _Revision _editedVersion(
    File source,
    Directory work,
    AudioInfo info,
    AudioEdit edit,
    AudioRange selection,
  ) {
    final removed = edit == AudioEdit.remove;
    final remaining = removed
        ? <Duration>[
            for (final split in splits)
              if (split <= selection.start)
                split
              else if (split >= selection.end)
                split - (selection.end - selection.start),
          ]
        : splits;
    final end = info.duration;
    final position = track.player.position;
    return (
      source: source,
      directory: work,
      info: info,
      splits: List.unmodifiable(
        remaining.where((time) => time > Duration.zero && time < end).toSet(),
      ),
      range: !removed && selection.end <= end
          ? selection
          : AudioRange(Duration.zero, end),
      position: removed && position > selection.start
          ? (position < selection.end
                ? selection.start
                : position - (selection.end - selection.start))
          : position,
    );
  }

  Future<void> jump(int delta, AudioRange range) => _run(() async {
    final target = _cursor + delta;
    if (target < 0 || target >= _versions.length) return;
    _remember(range);
    await _activate(_versions[target], null);
    _cursor = target;
  });

  void _remember(AudioRange range) =>
      _versions[_cursor] = _snapshot(splits: splits, range: range);

  _Revision _snapshot({
    required List<Duration> splits,
    required AudioRange range,
  }) => (
    source: track.source,
    info: track.info,
    directory: track.directory,
    splits: List.unmodifiable(splits),
    range: range,
    position: track.player.position,
  );

  Future<void> _append(_Revision revision) async {
    final discarded = _versions.sublist(_cursor + 1);
    _versions.removeRange(_cursor + 1, _versions.length);
    _versions.add(revision);
    if (_versions.length > _historyLimit) discarded.add(_versions.removeAt(0));
    _cursor = _versions.length - 1;
    for (final version in discarded) {
      if (version.directory.path != original.directory.path &&
          !_versions.any(
            (entry) => entry.directory.path == version.directory.path,
          )) {
        await _remove(version.directory);
      }
    }
  }

  Future<void> _activate(
    _Revision revision,
    ExportCancellation? cancellation,
  ) async {
    if (revision.source?.path == track.source?.path) return;
    final base = revision.directory.path == original.directory.path;
    final player = base ? original.player : createPlayer();
    final previous = track;
    try {
      if (!base) await player.load(revision.source!);
      await previous.player.pause();
      await player.seek(
        _within(revision.position, player.duration ?? revision.info.duration),
      );
      cancellation?.check();
      if (_closed) throw const AudioCancelled();
      track = base
          ? original
          : ImportedTrack(
              name: original.name,
              info: revision.info,
              player: player,
              directory: revision.directory,
              usesPlaybackCopy: false,
              source: revision.source,
            );
    } catch (_) {
      if (!base) await player.close();
      rethrow;
    }
    if (!identical(previous, original)) await _closePlayer(previous.player);
  }

  Duration _within(Duration time, Duration limit) => Duration(
    microseconds: time.inMicroseconds.clamp(0, limit.inMicroseconds),
  );

  Future<void> _run(Future<void> Function() action) {
    if (_closed || busy) return Future.value();
    failed = false;
    noSpace = false;
    final operation = _pending = Future.microtask(() async {
      try {
        if (_closed) return;
        await action();
      } on AudioCancelled {
        // El historial conserva la versión anterior.
      } catch (error) {
        if (_cancellation?.requested != true) {
          noSpace =
              (error is FileSystemException &&
                  error.osError?.errorCode == 28) ||
              error.toString().contains('No space left');
          failed = true;
          debugPrint('Falló la edición de audio: $error');
        }
      } finally {
        _pending = null;
        _cancellation = null;
        _notify();
      }
    });
    _notify();
    return operation;
  }

  Future<void> cancel() async {
    try {
      await _cancellation?.cancel();
    } catch (error) {
      debugPrint('No se pudo cancelar la edición: $error');
    }
  }

  void _notify() {
    if (!_closed) notifyListeners();
  }

  Future<void> _remove(Directory directory) async {
    try {
      if (await directory.exists()) await directory.delete(recursive: true);
    } on FileSystemException catch (error) {
      debugPrint('No se pudo limpiar una versión: $error');
    }
  }

  Future<void> _closePlayer(TrackPlayer player) async {
    try {
      await player.close();
    } catch (error) {
      debugPrint('No se pudo liberar el reproductor de edición: $error');
    }
  }

  Future<void> _close() async {
    final pending = _pending;
    await cancel();
    await pending;
    if (!identical(track, original)) await _closePlayer(track.player);
    for (final directory
        in _versions.map((entry) => entry.directory.path).toSet()) {
      if (directory != original.directory.path) {
        await _remove(Directory(directory));
      }
    }
  }

  @override
  void dispose() {
    _closed = true;
    unawaited(_close());
    super.dispose();
  }
}
