import 'package:material_ui/material_ui.dart';

import '../../core/l10n/generated/app_localizations.dart';
import '../../core/theme/studio_theme.dart';
import '../../library/domain/imported_track.dart';
import 'editor_time.dart';

typedef EditorPanelBuilder = Widget Function(bool compact);

class EditorWorkspace extends StatelessWidget {
  const EditorWorkspace({
    super.key,
    required this.header,
    required this.waveform,
    required this.controls,
    this.toolbar,
  });

  final Widget header;
  final EditorPanelBuilder waveform;
  final EditorPanelBuilder controls;
  final Widget? toolbar;

  @override
  Widget build(BuildContext context) => Scaffold(
    body: SafeArea(
      child: Column(
        children: [
          header,
          Expanded(child: LayoutBuilder(builder: _body)),
          ?toolbar,
        ],
      ),
    ),
  );

  Widget _body(BuildContext context, BoxConstraints size) {
    const controlSpace = 76.0;
    final compact =
        size.maxWidth >= 560 &&
        size.maxWidth > size.maxHeight &&
        size.maxHeight >= 200 &&
        MediaQuery.textScalerOf(context).scale(14) <= 17.5;
    return SingleChildScrollView(
      key: const PageStorageKey('editor-workspace'),
      padding: const EdgeInsets.symmetric(horizontal: StudioLayout.small),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: StudioLayout.small,
        children: [
          SizedBox(
            height: compact ? size.maxHeight - controlSpace : null,
            child: waveform(compact),
          ),
          controls(compact),
        ],
      ),
    );
  }
}

class EditorTrackHeader extends StatelessWidget {
  const EditorTrackHeader({
    super.key,
    required this.track,
    required this.saving,
    required this.previewing,
    this.undo,
    this.redo,
    this.save,
    this.export,
  });

  final ImportedTrack track;
  final bool saving;
  final bool previewing;
  final VoidCallback? undo;
  final VoidCallback? redo;
  final VoidCallback? save;
  final VoidCallback? export;

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    return LayoutBuilder(
      builder: (context, size) => Row(
        children: [
          const BackButton(),
          Expanded(child: _identity(context, strings)),
          ..._actions(strings, narrow: size.maxWidth < 320),
          IconButton(
            tooltip: strings.exportSelection,
            onPressed: export,
            icon: const Icon(Icons.file_upload_outlined),
          ),
        ],
      ),
    );
  }

  List<Widget> _actions(AppLocalizations strings, {required bool narrow}) {
    final actions = [
      (label: strings.editUndo, icon: Icons.undo, run: undo),
      (label: strings.editRedo, icon: Icons.redo, run: redo),
      (
        label: saving ? strings.projectSaving : strings.projectSave,
        icon: Icons.save_outlined,
        run: save,
      ),
    ];
    return narrow
        ? [
            PopupMenuButton<VoidCallback>(
              tooltip: strings.editorMenu,
              onSelected: (action) => action(),
              itemBuilder: (_) => [
                for (final action in actions)
                  PopupMenuItem(
                    value: action.run,
                    enabled: action.run != null,
                    child: Text(action.label),
                  ),
              ],
            ),
          ]
        : [
            for (final action in actions)
              IconButton(
                tooltip: action.label,
                onPressed: action.run,
                icon: Icon(action.icon),
              ),
          ];
  }

  Widget _identity(BuildContext context, AppLocalizations strings) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Tooltip(
          message: track.name,
          excludeFromSemantics: true,
          child: Text(
            track.name,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: theme.textTheme.titleSmall,
          ),
        ),
        Semantics(
          liveRegion: previewing || saving,
          child: Text(
            [
              editorTime(track.playbackDuration, precise: false),
              if (saving)
                strings.projectSaving
              else if (previewing)
                strings.editorPreviewShort,
            ].join(' · '),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontFamily: StudioTheme.timeFontFamily),
          ),
        ),
      ],
    );
  }
}
