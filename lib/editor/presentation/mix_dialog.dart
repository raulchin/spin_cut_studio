import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../audio_engine/advanced_audio.dart';
import '../../core/l10n/generated/app_localizations.dart';
import '../../library/application/library_importer.dart';
import '../../library/domain/imported_track.dart';

class MixTrack {
  MixTrack(this.track);

  final ImportedTrack track;
  int offsetMs = 0;
  int level = 100;
  bool validOffset = true;
  bool _parked = false;

  MixLayer get layer => (
    source: track.source!,
    info: track.info,
    offset: Duration(milliseconds: offsetMs),
    gain: level / 100,
  );

  Future<void> parkPlayer() async {
    await track.player.close();
    _parked = true;
  }

  Future<void> release() async {
    if (_parked) {
      if (await track.directory.exists()) {
        await track.directory.delete(recursive: true);
      }
    } else {
      await track.close();
    }
  }
}

class MixDialog extends StatefulWidget {
  const MixDialog({super.key, required this.baseName, required this.pickTrack});

  final String baseName;
  final Future<ImportedTrack?> Function() pickTrack;

  @override
  State<MixDialog> createState() => _MixDialogState();
}

class _MixDialogState extends State<MixDialog> {
  final _tracks = <MixTrack>[];
  bool _loading = false;
  bool _failed = false;
  bool _noSpace = false;
  bool _transferred = false;

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    final ready =
        !_loading &&
        _tracks.isNotEmpty &&
        _tracks.every((track) => track.validOffset);
    return PopScope(
      canPop: !_loading,
      child: AlertDialog(
        scrollable: true,
        title: Text(strings.editMix),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(widget.baseName),
            Text(strings.mixDescription),
            for (final item in _tracks) _row(strings, item),
            if (_loading) const LinearProgressIndicator(),
            if (_failed)
              Text(
                _noSpace ? strings.projectSpaceError : strings.importReadError,
              ),
            TextButton.icon(
              onPressed: _loading || _tracks.length >= 7 ? null : _pick,
              icon: const Icon(Icons.add),
              label: Text(strings.mixAddTrack),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: _loading ? null : () => Navigator.pop(context),
            child: Text(MaterialLocalizations.of(context).cancelButtonLabel),
          ),
          FilledButton(
            onPressed: ready
                ? () {
                    _transferred = true;
                    Navigator.pop(context, List.of(_tracks));
                  }
                : null,
            child: Text(strings.mixApply),
          ),
        ],
      ),
    );
  }

  Widget _row(AppLocalizations strings, MixTrack item) => Column(
    key: ObjectKey(item),
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Row(
        children: [
          Expanded(child: Text(item.track.name)),
          IconButton(
            tooltip: strings.removeAudio,
            onPressed: _loading
                ? null
                : () {
                    setState(() => _tracks.remove(item));
                    unawaited(releaseMixTracks([item]));
                  },
            icon: const Icon(Icons.close),
          ),
        ],
      ),
      TextFormField(
        initialValue: '${item.offsetMs}',
        keyboardType: TextInputType.number,
        decoration: InputDecoration(
          labelText: strings.mixOffset,
          errorText: item.validOffset ? null : strings.mixInvalidOffset,
        ),
        onChanged: (text) => setState(() {
          final value = int.tryParse(text.trim());
          item.validOffset = value != null && value >= 0 && value <= 86400000;
          if (item.validOffset) item.offsetMs = value!;
        }),
      ),
      Text(strings.mixGain(item.level)),
      Slider(
        value: item.level.toDouble(),
        max: 100,
        onChanged: (value) => setState(() => item.level = value.round()),
      ),
      const Divider(),
    ],
  );

  Future<void> _pick() async {
    if (_loading) return;
    setState(() {
      _loading = true;
      _failed = false;
    });
    try {
      final imported = await widget.pickTrack();
      if (imported == null) return;
      final item = MixTrack(imported);
      if (!mounted || imported.source == null) {
        await releaseMixTracks([item]);
        _failed = true;
        return;
      }
      try {
        await item.parkPlayer();
      } catch (_) {
        await releaseMixTracks([item]);
        rethrow;
      }
      if (!mounted) {
        await releaseMixTracks([item]);
        return;
      }
      _tracks.add(item);
    } catch (error) {
      _failed = true;
      _noSpace = error == LibraryFailure.noSpace;
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  void dispose() {
    if (!_transferred) unawaited(releaseMixTracks(_tracks));
    super.dispose();
  }
}

Future<void> releaseMixTracks(List<MixTrack> tracks) async {
  for (final track in tracks) {
    try {
      await track.release();
    } catch (error) {
      debugPrint('No se pudo liberar una pista de mezcla: $error');
    }
  }
}
