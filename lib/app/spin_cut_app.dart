import 'package:material_ui/material_ui.dart';

import '../core/l10n/generated/app_localizations.dart';
import '../core/theme/studio_theme.dart';
import '../library/application/library_importer.dart';
import '../projects/data/project_store.dart';
import 'editor_orientation.dart';
import 'studio_shell.dart';

class SpinCutApp extends StatefulWidget {
  const SpinCutApp({super.key, this.libraryImporter, this.projectStore});

  final LibraryImporter? libraryImporter;
  final ProjectStore? projectStore;

  @override
  State<SpinCutApp> createState() => _SpinCutAppState();
}

class _SpinCutAppState extends State<SpinCutApp> {
  final _orientation = EditorOrientation();

  @override
  void dispose() {
    _orientation.restore();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      onGenerateTitle: (context) => AppLocalizations.of(context).appTitle,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      debugShowCheckedModeBanner: false,
      theme: StudioTheme.dark,
      navigatorObservers: [_orientation],
      home: StudioShell(
        libraryImporter: widget.libraryImporter,
        projectStore: widget.projectStore,
      ),
    );
  }
}
