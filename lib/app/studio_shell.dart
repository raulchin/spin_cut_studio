import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../audio_engine/audio_engine.dart';
import '../core/l10n/generated/app_localizations.dart';
import '../core/theme/studio_theme.dart';
import '../editor/presentation/editor_page.dart';
import '../export/presentation/export_page.dart';
import '../library/application/library_controller.dart';
import '../library/application/library_importer.dart';
import '../library/data/local_library_importer.dart';
import '../library/domain/imported_track.dart';
import '../library/presentation/library_page.dart';
import '../projects/application/projects_controller.dart';
import '../projects/data/project_store.dart';
import '../projects/domain/saved_project.dart';
import '../projects/presentation/projects_page.dart';
import '../settings/presentation/settings_page.dart';

enum _Section {
  library(Icons.library_music_outlined, Icons.library_music),
  projects(Icons.folder_outlined, Icons.folder),
  settings(Icons.settings_outlined, Icons.settings);

  const _Section(this.icon, this.selectedIcon);

  final IconData icon;
  final IconData selectedIcon;

  String label(AppLocalizations strings) => switch (this) {
    library => strings.libraryLabel,
    projects => strings.projectsLabel,
    settings => strings.settingsLabel,
  };
}

class StudioShell extends StatefulWidget {
  const StudioShell({super.key, this.libraryImporter, this.projectStore});

  final LibraryImporter? libraryImporter;
  final ProjectStore? projectStore;

  @override
  State<StudioShell> createState() => _StudioShellState();
}

class _StudioShellState extends State<StudioShell> {
  _Section _section = _Section.library;
  late final _importer =
      widget.libraryImporter ?? LocalLibraryImporter.mobile();
  late final _library = LibraryController(_importer);
  late final _projects = ProjectsController(
    store: widget.projectStore ?? const ProjectStore(),
    library: _library,
    restoreTrack:
        (_importer is LocalLibraryImporter
                ? _importer
                : LocalLibraryImporter.mobile())
            .restoreTrack,
  );

  @override
  void dispose() {
    _projects.dispose();
    _library.dispose();
    super.dispose();
  }

  void _select(int index) {
    setState(() => _section = _Section.values[index]);
    if (_section == _Section.projects) unawaited(_projects.refresh());
  }

  void _openWorkspace(String title, Widget page) {
    Navigator.of(context).push<void>(
      MaterialPageRoute(
        builder: (context) => Scaffold(
          appBar: AppBar(title: Text(title)),
          body: page,
        ),
      ),
    );
  }

  void _openExport(
    AppLocalizations strings,
    ImportedTrack? track, [
    AudioRange? range,
  ]) => _openWorkspace(
    strings.exportTitle,
    ExportPage(track: track, range: range),
  );

  void _openEditor(AppLocalizations strings) => _openWorkspace(
    strings.editorTitle,
    EditorPage(
      library: _library,
      openExport: (track, range) => _openExport(strings, track, range),
      savedSelection: _projects.selectionFor,
      saveProject: _saveProject,
    ),
  );

  Future<void> _saveProject(ImportedTrack track, AudioRange range) async {
    final saved = await _projects.save(track, range);
    if (!mounted) return;
    final strings = AppLocalizations.of(context);
    final failure = _projects.failure ?? ProjectFailure.save;
    final message = saved
        ? strings.projectSaved
        : projectFailureText(strings, failure);
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _openProject(SavedProject project) async {
    final opened = await _projects.open(project);
    if (mounted && opened && _section == _Section.projects) {
      _openEditor(AppLocalizations.of(context));
    }
  }

  Widget _page(AppLocalizations strings) => switch (_section) {
    _Section.library => LibraryPage(
      controller: _library,
      openEditor: () => _openEditor(strings),
      openExport: () => _openExport(strings, _library.track),
    ),
    _Section.projects => ProjectsPage(
      controller: _projects,
      openProject: _openProject,
    ),
    _Section.settings => const SettingsPage(),
  };

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    final wide =
        MediaQuery.sizeOf(context).width >= StudioLayout.wideNavigation;
    final page = _page(strings);
    return Scaffold(
      appBar: AppBar(
        title: Text(strings.appTitle),
        leading: ExcludeSemantics(
          child: Icon(
            Icons.graphic_eq,
            color: Theme.of(context).colorScheme.primary,
          ),
        ),
      ),
      body: wide
          ? SafeArea(
              top: false,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _rail(strings),
                  const VerticalDivider(width: 1),
                  Expanded(child: page),
                ],
              ),
            )
          : page,
      bottomNavigationBar: wide ? null : _bar(strings),
    );
  }

  Widget _bar(AppLocalizations strings) => Semantics(
    label: strings.primaryNavigationLabel,
    child: NavigationBar(
      selectedIndex: _section.index,
      onDestinationSelected: _select,
      destinations: [
        for (final section in _Section.values)
          NavigationDestination(
            icon: Icon(section.icon),
            selectedIcon: Icon(section.selectedIcon),
            label: section.label(strings),
          ),
      ],
    ),
  );

  Widget _rail(AppLocalizations strings) => Semantics(
    label: strings.primaryNavigationLabel,
    child: NavigationRail(
      selectedIndex: _section.index,
      onDestinationSelected: _select,
      labelType: NavigationRailLabelType.all,
      scrollable: true,
      destinations: [
        for (final section in _Section.values)
          NavigationRailDestination(
            icon: Icon(section.icon),
            selectedIcon: Icon(section.selectedIcon),
            label: Text(section.label(strings)),
          ),
      ],
    ),
  );
}
