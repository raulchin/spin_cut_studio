import 'dart:io';
import 'dart:isolate';
import 'dart:math' as math;
import 'dart:typed_data';

import '../audio_engine.dart';
import 'waveform_cache.dart';

Future<int> buildPeakFiles(
  String segments,
  String cache,
  int channels,
  SendPort progress,
) => Isolate.run(() => _consume(segments, cache, channels, progress));

Future<int> _consume(
  String segments,
  String cache,
  int channels,
  SendPort progress,
) async {
  final status = ReceivePort();
  bool? complete;
  status.listen((message) => complete = message as bool);
  progress.send(status.sendPort);
  _PeakWriter? writer;
  var index = 0;
  var frames = 0;
  try {
    writer = _PeakWriter(cache, channels);
    while (true) {
      if (complete == false) throw const AudioCancelled();
      final current = _segment(segments, index);
      final finished = complete == true;
      if (_segment(segments, index + 1).existsSync() ||
          (finished && current.existsSync())) {
        frames += writer.add(current);
        current.deleteSync();
        writer.flush();
        progress.send(frames);
        index++;
        await Future<void>.delayed(Duration.zero);
      } else if (finished) {
        writer.finish();
        return frames;
      } else {
        await Future<void>.delayed(const Duration(milliseconds: 40));
      }
    }
  } finally {
    status.close();
    writer?.close();
  }
}

File _segment(String directory, int index) =>
    File('$directory/${index.toString().padLeft(8, '0')}.pcm');

class _PeakWriter {
  _PeakWriter(String directory, this.channels) {
    try {
      for (final size in waveformLevels) {
        levels.add(_PeakLevel(File('$directory/$size.peaks'), channels));
      }
    } catch (_) {
      close();
      rethrow;
    }
  }

  final int channels;
  final levels = <_PeakLevel>[];
  int _framesInPeak = 0;

  int add(File segment) {
    final file = segment.openSync();
    final bytesPerFrame = 2 * channels;
    var frames = 0;
    try {
      // La unidad de lectura contiene marcos completos aunque el segmento no sea
      // múltiplo del tamaño de un pico.
      var pending = Uint8List(0);
      while (true) {
        final chunk = file.readSync(bytesPerFrame * 4096);
        if (chunk.isEmpty) break;
        final data = ByteData.sublistView(
          pending.isEmpty
              ? chunk
              : (BytesBuilder()
                      ..add(pending)
                      ..add(chunk))
                    .takeBytes(),
        );
        final end = data.lengthInBytes - data.lengthInBytes % bytesPerFrame;
        for (var offset = 0; offset < end; offset += bytesPerFrame) {
          _addFrame(data, offset);
          frames++;
        }
        pending = data.buffer.asUint8List(
          data.offsetInBytes + end,
          data.lengthInBytes - end,
        );
      }
      if (pending.isNotEmpty) {
        throw const FormatException('Marco PCM incompleto.');
      }
      return frames;
    } finally {
      file.closeSync();
    }
  }

  void _addFrame(ByteData pcm, int offset) {
    final level = levels.first;
    for (var channel = 0; channel < channels; channel++) {
      final value = pcm.getInt16(offset + channel * 2, Endian.little);
      level.include(channel, value, value);
    }
    if (++_framesInPeak == waveformLevels.first) {
      _framesInPeak = 0;
      _emit(0);
    }
  }

  void _emit(int index) {
    final level = levels[index];
    if (index + 1 < levels.length) {
      final next = levels[index + 1];
      for (var channel = 0; channel < channels; channel++) {
        next.include(channel, level.minimum[channel], level.maximum[channel]);
      }
      if (++next.inputs == 4) _emit(index + 1);
    }
    level.emit();
  }

  void flush() {
    for (final level in levels) {
      level.flush();
    }
  }

  void finish() {
    if (_framesInPeak != 0) _emit(0);
    for (var index = 1; index < levels.length; index++) {
      if (levels[index].inputs != 0) _emit(index);
    }
    flush();
  }

  void close() {
    for (final level in levels) {
      level.file.closeSync();
    }
  }
}

class _PeakLevel {
  _PeakLevel(File file, int channels)
    : file = file.openSync(mode: FileMode.write),
      minimum = List.filled(channels, 32767),
      maximum = List.filled(channels, -32768),
      _buffer = ByteData(channels * 4 * 256);

  final RandomAccessFile file;
  final List<int> minimum;
  final List<int> maximum;
  final ByteData _buffer;
  int inputs = 0;
  int _used = 0;

  void include(int channel, int min, int max) {
    minimum[channel] = math.min(minimum[channel], min);
    maximum[channel] = math.max(maximum[channel], max);
  }

  void emit() {
    for (var channel = 0; channel < minimum.length; channel++) {
      _buffer.setInt16(_used, minimum[channel], Endian.little);
      _buffer.setInt16(_used + 2, maximum[channel], Endian.little);
      _used += 4;
      minimum[channel] = 32767;
      maximum[channel] = -32768;
    }
    inputs = 0;
    if (_used == _buffer.lengthInBytes) flush();
  }

  void flush() {
    if (_used == 0) return;
    file.writeFromSync(_buffer.buffer.asUint8List(), 0, _used);
    _used = 0;
  }
}
