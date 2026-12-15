import 'dart:io';
import 'dart:typed_data';

const waveformLevels = [
  64,
  256,
  1024,
  4096,
  16384,
  65536,
  262144,
  1048576,
  4194304,
];

class WaveformCache {
  const WaveformCache({
    required this.directory,
    required this.sampleRate,
    required this.channels,
    required this.frames,
    required this.complete,
  });

  final Directory directory;
  final int sampleRate;
  final int channels;
  final int frames;
  final bool complete;

  static int levelFor(double framesPerPixel) => waveformLevels.lastWhere(
    (level) => level <= framesPerPixel,
    orElse: () => waveformLevels.first,
  );

  Future<WaveformSlice> read(double start, double end, double width) async {
    final size = levelFor((end - start) / width);
    final available = (complete ? frames + size - 1 : frames) ~/ size;
    final first = (start / size).floor().clamp(0, available);
    final last = (end / size).ceil().clamp(first, available);
    final bytesPerPeak = channels * 4;
    if (first == last) return WaveformSlice(size, first, Int16List(0));
    final file = await File('${directory.path}/$size.peaks').open();
    try {
      await file.setPosition(first * bytesPerPeak);
      final bytes = await file.read((last - first) * bytesPerPeak);
      // El formato de caché y las plataformas móviles admitidas usan little-endian.
      return WaveformSlice(size, first, Int16List.sublistView(bytes));
    } finally {
      await file.close();
    }
  }
}

class WaveformSlice {
  const WaveformSlice(this.framesPerPeak, this.firstPeak, this.values);

  final int framesPerPeak;
  final int firstPeak;
  final Int16List values;
}
