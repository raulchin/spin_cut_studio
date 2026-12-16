import 'dart:async';

import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/l10n/generated/app_localizations.dart';
import '../../core/theme/studio_theme.dart';
import '../application/export_controller.dart';

class ExportStatus extends StatelessWidget {
  const ExportStatus({super.key, required this.job});

  final ExportController job;

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    final colors = Theme.of(context).colorScheme;
    final phase = job.stage;
    final failure = _failure(strings);
    return Column(
      spacing: StudioLayout.small,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (phase != null) _progress(context, strings, phase),
        if (failure != null)
          _notice(failure, Icons.error_outline, colors.error),
        if (job.cancelled)
          _notice(
            strings.exportCancelled,
            Icons.info_outline,
            colors.onSurfaceVariant,
          ),
        if (job.result case final result?
            when phase != ExportStage.encoding &&
                phase != ExportStage.validating)
          _result(
            context,
            strings,
            result.file.uri.pathSegments.last,
            previous: job.cancelled || failure != null,
          ),
      ],
    );
  }

  String? _failure(AppLocalizations strings) => switch (job.failure) {
    ExportFailure.formats => strings.exportFormatsError,
    ExportFailure.render => strings.exportRenderError,
    ExportFailure.noSpace => strings.exportSpaceError,
    ExportFailure.save => strings.exportSaveError,
    ExportFailure.share => strings.exportShareError,
    null => null,
  };

  Widget _notice(String message, IconData icon, Color color) => Semantics(
    liveRegion: true,
    child: Card(
      child: Padding(
        padding: const EdgeInsets.all(StudioLayout.medium),
        child: Row(
          spacing: StudioLayout.small,
          children: [
            Icon(icon, color: color),
            Expanded(child: Text(message)),
          ],
        ),
      ),
    ),
  );

  Widget _progress(
    BuildContext context,
    AppLocalizations strings,
    ExportStage phase,
  ) {
    final progress = phase == ExportStage.encoding ? job.progress : null;
    final label = switch (phase) {
      ExportStage.encoding =>
        progress == null
            ? strings.exportEncoding
            : strings.exportEncodingProgress(
                NumberFormat.percentPattern(
                  Localizations.localeOf(context).toLanguageTag(),
                ).format(progress),
              ),
      ExportStage.validating => strings.exportValidating,
      ExportStage.saving => strings.exportSaving,
      ExportStage.sharing => strings.exportSharing,
    };
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(StudioLayout.medium),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: StudioLayout.small,
          children: [
            Text(label, style: Theme.of(context).textTheme.titleSmall),
            LinearProgressIndicator(value: progress, semanticsLabel: label),
            if (!job.delivering)
              Align(
                alignment: AlignmentDirectional.centerEnd,
                child: OutlinedButton(
                  onPressed: job.cancel,
                  child: Text(strings.exportCancel),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _result(
    BuildContext context,
    AppLocalizations strings,
    String name, {
    required bool previous,
  }) {
    final theme = Theme.of(context);
    final title = job.savedName != null
        ? strings.exportSaved
        : previous
        ? strings.exportPreviousResultTitle
        : strings.exportResultTitle;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(StudioLayout.medium),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: StudioLayout.small,
          children: [
            Semantics(
              liveRegion: true,
              header: true,
              child: Row(
                spacing: StudioLayout.small,
                children: [
                  Icon(
                    Icons.check_circle_outline,
                    color: theme.colorScheme.tertiary,
                  ),
                  Expanded(
                    child: Text(title, style: theme.textTheme.titleMedium),
                  ),
                ],
              ),
            ),
            Text(name, style: theme.textTheme.titleSmall),
            Text(strings.exportReady),
            Wrap(
              spacing: StudioLayout.small,
              runSpacing: StudioLayout.small,
              children: [
                FilledButton.tonalIcon(
                  onPressed: job.busy ? null : job.save,
                  icon: const Icon(Icons.save_alt),
                  label: Text(strings.exportSave),
                ),
                Builder(
                  builder: (context) => OutlinedButton.icon(
                    onPressed: job.busy ? null : () => _share(context),
                    icon: const Icon(Icons.share_outlined),
                    label: Text(strings.exportShare),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  void _share(BuildContext context) {
    final button = context.findRenderObject()! as RenderBox;
    unawaited(job.share(button.localToGlobal(Offset.zero) & button.size));
  }
}
