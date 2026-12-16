import 'package:material_ui/material_ui.dart';

abstract final class StudioLayout {
  static const double small = 8;
  static const double medium = 16;
  static const double large = 24;
  static const double extraLarge = 32;
  static const double panelRadius = 20;
  static const double primaryActionHeight = 56;
  static const double pairedActionsWidth = 520;
  static const double wideNavigation = 720;
  static const double maxPageWidth = 760;
}

abstract final class StudioTheme {
  static const timeFontFamily = 'Roboto Mono';

  static const _background = Color(0xff090e19);
  static const _panel = Color(0xff151c2c);
  static const _primary = Color(0xff00d9cf);
  static const _secondary = Color(0xff8b5cf6);
  static const _markers = Color(0xff7cfc50);
  static const _text = Color(0xfff8fafc);
  static const _outline = Color(0xff303c52);

  static const brandActionGradient = LinearGradient(
    colors: [Color(0xff006d70), Color(0xff4244ad), Color(0xff7138bf)],
  );

  static final ThemeData dark = _build();

  static ThemeData _build() {
    final colors = ColorScheme.fromSeed(
      seedColor: _primary,
      brightness: Brightness.dark,
      surface: _background,
      surfaceContainer: _panel,
      onSurface: _text,
      primary: _primary,
      onPrimary: _background,
      secondary: _secondary,
      onSecondary: _background,
      tertiary: _markers,
      onTertiary: _background,
      outlineVariant: _outline,
    );
    return ThemeData(
      useMaterial3: true,
      colorScheme: colors,
      fontFamily: 'Inter',
      scaffoldBackgroundColor: colors.surface,
      appBarTheme: AppBarThemeData(
        backgroundColor: colors.surface,
        surfaceTintColor: Colors.transparent,
      ),
      cardTheme: CardThemeData(
        color: colors.surfaceContainer,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(StudioLayout.panelRadius),
          side: BorderSide(color: colors.outlineVariant),
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        height: 68,
        backgroundColor: colors.surfaceContainer,
        indicatorColor: colors.primary.withValues(alpha: .15),
        iconTheme: WidgetStateProperty.resolveWith(
          (states) => IconThemeData(
            color: states.contains(WidgetState.selected)
                ? colors.primary
                : colors.onSurfaceVariant,
          ),
        ),
      ),
      navigationRailTheme: NavigationRailThemeData(
        backgroundColor: colors.surfaceContainer,
        indicatorColor: colors.primary.withValues(alpha: .15),
        selectedIconTheme: IconThemeData(color: colors.primary),
      ),
    );
  }
}
