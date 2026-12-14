import 'package:material_ui/material_ui.dart';

import '../../core/l10n/generated/app_localizations.dart';
import '../../core/widgets/studio_page.dart';

class ExportPage extends StatelessWidget {
  const ExportPage({super.key});

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    return StudioPage(
      children: [
        StudioPanel(
          icon: Icons.file_upload_outlined,
          title: strings.exportEmptyTitle,
          description: strings.exportEmptyDescription,
        ),
      ],
    );
  }
}
