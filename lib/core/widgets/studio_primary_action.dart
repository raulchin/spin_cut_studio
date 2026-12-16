import 'package:material_ui/material_ui.dart';

import '../theme/studio_theme.dart';

class StudioPrimaryAction extends StatelessWidget {
  const StudioPrimaryAction({
    super.key,
    required this.icon,
    required this.label,
    required this.onPressed,
  });

  final IconData icon;
  final String label;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final radius = BorderRadius.circular(StudioLayout.panelRadius);
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: radius,
        gradient: onPressed == null ? null : StudioTheme.brandActionGradient,
      ),
      child: FilledButton.icon(
        onPressed: onPressed,
        icon: Icon(icon),
        label: Text(label, textAlign: TextAlign.center),
        style: FilledButton.styleFrom(
          backgroundColor: Colors.transparent,
          foregroundColor: theme.colorScheme.onSurface,
          minimumSize: const Size(0, StudioLayout.primaryActionHeight),
          shape: RoundedRectangleBorder(borderRadius: radius),
          textStyle: theme.textTheme.titleMedium,
        ),
      ),
    );
  }
}
