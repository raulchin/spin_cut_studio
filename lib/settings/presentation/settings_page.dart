import 'package:material_ui/material_ui.dart';

import '../../core/l10n/generated/app_localizations.dart';
import '../../core/widgets/studio_page.dart';

class SettingsPage extends StatelessWidget {
  const SettingsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    return StudioPage(
      children: [
        Semantics(
          header: true,
          child: Text(strings.settingsHeading, style: text.headlineMedium),
        ),
        Card(
          child: Column(
            children: [
              ListTile(
                leading: const Icon(Icons.language),
                title: Text(strings.languageTitle),
                subtitle: Text(strings.languageDescription),
              ),
              const Divider(height: 1),
              ListTile(
                leading: const Icon(Icons.storage_outlined),
                title: Text(strings.offlineTitle),
                subtitle: Text(strings.offlineDescription),
              ),
            ],
          ),
        ),
        Semantics(
          header: true,
          child: Text(strings.aboutHeading, style: text.titleLarge),
        ),
        Card(
          clipBehavior: Clip.antiAlias,
          child: Column(
            children: [
              ListTile(
                title: Text(strings.licensesTitle),
                subtitle: Text(strings.publisherName),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => showLicensePage(
                  context: context,
                  applicationName: strings.appTitle,
                  applicationLegalese: strings.publisherName,
                ),
              ),
              const Divider(height: 1),
              ListTile(
                title: Text(strings.privacyTitle),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => _showPrivacy(context, strings),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Future<void> _showPrivacy(BuildContext context, AppLocalizations strings) {
    return showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        scrollable: true,
        title: Text(strings.privacyTitle),
        content: Text(strings.privacyDescription),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: Text(MaterialLocalizations.of(context).closeButtonLabel),
          ),
        ],
      ),
    );
  }
}
