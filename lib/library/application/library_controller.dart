import 'dart:async';

import 'package:flutter/foundation.dart';

import '../domain/imported_track.dart';
import 'library_importer.dart';

class LibraryController extends ChangeNotifier {
  LibraryController(this._importer);

  final LibraryImporter _importer;
  ImportedTrack? _track;
  LibraryFailure? _failure;
  Future<void>? _import;
  StreamSubscription<Object>? _errors;
  bool _closed = false;

  ImportedTrack? get track => _track;
  LibraryFailure? get failure => _failure;
  bool get importing => _import != null;

  Future<void> importTrack() async {
    await _replaceTrack(_importer.pickTrack);
  }

  Future<bool> openStoredTrack(
    Future<ImportedTrack> Function() load,
    Duration position,
  ) => _replaceTrack(load, position: position);

  Future<bool> _replaceTrack(
    Future<ImportedTrack?> Function() load, {
    Duration? position,
  }) async {
    if (importing || _closed) return false;
    _failure = null;
    final operation = _loadTrack(load, position);
    _import = operation;
    notifyListeners();
    try {
      return await operation;
    } finally {
      _import = null;
      if (!_closed) notifyListeners();
    }
  }

  Future<bool> _loadTrack(
    Future<ImportedTrack?> Function() load,
    Duration? position,
  ) async {
    ImportedTrack? unowned;
    try {
      final previous = _track;
      if (previous != null) await _control(previous.player.pause);
      if (_closed) return false;
      final candidate = unowned = await load();
      if (candidate == null || _closed) return false;
      if (position != null) await _restorePosition(candidate, position);
      if (_closed) return false;
      await _releaseCurrentTrack();
      if (_closed) return false;
      _track = candidate;
      unowned = null;
      _failure = null;
      _errors = candidate.player.errors.listen(
        (_) => _playbackFailed(candidate),
      );
      return true;
    } on LibraryFailure catch (failure) {
      _failure = failure;
    } catch (_) {
      _failure = LibraryFailure.read;
    } finally {
      if (unowned != null) await _closeTrack(unowned);
    }
    return false;
  }

  Future<void> _restorePosition(ImportedTrack track, Duration position) async {
    try {
      await track.player.seek(_clampPosition(track, position));
    } catch (_) {
      throw LibraryFailure.playback;
    }
  }

  Future<void> togglePlayback() async {
    final player = _track?.player;
    if (player == null || importing || _closed) return;
    await _control(() async {
      final state = player.playback;
      if (state.playing) {
        await player.pause();
        return;
      }
      if (state.completed) {
        await player.pause();
        await player.seek(Duration.zero);
      }
      if (!importing && !_closed && identical(_track?.player, player)) {
        // play() termina al pausar o finalizar; no debe bloquear los controles.
        unawaited(_control(player.play));
      }
    });
  }

  Future<void> seek(Duration position) async {
    final current = _track;
    if (current == null || importing || _closed) return;
    final clamped = _clampPosition(current, position);
    await _control(() async {
      if (current.player.playback.completed) await current.player.pause();
      if (!_closed && identical(_track, current)) {
        await current.player.seek(clamped);
      }
    });
  }

  Duration _clampPosition(ImportedTrack track, Duration position) => Duration(
    microseconds: position.inMicroseconds.clamp(
      0,
      track.playbackDuration.inMicroseconds,
    ),
  );

  Future<void> removeTrack() async {
    if (importing || _closed) return;
    _failure = null;
    final cleanup = _releaseCurrentTrack();
    notifyListeners();
    await cleanup;
  }

  Future<void> _control(Future<void> Function() command) async {
    final current = _track;
    try {
      await command();
    } catch (_) {
      if (current != null) _playbackFailed(current);
    }
  }

  void _playbackFailed(ImportedTrack current) {
    if (_closed || !identical(_track, current)) return;
    _failure = LibraryFailure.playback;
    notifyListeners();
  }

  Future<void> _releaseCurrentTrack() async {
    final current = _track;
    final errors = _errors;
    _track = null;
    _errors = null;
    await errors?.cancel();
    if (current != null) await _closeTrack(current);
  }

  Future<void> _closeTrack(ImportedTrack current) async {
    try {
      await current.close();
    } catch (error) {
      debugPrint('No se pudo liberar la pista temporal: $error');
    }
  }

  @override
  void dispose() {
    _closed = true;
    unawaited(_releaseCurrentTrack());
    super.dispose();
  }
}
