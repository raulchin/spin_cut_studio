import 'dart:io';
import 'dart:isolate';
import 'dart:math' as math;
import 'dart:typed_data';

typedef Peak = ({int min, int max});

class Waveform {
  const Waveform(this.sampleRate, this.sampleCount, this.detail, this.overview);

  static const detailSize = 64;
  static const overviewSize = detailSize * 8;
  final int sampleRate;
  final int sampleCount;
  final List<Peak> detail;
  final List<Peak> overview;

  static Future<Waveform> read(String path, int sampleRate) =>
      Isolate.run(() => _readPcm(path, sampleRate));

  static Future<Waveform> _readPcm(String path, int sampleRate) async {
    final finest = <Peak>[];
    final file = await File(path).open();
    var sampleCount = 0;
    try {
      while (true) {
        final bytes = await file.read(overviewSize * 64 * 2);
        if (bytes.isEmpty) break;
        if (bytes.length.isOdd) throw const FormatException('PCM incompleto.');
        final data = ByteData.sublistView(bytes);
        for (
          var offset = 0;
          offset < data.lengthInBytes;
          offset += detailSize * 2
        ) {
          finest.add(_peak(data, offset));
        }
        sampleCount += bytes.length ~/ 2;
      }
    } finally {
      await file.close();
    }
    if (sampleCount == 0) {
      throw const FormatException('El audio no tiene muestras.');
    }
    return Waveform(sampleRate, sampleCount, finest, _coarsen(finest));
  }

  static Peak _peak(ByteData data, int offset) {
    var min = 32767;
    var max = -32768;
    final end = math.min(data.lengthInBytes, offset + detailSize * 2);
    for (var index = offset; index < end; index += 2) {
      final sample = data.getInt16(index, Endian.little);
      min = math.min(min, sample);
      max = math.max(max, sample);
    }
    return (min: min, max: max);
  }

  static List<Peak> _coarsen(List<Peak> detail) {
    const stride = overviewSize ~/ detailSize;
    return [
      for (var start = 0; start < detail.length; start += stride)
        detail
            .skip(start)
            .take(stride)
            .reduce(
              (a, b) =>
                  (min: math.min(a.min, b.min), max: math.max(a.max, b.max)),
            ),
    ];
  }
}
