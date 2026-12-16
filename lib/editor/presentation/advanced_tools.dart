import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../audio_engine/advanced_audio.dart';
import '../../core/l10n/generated/app_localizations.dart';
import '../../core/theme/studio_theme.dart';
import '../application/cut_controller.dart';
import '../application/edit_history.dart';

class AdvancedTools extends StatelessWidget {
  const AdvancedTools({
    super.key,
    required this.history,
    required this.cut,
    required this.mix,
    required this.tempo,
    required this.enabled,
  });

  final EditHistory history;
  final CutController cut;
  final VoidCallback mix;
  final VoidCallback tempo;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    final colors = Theme.of(context).colorScheme;
    return Material(
      color: colors.surfaceContainer,
      child: SafeArea(
        top: false,
        minimum: const EdgeInsets.symmetric(
          horizontal: StudioLayout.small,
          vertical: 4,
        ),
        child: Semantics(
          label: strings.advancedTitle,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            spacing: StudioLayout.small,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              ..._feedback(strings),
              LayoutBuilder(
                builder: (context, constraints) =>
                    _bar(context, constraints, strings),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _bar(
    BuildContext context,
    BoxConstraints constraints,
    AppLocalizations strings,
  ) {
    const gap = 4.0;
    final tools = _tools(context, strings);
    final count = tools.length;
    final minimumWidth = math.max(
      (constraints.maxWidth - (count - 1) * gap) / count,
      StudioLayout.primaryActionHeight,
    );
    return Scrollbar(
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          spacing: gap,
          children: [
            for (final tool in tools)
              ConstrainedBox(
                constraints: BoxConstraints(minWidth: minimumWidth),
                child: tool,
              ),
          ],
        ),
      ),
    );
  }

  List<Widget> _tools(BuildContext context, AppLocalizations strings) => [
    _ToolButton(
      label: strings.editorTrimTool,
      tooltip: strings.cutListen,
      icon: Icons.content_cut,
      emphasized: true,
      onPressed: enabled ? cut.listen : null,
    ),
    _ToolButton(
      label: strings.editorSplitTool,
      tooltip: strings.editSplit,
      icon: Icons.call_split,
      onPressed: enabled && history.splits.length < 100
          ? () => history.split(cut.range, cut.maximum)
          : null,
    ),
    _ToolButton(
      label: strings.editorRemoveTool,
      tooltip: strings.editRemove,
      icon: Icons.delete_outline,
      onPressed: enabled && _canRemove ? () => _apply(AudioEdit.remove) : null,
    ),
    _ToolButton(
      label: strings.editorFadeInTool,
      tooltip: strings.editFadeIn,
      icon: Icons.signal_cellular_alt,
      onPressed: enabled ? () => _apply(AudioEdit.fadeIn) : null,
    ),
    _ToolButton(
      label: strings.editorFadeOutTool,
      tooltip: strings.editFadeOut,
      icon: Icons.trending_down,
      onPressed: enabled ? () => _apply(AudioEdit.fadeOut) : null,
    ),
    _ToolButton(
      label: strings.editorNormalizeTool,
      tooltip: strings.editNormalize,
      icon: Icons.equalizer,
      onPressed: enabled ? () => _apply(AudioEdit.normalize) : null,
    ),
    _ToolButton(
      label: strings.editorTempoTool,
      tooltip: strings.beatGridTitle,
      icon: Icons.speed,
      onPressed: history.busy ? null : tempo,
    ),
    _ToolButton(
      label: strings.editorMixTool,
      tooltip: strings.editMix,
      icon: Icons.layers_outlined,
      onPressed: enabled ? mix : null,
    ),
    _ToolButton(
      label: strings.editorMoreTool,
      tooltip: strings.editorMoreTools,
      icon: Icons.more_horiz,
      onPressed: () => _showSegments(context, strings),
    ),
  ];

  void _showSegments(BuildContext context, AppLocalizations strings) =>
      showModalBottomSheet<void>(
        context: context,
        useSafeArea: true,
        isScrollControlled: true,
        builder: (context) => SafeArea(
          top: false,
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(StudioLayout.medium),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: StudioLayout.small,
              children: [
                Text(
                  strings.editorMoreTools,
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                if (history.splits.isEmpty)
                  Text(strings.editorNoSegments)
                else
                  EditSegments(history: history, cut: cut, enabled: enabled),
              ],
            ),
          ),
        ),
      );

  bool get _canRemove =>
      cut.range.start > Duration.zero || cut.range.end < cut.maximum;

  void _apply(AudioEdit edit) => history.apply(edit, cut.range, const []);

  List<Widget> _feedback(AppLocalizations strings) => [
    if (cut.failed)
      Semantics(liveRegion: true, child: Text(strings.cutFailure)),
    if (cut.rendering) ...[
      LinearProgressIndicator(semanticsLabel: strings.cutPreparing),
      _processing(strings.cutPreparing, strings.cutCancel, cut.cancel),
    ],
    if (history.busy) ...[
      LinearProgressIndicator(semanticsLabel: strings.editProcessing),
      _processing(
        strings.editProcessing,
        strings.editCancel,
        history.canCancel ? history.cancel : null,
      ),
    ],
    if (history.failed)
      Semantics(
        liveRegion: true,
        child: Text(
          history.noSpace ? strings.projectSpaceError : strings.editError,
        ),
      ),
  ];

  Widget _processing(String label, String cancel, VoidCallback? onCancel) =>
      Wrap(
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          Text(label),
          if (onCancel != null)
            OutlinedButton(onPressed: onCancel, child: Text(cancel)),
        ],
      );
}

class _ToolButton extends StatelessWidget {
  const _ToolButton({
    required this.label,
    this.tooltip,
    required this.icon,
    this.emphasized = false,
    required this.onPressed,
  });

  final String label;
  final String? tooltip;
  final IconData icon;
  final bool emphasized;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final button = TextButton(
      onPressed: onPressed,
      style: TextButton.styleFrom(
        textStyle: theme.textTheme.labelLarge,
        foregroundColor: emphasized ? colors.primary : colors.onSurface,
        backgroundColor: emphasized
            ? colors.primary.withValues(alpha: .12)
            : colors.surface,
        disabledBackgroundColor: colors.surface.withValues(alpha: .55),
        minimumSize: const Size(0, 48),
        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 3),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
      child: Semantics(
        label: tooltip ?? label,
        excludeSemantics: true,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          spacing: 2,
          children: [
            Icon(icon, size: 20),
            Text(label, textAlign: TextAlign.center, softWrap: false),
          ],
        ),
      ),
    );
    return tooltip == null
        ? button
        : Tooltip(message: tooltip!, excludeFromSemantics: true, child: button);
  }
}

class EditSegments extends StatelessWidget {
  const EditSegments({
    super.key,
    required this.history,
    required this.cut,
    required this.enabled,
  });

  final EditHistory history;
  final CutController cut;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    final bounds = [
      Duration.zero,
      ...history.splits.where((point) => point < cut.maximum),
      cut.maximum,
    ];
    return Column(
      spacing: StudioLayout.small,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Semantics(
          header: true,
          child: Text(
            strings.editorSegments,
            style: Theme.of(context).textTheme.titleMedium,
          ),
        ),
        Wrap(
          spacing: StudioLayout.small,
          children: [
            for (var index = 0; index < bounds.length - 1; index++)
              OutlinedButton(
                onPressed: enabled
                    ? () {
                        cut.setRange(bounds[index], bounds[index + 1]);
                        Navigator.of(context).pop();
                      }
                    : null,
                child: Text(strings.editSegment(index + 1)),
              ),
          ],
        ),
      ],
    );
  }
}
