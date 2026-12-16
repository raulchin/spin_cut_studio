import 'dart:async';
import 'dart:io';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';

import '../../audio_engine/audio_engine.dart';
import '../../audio_engine/ffmpeg_audio.dart';
import '../../audio_engine/track_player.dart';
import '../../library/domain/imported_track.dart';

class CutController extends ChangeNotifier {
  CutController(
    this.track,
    this.audio,
    this.createPlayer, {
    AudioRange? initialRange,
  }) : _range = AudioRange(Duration.zero, track.info.duration),
       _source = track.info {
    if (initialRange != null) setRange(initialRange.start, initialRange.end);
  }

  final ImportedTrack track;
  final FfmpegAudio audio;
  final FragmentPlayer Function() createPlayer;
  AudioInfo _source;
  AudioRange _range;
  AudioRange? _prepared;
  FragmentPlayer? _player;
  Directory? _workspace;
  ExportCancellation? _cancellation;
  Future<void>? _operation;
  StreamSubscription<Object>? _errors;
  bool _previewing = false;
  bool _loop = false;
  bool _failed = false;
  bool _closed = false;

  AudioRange get range => _range;
  Duration get maximum => _source.duration;
  FragmentPlayer? get preview => _previewing ? _player : null;
  bool get rendering => _cancellation != null;
  bool get busy => _operation != null;
  bool get editable => !busy && !rendering && !_previewing;
  bool get loop => _loop;
  bool get failed => _failed;

  void useDecodedLength(int frames) {
    if (_closed || !editable) return;
    final duration = Duration(
      microseconds:
          (frames * Duration.microsecondsPerSecond / _source.sampleRate)
              .round(),
    );
    if (duration <= Duration.zero || duration >= maximum) return;
    final source = (
      codec: _source.codec,
      container: _source.container,
      channels: _source.channels,
      sampleRate: _source.sampleRate,
      duration: duration,
    );
    _source = source;
    if (_range.end > duration) {
      if (!setRange(_range.start, duration)) setRange(Duration.zero, duration);
      return;
    }
    _notify();
  }

  bool setRange(Duration start, Duration end) => _setRange(start, end);

  bool setBeatLoop(AudioRange range) =>
      _setRange(range.start, range.end, enableLoop: true);

  bool _setRange(Duration start, Duration end, {bool enableLoop = false}) {
    if (_closed || !editable) return false;
    final candidate = AudioRange(start, end);
    try {
      candidate.samples(_source);
    } on FormatException {
      return false;
    }
    final sameRange = start == _range.start && end == _range.end;
    if (sameRange && (!enableLoop || _loop)) return true;
    if (enableLoop) _loop = true;
    _range = candidate;
    _failed = false;
    _notify();
    return true;
  }

  void moveMarker({
    required bool start,
    required Duration position,
    Duration? Function(Duration time, Duration minimum, Duration maximum)? snap,
  }) {
    final step = Duration(
      microseconds: math.max(
        1000,
        (Duration.microsecondsPerSecond / _source.sampleRate).ceil(),
      ),
    );
    final lower = start ? Duration.zero : _range.start + step;
    final upper = start ? _range.end - step : maximum;
    if (lower > upper) return;
    final adjusted = snap?.call(position, lower, upper);
    if (adjusted == (start ? _range.start : _range.end)) return;
    final snapped =
        adjusted ??
        Duration(milliseconds: (position.inMicroseconds / 1000).round());
    final bounded = Duration(
      microseconds: snapped.inMicroseconds.clamp(
        lower.inMicroseconds,
        upper.inMicroseconds,
      ),
    );
    setRange(start ? bounded : _range.start, start ? _range.end : bounded);
  }

  Future<void> listen() => _run(() async {
    final source = track.source;
    if (source == null) throw StateError('No hay archivo de origen.');
    final cancellation = _cancellation = ExportCancellation();
    _notify();
    await track.player.pause();
    if (!identical(_prepared, _range)) {
      await _prepare(source, cancellation);
    }
    cancellation.check();
    final player = _player!;
    await player.setLoop(_loop);
    await player.seek(Duration.zero);
    cancellation.check();
    _previewing = true;
    unawaited(_play(player));
  });

  Future<void> _prepare(File source, ExportCancellation cancellation) async {
    await _release();
    cancellation.check();
    try {
      final workspace = _workspace = await track.directory.parent.createTemp(
        'spincut-cut-',
      );
      final file = await audio.export(
        input: source,
        source: _source,
        range: _range,
        format: AudioFormat.wav,
        workspace: workspace,
        cancellation: cancellation,
      );
      cancellation.check();
      final player = _player = createPlayer();
      await player.load(file);
      cancellation.check();
      _errors = player.errors.listen((_) => _playbackFailed());
      _prepared = _range;
    } catch (_) {
      await _release();
      rethrow;
    }
  }

  Future<void> togglePlayback() => _run(() async {
    final player = preview;
    if (player == null) return;
    if (player.playback.playing) {
      await player.pause();
    } else {
      if (player.playback.completed) {
        await player.pause();
        await player.seek(Duration.zero);
      }
      unawaited(_play(player));
    }
  });

  Future<void> setLoop(bool enabled) => _run(() async {
    await _player?.setLoop(enabled);
    _loop = enabled;
  });

  Future<void> backToTrack() => _run(() async {
    await preview?.pause();
    _previewing = false;
  });

  Future<void> seekPreview(Duration position) => _run(() async {
    final player = preview;
    if (player == null) return;
    final relative = position - _range.start;
    final end = player.duration ?? (_range.end - _range.start);
    if (player.playback.completed) await player.pause();
    await player.seek(
      Duration(
        microseconds: relative.inMicroseconds.clamp(0, end.inMicroseconds),
      ),
    );
  });

  Future<void> _play(FragmentPlayer player) async {
    try {
      await player.play();
    } catch (_) {
      if (identical(player, preview)) _playbackFailed();
    }
  }

  void _playbackFailed() {
    _failed = true;
    _notify();
  }

  Future<void> _run(Future<void> Function() action) async {
    if (_closed || busy) return;
    _failed = false;
    // Se reserva la operación antes de notificar o iniciar trabajo asíncrono.
    final finished = Completer<void>();
    _operation = finished.future;
    _notify();
    try {
      await action();
    } on AudioCancelled {
      // La cancelación es una salida normal.
    } catch (error) {
      if (!(_cancellation?.requested ?? false)) {
        debugPrint('No se pudo preparar o escuchar el recorte: $error');
        _failed = true;
      }
    } finally {
      _cancellation = null;
      _operation = null;
      finished.complete();
      _notify();
    }
  }

  Future<void> cancel() async {
    try {
      await _cancellation?.cancel();
    } catch (error) {
      debugPrint('No se pudo cancelar el recorte: $error');
    }
  }

  Future<void> _release() async {
    final player = _player;
    final workspace = _workspace;
    _player = null;
    _workspace = null;
    _prepared = null;
    try {
      await _errors?.cancel();
      _errors = null;
      await player?.close();
    } finally {
      if (workspace != null) await workspace.delete(recursive: true);
    }
  }

  void _notify() {
    if (!_closed) notifyListeners();
  }

  Future<void> _close() async {
    try {
      final pending = _operation;
      await cancel();
      await pending;
      await _release();
    } catch (error) {
      debugPrint('No se pudo liberar el recorte: $error');
    }
  }

  @override
  void dispose() {
    _closed = true;
    unawaited(_close());
    super.dispose();
  }
}
