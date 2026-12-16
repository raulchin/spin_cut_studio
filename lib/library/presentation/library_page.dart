import 'package:material_ui/material_ui.dart';

import '../../core/l10n/generated/app_localizations.dart';
import '../../core/theme/studio_theme.dart';
import '../../core/widgets/studio_page.dart';
import '../../core/widgets/studio_primary_action.dart';
import '../application/library_controller.dart';
import '../application/library_importer.dart';
import 'track_panel.dart';

class LibraryPage extends StatelessWidget {
  const LibraryPage({
    super.key,
    required this.controller,
    required this.openEditor,
    required this.openExport,
  });

  final VoidCallback openEditor;
  final VoidCallback openExport;
  final LibraryController controller;

  @override
  Widget build(BuildContext context) => StudioPage(
    compact: true,
    children: [
      const _LibraryHeader(),
      ListenableBuilder(listenable: controller, builder: _buildImport),
      _Workspaces(openEditor: openEditor, openExport: openExport),
    ],
  );

  Widget _buildImport(BuildContext context, Widget? child) {
    final strings = AppLocalizations.of(context);
    final track = controller.track;
    final error = switch (controller.failure) {
      LibraryFailure.picker => strings.importPickerError,
      LibraryFailure.read => strings.importReadError,
      LibraryFailure.noSpace => strings.importSpaceError,
      LibraryFailure.invalidAudio => strings.importInvalidError,
      LibraryFailure.playback => strings.playbackError,
      null => null,
    };
    return Column(
      spacing: StudioLayout.medium,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        StudioPrimaryAction(
          onPressed: controller.importing ? null : controller.importTrack,
          icon: Icons.file_upload_outlined,
          label: track == null ? strings.importAudio : strings.replaceAudio,
        ),
        if (controller.importing)
          Semantics(
            liveRegion: true,
            child: Column(
              spacing: StudioLayout.small,
              children: [
                const LinearProgressIndicator(),
                Text(strings.importWorking),
              ],
            ),
          ),
        if (error != null)
          Semantics(
            liveRegion: true,
            child: Text(
              error,
              style: TextStyle(color: Theme.of(context).colorScheme.error),
            ),
          ),
        if (track != null)
          TrackPanel(
            key: ObjectKey(track),
            track: track,
            controller: controller,
          ),
      ],
    );
  }
}

class _LibraryHeader extends StatelessWidget {
  const _LibraryHeader();

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    return Card(
      clipBehavior: Clip.antiAlias,
      child: Stack(
        children: [
          Positioned.fill(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    colors.primary.withValues(alpha: .10),
                    colors.surfaceContainer,
                    colors.secondary.withValues(alpha: .23),
                  ],
                ),
              ),
            ),
          ),
          PositionedDirectional(
            end: -StudioLayout.small,
            top: -StudioLayout.small,
            child: Icon(
              Icons.graphic_eq,
              size: 112,
              color: colors.secondary.withValues(alpha: .16),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(StudioLayout.medium),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: StudioLayout.small,
              children: [
                Semantics(
                  header: true,
                  child: Text(
                    strings.libraryHeading,
                    style: theme.textTheme.headlineSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                Text(
                  strings.libraryDescription,
                  style: theme.textTheme.bodyMedium,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Workspaces extends StatelessWidget {
  const _Workspaces({required this.openEditor, required this.openExport});

  final VoidCallback openEditor;
  final VoidCallback openExport;

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: StudioLayout.small,
      children: [
        Semantics(
          header: true,
          child: Text(
            strings.workflowHeading,
            style: Theme.of(context).textTheme.titleMedium,
          ),
        ),
        LayoutBuilder(
          builder: (context, constraints) {
            final editor = _workspace(
              context,
              Icons.graphic_eq,
              strings.editorTitle,
              strings.editorLinkDescription,
              openEditor,
            );
            final export = _workspace(
              context,
              Icons.file_upload_outlined,
              strings.exportTitle,
              strings.exportLinkDescription,
              openExport,
            );
            if (constraints.maxWidth < StudioLayout.pairedActionsWidth) {
              return Column(
                spacing: StudioLayout.small,
                children: [editor, export],
              );
            }
            return Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: StudioLayout.small,
              children: [
                Expanded(child: editor),
                Expanded(child: export),
              ],
            );
          },
        ),
      ],
    );
  }

  Widget _workspace(
    BuildContext context,
    IconData icon,
    String title,
    String description,
    VoidCallback open,
  ) => Card(
    clipBehavior: Clip.antiAlias,
    child: ListTile(
      leading: Icon(icon, color: Theme.of(context).colorScheme.primary),
      title: Text(title),
      subtitle: Text(description),
      trailing: const Icon(Icons.chevron_right),
      onTap: open,
    ),
  );
}
