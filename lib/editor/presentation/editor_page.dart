import 'package:material_ui/material_ui.dart';

import '../../core/l10n/generated/app_localizations.dart';
import '../../core/widgets/studio_page.dart';

class EditorPage extends StatelessWidget {
  const EditorPage({super.key});

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    return StudioPage(
      children: [
        StudioPanel(
          icon: Icons.graphic_eq,
          title: strings.editorEmptyTitle,
          description: strings.editorEmptyDescription,
        ),
      ],
    );
  }
}
