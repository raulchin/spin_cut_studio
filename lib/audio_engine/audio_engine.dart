import 'dart:io';

enum AudioFormat {
  mp3('mp3', 'libmp3lame', 'mp3', ['-b:a', '192k']),
  wav('wav', 'pcm_s16le', 'wav'),
  aac('m4a', 'aac', 'mp4', ['-profile:a', 'aac_low', '-b:a', '192k']),
  flac('flac', 'flac', 'flac'),
  ogg('ogg', 'libvorbis', 'ogg', ['-q:a', '5']),
  opus('opus', 'libopus', 'ogg', ['-b:a', '96k']);

  const AudioFormat(
    this.extension,
    this.encoder,
    this.muxer, [
    this.options = const [],
  ]);

  final String extension;
  final String encoder;
  final String muxer;
  final List<String> options;

  static const standard = [mp3, wav, aac, flac];
}

typedef AudioInfo = ({
  String codec,
  String container,
  int channels,
  int sampleRate,
  Duration duration,
});

class AudioRange {
  const AudioRange(this.start, this.end);

  final Duration start;
  final Duration end;

  ({int start, int end}) samples(AudioInfo source) {
    final first = _sample(start, source.sampleRate);
    final last = _sample(end, source.sampleRate);
    if (start.isNegative || end > source.duration || first >= last) {
      throw const FormatException(
        'El intervalo está fuera de la pista o es demasiado corto.',
      );
    }
    return (start: first, end: last);
  }

  int _sample(Duration time, int sampleRate) =>
      (time.inMicroseconds * sampleRate +
          Duration.microsecondsPerSecond ~/ 2) ~/
      Duration.microsecondsPerSecond;
}

abstract interface class AudioCommands {
  Future<String> probe(List<String> arguments);

  Future<String> execute(
    List<String> arguments, {
    ExportCancellation? cancellation,
    void Function(Duration)? onPosition,
  });
}

class ExportCancellation {
  bool _requested = false;
  Future<void> Function()? _cancelSession;

  bool get requested => _requested;

  Future<void> cancel() async {
    if (_requested) return;
    _requested = true;
    await _cancelSession?.call();
  }

  Future<void> attach(Future<void> Function() cancelSession) async {
    _cancelSession = cancelSession;
    if (_requested) await cancelSession();
  }

  void detach() => _cancelSession = null;

  void check() {
    if (_requested) throw const AudioCancelled();
  }
}

class AudioCancelled implements Exception {
  const AudioCancelled();
}

abstract interface class AudioPreview {
  Stream<Duration> get positions;
  Future<void> load(File file);
  Future<void> select(AudioRange range);
  Future<void> setLoop(bool enabled);
  Future<void> play();
  Future<void> pause();
  Future<void> close();
}
