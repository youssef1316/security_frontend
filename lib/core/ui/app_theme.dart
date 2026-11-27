import 'package:flutter/material.dart';

/// The one seed colour (guidelines section 19). Every other colour comes from
/// the Material 3 scheme built from it.
const Color seedColor = Color(0xFF1F4E79);

/// The bundled font family. The name must be exactly `Roboto` (FD9): the
/// CanvasKit engine downloads a family with that name from fonts.gstatic.com
/// when none is bundled, and the CSP blocks that.
const String appFontFamily = 'Roboto';

/// Smallest tap target (guidelines section 18).
const Size minTapTarget = Size(48, 48);

/// Corner radius of cards, tables and other panels.
const double panelRadius = 12;

/// The app runs in light mode only (FD14). [brightness] stays a parameter so
/// tests and a later dark mode build from the same code.
ThemeData buildTheme(Brightness brightness) {
  final scheme = ColorScheme.fromSeed(
    seedColor: seedColor,
    brightness: brightness,
  );
  final base = ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    fontFamily: appFontFamily,
  );
  // ThemeData.textTheme has colours but no sizes until Theme.of adds them;
  // merge the Material 3 sizes so the styles below are complete.
  final text = Typography.englishLike2021.merge(base.textTheme);
  // Panels (cards, tables) sit on the tinted page colour as white sheets with
  // a hairline edge, not as grey raised blocks.
  final panelShape = RoundedRectangleBorder(
    borderRadius: BorderRadius.circular(panelRadius),
    side: BorderSide(color: scheme.outlineVariant),
  );
  return base.copyWith(
    visualDensity: VisualDensity.standard,
    // Web counts as a desktop platform, which would shrink the tap targets.
    materialTapTargetSize: MaterialTapTargetSize.padded,
    scaffoldBackgroundColor: scheme.surface,
    appBarTheme: AppBarTheme(
      backgroundColor: scheme.surface,
      foregroundColor: scheme.onSurface,
      surfaceTintColor: Colors.transparent,
      scrolledUnderElevation: 0,
      titleTextStyle: text.titleLarge?.copyWith(color: scheme.onSurface),
      shape: Border(bottom: BorderSide(color: scheme.outlineVariant)),
    ),
    cardTheme: CardThemeData(
      color: scheme.surfaceContainerLowest,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      shape: panelShape,
    ),
    dividerTheme: DividerThemeData(color: scheme.outlineVariant),
    inputDecorationTheme: InputDecorationTheme(
      border: const OutlineInputBorder(),
      filled: true,
      fillColor: scheme.surfaceContainerLowest,
    ),
    dataTableTheme: DataTableThemeData(
      headingRowColor: WidgetStatePropertyAll(scheme.surfaceContainerLow),
      headingTextStyle: text.labelLarge?.copyWith(
        color: scheme.onSurfaceVariant,
        fontWeight: FontWeight.w600,
      ),
      dataTextStyle: text.bodyMedium?.copyWith(color: scheme.onSurface),
      headingRowHeight: 48,
      horizontalMargin: 16,
      columnSpacing: 24,
      dividerThickness: 1,
    ),
    tabBarTheme: TabBarThemeData(
      labelStyle: text.titleSmall,
      unselectedLabelStyle: text.titleSmall,
      unselectedLabelColor: scheme.onSurfaceVariant,
      dividerColor: scheme.outlineVariant,
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(minimumSize: minTapTarget),
    ),
    elevatedButtonTheme: ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(minimumSize: minTapTarget),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(minimumSize: minTapTarget),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(minimumSize: minTapTarget),
    ),
    iconButtonTheme: IconButtonThemeData(
      style: IconButton.styleFrom(minimumSize: minTapTarget),
    ),
    // The default focus ring (a visible outline) is kept: no focus colour or
    // overlay is switched off anywhere.
    listTileTheme: const ListTileThemeData(minTileHeight: 48),
    navigationRailTheme: NavigationRailThemeData(
      backgroundColor: scheme.surface,
      minWidth: 72,
      minExtendedWidth: 220,
      selectedLabelTextStyle: text.labelLarge?.copyWith(
        color: scheme.onSurface,
        fontWeight: FontWeight.w600,
      ),
      unselectedLabelTextStyle: text.labelLarge?.copyWith(
        color: scheme.onSurfaceVariant,
      ),
    ),
    drawerTheme: DrawerThemeData(
      backgroundColor: scheme.surfaceContainerLowest,
    ),
    popupMenuTheme: PopupMenuThemeData(
      color: scheme.surfaceContainerLowest,
      surfaceTintColor: Colors.transparent,
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: scheme.surfaceContainerLowest,
      surfaceTintColor: Colors.transparent,
    ),
    textSelectionTheme: TextSelectionThemeData(
      cursorColor: scheme.primary,
      selectionColor: scheme.primary.withValues(alpha: 0.24),
      selectionHandleColor: scheme.primary,
    ),
    // Every page builds its own frame (app bar and menu), so a page
    // animation moves the whole screen on each menu tap. Pages switch
    // instantly instead.
    pageTransitionsTheme: PageTransitionsTheme(
      builders: {
        for (final platform in TargetPlatform.values)
          platform: const _NoPageTransition(),
      },
    ),
  );
}

class _NoPageTransition extends PageTransitionsBuilder {
  const _NoPageTransition();

  @override
  Widget buildTransitions<T>(
    PageRoute<T> route,
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) => child;
}
