import 'package:material_ui/material_ui.dart';

import '../../core/l10n/generated/app_localizations.dart';
import '../../core/widgets/studio_page.dart';

class ProjectsPage extends StatelessWidget {
  const ProjectsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    return StudioPage(
      children: [
        Semantics(
          header: true,
          child: Text(
            strings.projectsHeading,
            style: Theme.of(context).textTheme.headlineMedium,
          ),
        ),
        StudioPanel(
          icon: Icons.folder_outlined,
          title: strings.projectsEmptyTitle,
          description: strings.projectsEmptyDescription,
        ),
      ],
    );
  }
}
