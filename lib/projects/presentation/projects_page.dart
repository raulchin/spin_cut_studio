import 'dart:math' as math;

import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/l10n/generated/app_localizations.dart';
import '../../core/theme/studio_theme.dart';
import '../../core/widgets/studio_page.dart';
import '../application/projects_controller.dart';
import '../domain/saved_project.dart';

class ProjectsPage extends StatelessWidget {
  const ProjectsPage({
    super.key,
    required this.controller,
    required this.openProject,
  });

  final ProjectsController controller;
  final ValueChanged<SavedProject> openProject;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: controller,
    builder: (context, _) =>
        SafeArea(top: false, child: LayoutBuilder(builder: _layout)),
  );

  Widget _layout(BuildContext context, BoxConstraints constraints) {
    final strings = AppLocalizations.of(context);
    final projects = controller.projects;
    final horizontal = math.max(
      StudioLayout.large,
      (constraints.maxWidth - StudioLayout.maxPageWidth) / 2,
    );
    return ListView.separated(
      padding: EdgeInsets.symmetric(
        horizontal: horizontal,
        vertical: StudioLayout.extraLarge,
      ),
      itemCount: projects.length + 1,
      separatorBuilder: (_, _) => const SizedBox(height: StudioLayout.small),
      itemBuilder: (context, index) => index == 0
          ? _heading(context, strings)
          : _item(context, strings, projects[index - 1]),
    );
  }

  Widget _heading(BuildContext context, AppLocalizations strings) => Column(
    spacing: StudioLayout.medium,
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Row(
        children: [
          Expanded(
            child: Semantics(
              header: true,
              child: Text(
                strings.projectsHeading,
                style: Theme.of(context).textTheme.headlineMedium,
              ),
            ),
          ),
          IconButton(
            tooltip: strings.projectRefresh,
            onPressed: controller.busy ? null : controller.refresh,
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      if (controller.busy) const LinearProgressIndicator(),
      if (controller.failure case final failure?)
        Semantics(
          liveRegion: true,
          child: Text(projectFailureText(strings, failure)),
        ),
      if (controller.unreadable > 0)
        Text(strings.projectsUnreadable(controller.unreadable)),
      if (!controller.busy &&
          controller.projects.isEmpty &&
          controller.failure == null)
        StudioPanel(
          icon: Icons.folder_outlined,
          title: strings.projectsEmptyTitle,
          description: strings.projectsEmptyDescription,
        ),
    ],
  );

  Widget _item(
    BuildContext context,
    AppLocalizations strings,
    RecentProject entry,
  ) {
    final date = DateFormat.yMMMd(
      Localizations.localeOf(context).toLanguageTag(),
    ).add_Hm().format(entry.project.recentAt.toLocal());
    return Card(
      key: ValueKey(entry.project.id),
      child: ListTile(
        leading: const Icon(Icons.audio_file_outlined),
        title: Text(entry.project.name),
        subtitle: Text(
          entry.available ? date : '$date\n${strings.projectSourceMissing}',
        ),
        onTap: controller.busy || !entry.available
            ? null
            : () => openProject(entry.project),
        trailing: IconButton(
          tooltip: strings.projectDelete,
          onPressed: controller.busy
              ? null
              : () => _delete(context, strings, entry.project),
          icon: const Icon(Icons.delete_outline),
        ),
      ),
    );
  }

  Future<void> _delete(
    BuildContext context,
    AppLocalizations strings,
    SavedProject project,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(strings.projectDelete),
        content: Text(strings.projectDeleteConfirmation(project.name)),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: Text(MaterialLocalizations.of(context).cancelButtonLabel),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: Text(strings.projectDelete),
          ),
        ],
      ),
    );
    if (confirmed == true && context.mounted) await controller.delete(project);
  }
}

String projectFailureText(AppLocalizations strings, ProjectFailure failure) =>
    switch (failure) {
      ProjectFailure.list => strings.projectsReadError,
      ProjectFailure.missing => strings.projectSourceMissing,
      ProjectFailure.open => strings.projectOpenError,
      ProjectFailure.save => strings.projectSaveError,
      ProjectFailure.delete => strings.projectDeleteError,
      ProjectFailure.noSpace => strings.projectSpaceError,
    };
