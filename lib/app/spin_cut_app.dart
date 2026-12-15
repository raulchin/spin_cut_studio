import 'package:material_ui/material_ui.dart';

import '../core/l10n/generated/app_localizations.dart';
import '../core/theme/studio_theme.dart';
import '../library/application/library_importer.dart';
import '../projects/data/project_store.dart';
import 'studio_shell.dart';

class SpinCutApp extends StatelessWidget {
  const SpinCutApp({super.key, this.libraryImporter, this.projectStore});

  final LibraryImporter? libraryImporter;
  final ProjectStore? projectStore;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      onGenerateTitle: (context) => AppLocalizations.of(context).appTitle,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      debugShowCheckedModeBanner: false,
      theme: StudioTheme.dark,
      home: StudioShell(
        libraryImporter: libraryImporter,
        projectStore: projectStore,
      ),
    );
  }
}
