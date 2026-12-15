import 'package:material_ui/material_ui.dart';

import '../../core/l10n/generated/app_localizations.dart';
import '../../core/theme/studio_theme.dart';
import '../../core/widgets/studio_page.dart';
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
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    return StudioPage(
      children: [
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: StudioLayout.small,
          children: [
            Semantics(
              header: true,
              child: Text(
                strings.libraryHeading,
                style: text.headlineMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            Text(strings.libraryDescription, style: text.bodyLarge),
          ],
        ),
        ListenableBuilder(listenable: controller, builder: _buildImport),
        Semantics(
          header: true,
          child: Text(strings.workflowHeading, style: text.titleLarge),
        ),
        Card(
          clipBehavior: Clip.antiAlias,
          child: Column(
            children: [
              ListTile(
                leading: const Icon(Icons.graphic_eq),
                title: Text(strings.editorTitle),
                subtitle: Text(strings.editorLinkDescription),
                trailing: const Icon(Icons.chevron_right),
                onTap: openEditor,
              ),
              const Divider(height: 1),
              ListTile(
                leading: const Icon(Icons.file_upload_outlined),
                title: Text(strings.exportTitle),
                subtitle: Text(strings.exportLinkDescription),
                trailing: const Icon(Icons.chevron_right),
                onTap: openExport,
              ),
            ],
          ),
        ),
      ],
    );
  }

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
    final importButton = FilledButton.icon(
      onPressed: controller.importing ? null : controller.importTrack,
      icon: const Icon(Icons.add),
      label: Text(track == null ? strings.importAudio : strings.replaceAudio),
    );
    return Column(
      spacing: StudioLayout.medium,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (track == null)
          StudioPanel(
            icon: Icons.audio_file_outlined,
            title: strings.importTitle,
            description: strings.importDescription,
            action: importButton,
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
        if (track != null) ...[
          TrackPanel(
            key: ObjectKey(track),
            track: track,
            controller: controller,
          ),
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: importButton,
          ),
        ],
      ],
    );
  }
}
