import 'package:material_ui/material_ui.dart';

import '../core/l10n/generated/app_localizations.dart';
import '../core/theme/studio_theme.dart';
import '../editor/presentation/editor_page.dart';
import '../export/presentation/export_page.dart';
import '../library/presentation/library_page.dart';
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
  const StudioShell({super.key});

  @override
  State<StudioShell> createState() => _StudioShellState();
}

class _StudioShellState extends State<StudioShell> {
  _Section _section = _Section.library;

  void _select(int index) => setState(() => _section = _Section.values[index]);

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

  Widget _page(AppLocalizations strings) => switch (_section) {
    _Section.library => LibraryPage(
      openEditor: () => _openWorkspace(strings.editorTitle, const EditorPage()),
      openExport: () => _openWorkspace(strings.exportTitle, const ExportPage()),
    ),
    _Section.projects => const ProjectsPage(),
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
