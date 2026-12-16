import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../theme/studio_theme.dart';

class StudioPage extends StatelessWidget {
  const StudioPage({super.key, required this.children, this.compact = false});

  final List<Widget> children;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final spacing = compact ? StudioLayout.medium : StudioLayout.large;
          final horizontal = math.max(
            spacing,
            (constraints.maxWidth - StudioLayout.maxPageWidth) / 2,
          );
          return SingleChildScrollView(
            padding: EdgeInsets.symmetric(
              horizontal: horizontal,
              vertical: compact ? StudioLayout.small : StudioLayout.extraLarge,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: spacing,
              children: children,
            ),
          );
        },
      ),
    );
  }
}

class StudioPanel extends StatelessWidget {
  const StudioPanel({
    super.key,
    required this.icon,
    required this.title,
    required this.description,
    this.action,
  });

  final IconData icon;
  final String title;
  final String description;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(StudioLayout.large),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            DecoratedBox(
              decoration: BoxDecoration(
                color: theme.colorScheme.primaryContainer,
                borderRadius: BorderRadius.circular(StudioLayout.small),
              ),
              child: Padding(
                padding: const EdgeInsets.all(StudioLayout.medium),
                child: Icon(icon, color: theme.colorScheme.onPrimaryContainer),
              ),
            ),
            const SizedBox(height: StudioLayout.medium),
            Text(title, style: theme.textTheme.titleLarge),
            const SizedBox(height: StudioLayout.small),
            Text(
              description,
              style: theme.textTheme.bodyLarge?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            if (action case final action?) ...[
              const SizedBox(height: StudioLayout.medium),
              action,
            ],
          ],
        ),
      ),
    );
  }
}
