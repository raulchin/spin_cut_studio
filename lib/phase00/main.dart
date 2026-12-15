import 'dart:async';
import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path_provider/path_provider.dart';

import 'audio_engine.dart';
import 'ffmpeg_audio.dart';
import 'just_audio_preview.dart';
import 'waveform.dart';
import 'waveform_view.dart';

void main() => runApp(const Phase00App());

class Phase00App extends StatelessWidget {
  const Phase00App({super.key});

  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'SpinCut Studio · Fase 00',
    theme: ThemeData.dark(useMaterial3: true),
    home: const _AudioLab(),
  );
}

typedef _Imported = ({
  Directory directory,
  File file,
  String name,
  AudioInfo info,
  Waveform wave,
  AudioPreview preview,
});

class _AudioLab extends StatefulWidget {
  const _AudioLab();

  @override
  State<_AudioLab> createState() => _AudioLabState();
}

class _AudioLabState extends State<_AudioLab> {
  static const _engine = FfmpegAudio(KitAudioCommands());
  final _resultPreview = JustAudioPreview();
  final _start = TextEditingController(text: '1237');
  final _end = TextEditingController(text: '4863');
  Directory? _workspace;
  _Imported? _source;
  AudioRange? _selection;
  File? _result;
  Future<void>? _task;
  ExportCancellation? _cancellation;
  AudioFormat _format = AudioFormat.wav;
  bool _loop = false;
  double? _progress;
  String _status = 'Importa un documento disponible sin conexión.';

  void _run(String status, Future<void> Function() action) {
    if (_task != null) return;
    setState(() {
      _status = status;
      _task = _perform(action);
    });
  }

  Future<void> _perform(Future<void> Function() action) async {
    try {
      await action();
    } on AudioCancelled {
      _status = 'Exportación cancelada.';
    } catch (error) {
      _status = 'Error: $error';
    } finally {
      if (mounted) {
        setState(() {
          _task = null;
          _progress = null;
          _cancellation = null;
        });
      }
    }
  }

  Future<void> _import() async {
    final selected = await FilePicker.pickFile();
    if (selected == null || !mounted) {
      _status = 'Selección cerrada.';
      return;
    }
    _workspace ??= await (await getTemporaryDirectory()).createTemp(
      'spincut-poc-',
    );
    final working = await _workspace!.createTemp('input-');
    final suffix =
        RegExp(r'\.[a-zA-Z0-9]{1,8}$').firstMatch(selected.name)?.group(0) ??
        '';
    final file = File('${working.path}/audio$suffix');
    final preview = JustAudioPreview();
    try {
      final sink = file.openWrite();
      try {
        await sink.addStream(selected.readAsByteStream());
      } finally {
        await sink.close();
      }
      final info = await _engine.inspect(file);
      final wave = await _readWave(file, working, info);
      await preview.setLoop(_loop);
      await _source?.preview.close();
      await _source?.directory.delete(recursive: true);
      _source = (
        directory: working,
        file: file,
        name: selected.name,
        info: info,
        wave: wave,
        preview: preview,
      );
      _setInitialRange(info);
      _status =
          'Importado ${selected.name}. La onda muestra hasta el primer minuto.';
    } catch (_) {
      await preview.close();
      await working.delete(recursive: true);
      rethrow;
    }
  }

  Future<Waveform> _readWave(
    File input,
    Directory working,
    AudioInfo info,
  ) async {
    final pcm = File('${working.path}/onda.pcm');
    try {
      await _engine.decodeWaveform(input, pcm, info.sampleRate);
      return await Waveform.read(pcm.path, info.sampleRate);
    } finally {
      if (await pcm.exists()) await pcm.delete();
    }
  }

  void _setInitialRange(AudioInfo info) {
    final preferredEnd = const Duration(milliseconds: 4863);
    final end = info.duration >= preferredEnd ? preferredEnd : info.duration;
    final start = info.duration >= preferredEnd
        ? const Duration(milliseconds: 1237)
        : Duration.zero;
    if (!mounted) return;
    _start.text = '${start.inMilliseconds}';
    _end.text = '${end.inMilliseconds}';
    _selection = AudioRange(start, end);
  }

  AudioRange _range() {
    final first = int.tryParse(_start.text);
    final last = int.tryParse(_end.text);
    if (first == null ||
        last == null ||
        first < 0 ||
        last <= first ||
        last > _source!.info.duration.inMilliseconds) {
      throw const FormatException(
        'Introduce un intervalo válido en milisegundos.',
      );
    }
    return AudioRange(
      Duration(milliseconds: first),
      Duration(milliseconds: last),
    );
  }

  Future<void> _listenSelection() async {
    final source = _source!;
    final range = _range();
    range.samples(source.info);
    await _resultPreview.pause();
    var converted = false;
    try {
      await source.preview.load(source.file);
      await source.preview.select(range);
    } catch (_) {
      final wav = await _engine.export(
        input: source.file,
        source: source.info,
        range: range,
        format: AudioFormat.wav,
        workspace: source.directory,
      );
      await source.preview.load(wav);
      converted = true;
    }
    _selection = range;
    _play(source.preview);
    _status =
        'Escuchando ${range.start.inMilliseconds}–${range.end.inMilliseconds} ms'
        '${converted ? ' mediante un WAV temporal' : ''}.';
  }

