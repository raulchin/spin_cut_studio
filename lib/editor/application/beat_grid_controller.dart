import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../audio_engine/audio_engine.dart';
import '../../audio_engine/beat_analysis.dart';
import '../../audio_engine/beat_analysis_service.dart';
import '../../library/domain/imported_track.dart';
import 'beat_grid.dart';

class BeatGridController extends ChangeNotifier {
  BeatGridController(this.track, this.service);

  final ImportedTrack track;
  final BeatAnalysisService service;
  ExportCancellation? _operation;
  bool _closed = false;
  BeatAnalysis? _analysis;
  BeatGrid? _detected;
  BeatGrid? _manual;
  bool failed = false;
  bool visible = true;
  bool snap = false;
  BeatResolution resolution = BeatResolution.one;
  double? manualBpm;
  Duration? manualOrigin;

  bool get analyzing => _operation != null;
  bool get measured => _analysis != null;
  int? _bpm;
  int? get bpm => _bpm;
  Duration? get firstBeat {
    for (final beat in _analysis?.beats ?? const <DetectedBeat>[]) {
      if (beat.confidence >= BeatAnalysis.reliable) {
        return Duration(microseconds: beat.micros);
      }
    }
    return null;
  }

  BeatGrid? get grid => _manual ?? _detected;

  Future<void> restore() async {
    final source = track.source;
    if (source == null) return;
    final cached = await service.cached(source, track.directory);
    if (!_closed && !analyzing && !measured && cached != null) _install(cached);
  }

  Future<void> analyze() async {
    final source = track.source;
    if (_closed || analyzing || source == null) return;
    final cancellation = _operation = ExportCancellation();
    failed = false;
    notifyListeners();
    try {
      final analysis = await service.analyze(
        source,
        track.directory,
        cancellation,
      );
      if (!_closed && !cancellation.requested) _install(analysis);
    } on AudioCancelled {
      // Una revisión retirada no publica resultados.
    } catch (error) {
      if (!cancellation.requested) {
        failed = true;
        debugPrint('No se pudo analizar la cuadrícula: $error');
      }
    } finally {
      _operation = null;
      if (!_closed) notifyListeners();
    }
  }

  void _install(BeatAnalysis analysis) {
    _analysis = analysis;
    _bpm = analysis.bpm;
    _detected = _bpm == null ? null : BeatGrid.detected(analysis);
    notifyListeners();
  }

  Future<void> cancel() async {
    try {
      await _operation?.cancel();
    } catch (error) {
      debugPrint('No se pudo cancelar el análisis de pulsos: $error');
    }
  }

  void setVisible(bool value) {
    visible = value;
    notifyListeners();
  }

  void toggleSnap() {
    if (grid == null) return;
    snap = !snap;
    notifyListeners();
  }

  void setResolution(BeatResolution value) {
    resolution = value;
    notifyListeners();
  }

  void setManual(double bpm, Duration origin, Duration maximum) {
    manualBpm = bpm;
    manualOrigin = origin;
    _manual = BeatGrid.manual(bpm, origin, maximum);
    notifyListeners();
  }

  void useDetected() {
    manualBpm = null;
    manualOrigin = null;
    _manual = null;
    if (_detected == null) snap = false;
    notifyListeners();
  }

  Duration? snapTime(
    Duration time,
    Duration minimum,
    Duration maximum,
    Duration current,
  ) {
    final active = grid;
    if (!snap || active == null || !active.canSnapAt(time)) return null;
    return active.nearest(time, minimum, maximum, resolution) ?? current;
  }

  @override
  void dispose() {
    _closed = true;
    unawaited(cancel());
    super.dispose();
  }
}
