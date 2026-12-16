import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../audio_engine/audio_engine.dart';
import '../../audio_engine/encoding_options.dart';
import '../../core/l10n/generated/app_localizations.dart';
import '../../core/theme/studio_theme.dart';

class ExportFormatChoices extends StatelessWidget {
  const ExportFormatChoices({
    super.key,
    required this.available,
    required this.selected,
    required this.onChanged,
  });

  final List<AudioFormat> available;
  final AudioFormat selected;
  final ValueChanged<AudioFormat>? onChanged;

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: StudioLayout.small,
      children: [
        Semantics(
          header: true,
          child: Text(strings.exportFormat, style: theme.textTheme.titleMedium),
        ),
        Text(
          strings.exportFormatHelp,
          style: TextStyle(color: theme.colorScheme.onSurfaceVariant),
        ),
        LayoutBuilder(builder: _grid),
      ],
    );
  }

  Widget _grid(BuildContext context, BoxConstraints constraints) {
    const gap = StudioLayout.small;
    final minWidth = MediaQuery.textScalerOf(context).scale(76);
    final columns = ((constraints.maxWidth + gap) / (minWidth + gap))
        .floor()
        .clamp(1, 4);
    final width = (constraints.maxWidth - (columns - 1) * gap) / columns;
    return Wrap(
      spacing: gap,
      runSpacing: gap,
      children: [
        for (final format in available)
          SizedBox(width: width, child: _tile(context, format)),
      ],
    );
  }

  Widget _tile(BuildContext context, AudioFormat format) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final active = format == selected;
    final change = onChanged;
    return Semantics(
      selected: active,
      inMutuallyExclusiveGroup: true,
      child: OutlinedButton(
        onPressed: change == null
            ? null
            : () {
                if (!active) change(format);
              },
        style: OutlinedButton.styleFrom(
          foregroundColor: active ? colors.primary : colors.onSurface,
          backgroundColor: active
              ? colors.primary.withValues(alpha: .13)
              : colors.surfaceContainer,
          disabledBackgroundColor: colors.surfaceContainer,
          minimumSize: Size(
            0,
            math.max(72, MediaQuery.textScalerOf(context).scale(36) + 40),
          ),
          padding: const EdgeInsets.all(StudioLayout.small),
          side: BorderSide(
            color: active ? colors.primary : colors.outlineVariant,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(StudioLayout.medium),
          ),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          spacing: 4,
          children: [
            Icon(active ? Icons.check_circle_outline : _icon(format), size: 20),
            Text(format.label, textAlign: TextAlign.center),
          ],
        ),
      ),
    );
  }

  IconData _icon(AudioFormat format) => switch (format) {
    AudioFormat.mp3 => Icons.equalizer,
    AudioFormat.wav => Icons.graphic_eq,
    AudioFormat.aac => Icons.spatial_audio_off_outlined,
    AudioFormat.flac => Icons.layers_outlined,
    AudioFormat.ogg => Icons.audio_file_outlined,
    AudioFormat.opus => Icons.multitrack_audio,
  };
}
