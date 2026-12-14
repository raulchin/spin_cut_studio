import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:spin_cut_studio/phase00/audio_engine.dart';

const fixtureRate = 48000;
const fixtureChannels = 2;
const fixtureFrames = fixtureRate * 10;
const sampleBytes = 2;
const rangeStart = 59376;
const rangeEnd = 233424;
const sampleCount = rangeEnd - rangeStart;
const fixtureRange = AudioRange(
  Duration(milliseconds: 1237),
  Duration(milliseconds: 4863),
);

Future<void> writeFixture(File file) async {
  final sink = file.openWrite();
  try {
    sink.add(_wavHeader());
    const blockFrames = 1024;
    for (var start = 0; start < fixtureFrames; start += blockFrames) {
      final frames = math.min(blockFrames, fixtureFrames - start);
      final data = ByteData(frames * fixtureChannels * sampleBytes);
      for (var index = 0; index < frames; index++) {
        final frame = start + index;
        data.setInt16(index * 4, _signal(frame, 0), Endian.little);
        data.setInt16(index * 4 + 2, _signal(frame, 1), Endian.little);
      }
      sink.add(data.buffer.asUint8List());
    }
  } finally {
    await sink.close();
  }
}

Uint8List _wavHeader() {
  const dataBytes = fixtureFrames * fixtureChannels * sampleBytes;
  final bytes = Uint8List(44);
  final header = ByteData.sublistView(bytes);
  bytes.setAll(0, 'RIFF'.codeUnits);
  header.setUint32(4, dataBytes + 36, Endian.little);
  bytes.setAll(8, 'WAVEfmt '.codeUnits);
  header.setUint32(16, 16, Endian.little);
  header.setUint16(20, 1, Endian.little);
  header.setUint16(22, fixtureChannels, Endian.little);
  header.setUint32(24, fixtureRate, Endian.little);
  header.setUint32(
    28,
    fixtureRate * fixtureChannels * sampleBytes,
    Endian.little,
  );
  header.setUint16(32, fixtureChannels * sampleBytes, Endian.little);
  header.setUint16(34, sampleBytes * 8, Endian.little);
  bytes.setAll(36, 'data'.codeUnits);
  header.setUint32(40, dataBytes, Endian.little);
  return bytes;
}

int _signal(int frame, int channel) {
  if (frame == rangeStart - 1 || frame == rangeEnd) return 30000;
  if (frame == rangeStart || frame == rangeEnd - 1) return -30000;
  final inside = frame >= rangeStart && frame < rangeEnd;
  final frequency = inside ? [330, 550][channel] : [1200, 1450][channel];
  var signal = 4200 * math.sin(2 * math.pi * frequency * frame / fixtureRate);
  for (final center in markerFrames) {
    final offset = frame - center;
    if (offset < 0 || offset >= markerLength) continue;
    final x = offset / markerLength;
    signal +=
        16000 *
        math.sin(math.pi * x) *
        math.sin(2 * math.pi * (14 * x + 30 * x * x));
  }
  return signal.round();
}

const markerLength = 768;
const markerFrames = [rangeStart + 4096, rangeEnd - 8192];

({int lag, double correlation}) correlate(
  ByteData expected,
  ByteData actual,
  int frame,
  int tolerance,
) {
  var best = (lag: 0, correlation: -1.0);
  for (var lag = -tolerance; lag <= tolerance; lag++) {
    var dot = 0.0;
    var expectedEnergy = 0.0;
    var actualEnergy = 0.0;
    for (var index = frame; index < frame + markerLength; index++) {
      final a = expected.getInt16(index * 4, Endian.little);
      final b = actual.getInt16((index + lag) * 4, Endian.little);
      dot += a * b;
      expectedEnergy += a * a;
      actualEnergy += b * b;
    }
    final score = dot / math.sqrt(expectedEnergy * actualEnergy);
    if (score > best.correlation) best = (lag: lag, correlation: score);
  }
  return best;
}
