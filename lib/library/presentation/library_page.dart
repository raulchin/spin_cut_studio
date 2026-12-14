import 'package:material_ui/material_ui.dart';

import '../../core/l10n/generated/app_localizations.dart';
import '../../core/theme/studio_theme.dart';
import '../../core/widgets/studio_page.dart';

class LibraryPage extends StatelessWidget {
  const LibraryPage({
    super.key,
    required this.openEditor,
    required this.openExport,
  });

  final VoidCallback openEditor;
  final VoidCallback openExport;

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
        StudioPanel(
          icon: Icons.audio_file_outlined,
          title: strings.importTitle,
          description: strings.importDescription,
        ),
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
}