  void _play(AudioPreview preview) {
    unawaited(
      preview.play().onError((error, _) {
        if (mounted) setState(() => _status = 'Error de reproducción: $error');
      }),
    );
  }

  Future<void> _export() async {
    final source = _source!;
    final range = _range();
    range.samples(source.info);
    final cancellation = ExportCancellation();
    setState(() {
      _selection = range;
      _cancellation = cancellation;
    });
    final duration = (range.end - range.start).inMicroseconds;
    final file = await _engine.export(
      input: source.file,
      source: source.info,
      range: range,
      format: _format,
      workspace: _workspace!,
      cancellation: cancellation,
      onPosition: (value) {
        if (mounted) {
          setState(
            () => _progress = (value.inMicroseconds / duration).clamp(0, 1),
          );
        }
      },
    );
    _result = file;
    _status = 'Exportado y decodificado: ${file.path}';
  }

  Future<void> _listenResult() async {
    await _source?.preview.pause();
    await _resultPreview.load(_result!);
    _play(_resultPreview);
    _status = 'Reproduciendo ${_result!.uri.pathSegments.last}.';
  }

  @override
  Widget build(BuildContext context) {
    final source = _source;
    final idle = _task == null;
    return Scaffold(
      appBar: AppBar(title: const Text('SpinCut Studio · Prueba de audio')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          FilledButton(
            onPressed: idle ? () => _run('Importando…', _import) : null,
            child: const Text('Importar audio'),
          ),
          if (source != null) ...[
            Text(
              '${source.name} · ${source.info.container.split(',').first} / '
              '${source.info.codec} · ${source.info.sampleRate} Hz · '
              '${source.info.channels} canales · ${source.info.duration.inMilliseconds} ms',
            ),
            WaveformView(
              key: ValueKey(source.file.path),
              wave: source.wave,
              range: _selection!,
            ),
            Row(
              children: [
                _timeField(_start, 'Inicio (ms)'),
                _timeField(_end, 'Fin (ms)'),
              ],
            ),
            SwitchListTile(
              title: const Text('Repetir intervalo'),
              value: _loop,
              onChanged: idle
                  ? (value) => _run('Cambiando repetición…', () async {
                      await source.preview.setLoop(value);
                      _loop = value;
                      _status = value
                          ? 'Repetición activada.'
                          : 'Repetición desactivada.';
                    })
                  : null,
            ),
            Wrap(
              spacing: 12,
              children: [
                OutlinedButton(
                  onPressed: idle
                      ? () => _run('Preparando intervalo…', _listenSelection)
                      : null,
                  child: const Text('Escuchar intervalo'),
                ),
                OutlinedButton(
                  onPressed: idle
                      ? () => _run('Pausando…', () async {
                          await source.preview.pause();
                          await _resultPreview.pause();
                          _status = 'Reproducción en pausa.';
                        })
                      : null,
                  child: const Text('Pausa'),
                ),
              ],
            ),
            DropdownButton<AudioFormat>(
              value: _format,
              items: [
                for (final format in AudioFormat.standard)
                  DropdownMenuItem(
                    value: format,
                    child: Text(format.extension.toUpperCase()),
                  ),
              ],
              onChanged: idle
                  ? (format) => setState(() => _format = format!)
                  : null,
            ),
            FilledButton(
              onPressed: idle
                  ? () => _run('Procesando exportación…', _export)
                  : null,
              child: const Text('Exportar recorte'),
            ),
          ],
          if (_cancellation case final cancellation?) ...[
            LinearProgressIndicator(value: _progress),
            OutlinedButton(
              onPressed: () => unawaited(_cancel(cancellation)),
              child: const Text('Cancelar exportación'),
            ),
          ],
          if (_result != null)
            OutlinedButton(
              onPressed: idle
                  ? () => _run('Abriendo resultado…', _listenResult)
                  : null,
              child: const Text('Reabrir resultado'),
            ),
          SelectableText(_status),
        ],
      ),
    );
  }

  Widget _timeField(TextEditingController controller, String label) => Expanded(
    child: TextField(
      controller: controller,
      keyboardType: TextInputType.number,
      decoration: InputDecoration(labelText: label),
    ),
  );

  Future<void> _cancel(ExportCancellation cancellation) async {
    try {
      await cancellation.cancel();
    } catch (error) {
      if (mounted) {
        setState(() => _status = 'Error al solicitar cancelación: $error');
      }
    }
  }

  @override
  void dispose() {
    unawaited(_cleanUp());
    _start.dispose();
    _end.dispose();
    super.dispose();
  }

  Future<void> _cleanUp() async {
    await _cancellation?.cancel();
    await _task;
    await _source?.preview.close();
    await _resultPreview.close();
    await _workspace?.delete(recursive: true);
  }
}
