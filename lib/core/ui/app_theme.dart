import 'package:flutter/material.dart';

/// The "Registry" palette (FD15). Every colour of the app is one of these
/// constants; the contrast of the pairs that matter is checked by
/// `test/core/ui/palette_contrast_test.dart`.
abstract final class RegistryPalette {
  // Ink (text and icons).
  static const Color ink = Color(0xFF18211F);
  static const Color inkMuted = Color(0xFF4A5653);
  static const Color inkDisabled = Color(0xFF8A9491);

  // Lines.
  static const Color outline = Color(0xFF6F7B78);
  static const Color rule = Color(0xFF9AA6A2);
  static const Color hairline = Color(0xFFD3D9D6);

  // Surfaces: archival board (frame), ground, white sheet.
  static const Color board = Color(0xFFE8ECE9);
  static const Color ground = Color(0xFFF6F7F5);
  static const Color groundLow = Color(0xFFF0F2F0);
  static const Color boardHigh = Color(0xFFE0E5E2);
  static const Color boardHighest = Color(0xFFD8DEDB);
  static const Color sheet = Color(0xFFFFFFFF);
  static const Color hoverTint = Color(0xFFEAF1F1);

  // Petrol: actions, current selection and focus.
  static const Color petrol = Color(0xFF1F5662);
  static const Color onPetrol = Color(0xFFFFFFFF);
  static const Color petrolDeep = Color(0xFF163F48);
  static const Color petrolPressed = Color(0xFF10323A);
  static const Color petrolWash = Color(0xFFD6E6E8);
  static const Color onPetrolWash = Color(0xFF0E3640);
  static const Color selection = Color(0xFFC9DDE0);
  static const Color petrolLight = Color(0xFF9CCFD8);

  // Graphite: rare tonal emphasis.
  static const Color graphite = Color(0xFF3F4B4F);
  static const Color graphiteWash = Color(0xFFE2E7E6);
  static const Color onGraphiteWash = Color(0xFF1E2A2D);

  // Status.
  static const Color error = Color(0xFFA3261C);
  static const Color onError = Color(0xFFFFFFFF);
  static const Color errorWash = Color(0xFFF9E2DE);
  static const Color onErrorWash = Color(0xFF6A140D);
  static const Color success = Color(0xFF22663A);
  static const Color successWash = Color(0xFFDDEFE2);
  static const Color onSuccessWash = Color(0xFF123F22);
  static const Color warning = Color(0xFF8A5700);
  static const Color warningWash = Color(0xFFFBEBCB);
  static const Color onWarningWash = Color(0xFF5A3800);

  /// Dialog barrier: ink at 40 %.
  static const Color scrim = Color(0x6618211F);
}

/// The Registry colours that have no [ColorScheme] slot. Read them with
/// `Theme.of(context).registry`.
@immutable
class RegistryColors extends ThemeExtension<RegistryColors> {
  const RegistryColors({
    required this.success,
    required this.successContainer,
    required this.onSuccessContainer,
    required this.warning,
    required this.warningContainer,
    required this.onWarningContainer,
    required this.hoverTint,
    required this.ruleColor,
    required this.primaryHover,
    required this.primaryPressed,
    required this.selection,
    required this.inkDisabled,
    required this.mono,
    required this.secret,
  });

  /// The light palette.
  static const RegistryColors standard = RegistryColors(
    success: RegistryPalette.success,
    successContainer: RegistryPalette.successWash,
    onSuccessContainer: RegistryPalette.onSuccessWash,
    warning: RegistryPalette.warning,
    warningContainer: RegistryPalette.warningWash,
    onWarningContainer: RegistryPalette.onWarningWash,
    hoverTint: RegistryPalette.hoverTint,
    ruleColor: RegistryPalette.rule,
    primaryHover: RegistryPalette.petrolDeep,
    primaryPressed: RegistryPalette.petrolPressed,
    selection: RegistryPalette.selection,
    inkDisabled: RegistryPalette.inkDisabled,
    mono: TextStyle(
      fontFamily: monoFontFamily,
      fontSize: 13,
      fontWeight: FontWeight.w400,
      height: 20 / 13,
      letterSpacing: 0,
    ),
    secret: TextStyle(
      fontFamily: monoFontFamily,
      fontSize: 18,
      fontWeight: FontWeight.w500,
      height: 28 / 18,
      letterSpacing: 0.5,
    ),
  );

  final Color success;
  final Color successContainer;
  final Color onSuccessContainer;
  final Color warning;
  final Color warningContainer;
  final Color onWarningContainer;
  final Color hoverTint;
  final Color ruleColor;
  final Color primaryHover;
  final Color primaryPressed;
  final Color selection;
  final Color inkDisabled;

  /// Audit JSON: Atkinson Hyperlegible Mono, 13 / 20.
  final TextStyle mono;

  /// The one-time temporary password: mono, 18 / 28, medium.
  final TextStyle secret;

  @override
  RegistryColors copyWith({
    Color? success,
    Color? successContainer,
    Color? onSuccessContainer,
    Color? warning,
    Color? warningContainer,
    Color? onWarningContainer,
    Color? hoverTint,
    Color? ruleColor,
    Color? primaryHover,
    Color? primaryPressed,
    Color? selection,
    Color? inkDisabled,
    TextStyle? mono,
    TextStyle? secret,
  }) => RegistryColors(
    success: success ?? this.success,
    successContainer: successContainer ?? this.successContainer,
    onSuccessContainer: onSuccessContainer ?? this.onSuccessContainer,
    warning: warning ?? this.warning,
    warningContainer: warningContainer ?? this.warningContainer,
    onWarningContainer: onWarningContainer ?? this.onWarningContainer,
    hoverTint: hoverTint ?? this.hoverTint,
    ruleColor: ruleColor ?? this.ruleColor,
    primaryHover: primaryHover ?? this.primaryHover,
    primaryPressed: primaryPressed ?? this.primaryPressed,
    selection: selection ?? this.selection,
    inkDisabled: inkDisabled ?? this.inkDisabled,
    mono: mono ?? this.mono,
    secret: secret ?? this.secret,
  );

  @override
  RegistryColors lerp(ThemeExtension<RegistryColors>? other, double t) {
    if (other is! RegistryColors) return this;
    Color mix(Color a, Color b) => Color.lerp(a, b, t)!;
    return RegistryColors(
      success: mix(success, other.success),
      successContainer: mix(successContainer, other.successContainer),
      onSuccessContainer: mix(onSuccessContainer, other.onSuccessContainer),
      warning: mix(warning, other.warning),
      warningContainer: mix(warningContainer, other.warningContainer),
      onWarningContainer: mix(onWarningContainer, other.onWarningContainer),
      hoverTint: mix(hoverTint, other.hoverTint),
      ruleColor: mix(ruleColor, other.ruleColor),
      primaryHover: mix(primaryHover, other.primaryHover),
      primaryPressed: mix(primaryPressed, other.primaryPressed),
      selection: mix(selection, other.selection),
      inkDisabled: mix(inkDisabled, other.inkDisabled),
      mono: TextStyle.lerp(mono, other.mono, t)!,
      secret: TextStyle.lerp(secret, other.secret, t)!,
    );
  }
}

/// `Theme.of(context).registry`. Falls back to the standard palette when a
/// test builds a plain [ThemeData] without the extension.
extension RegistryTheme on ThemeData {
  RegistryColors get registry =>
      extension<RegistryColors>() ?? RegistryColors.standard;
}

/// The light colour scheme: every [RegistryPalette] colour mapped onto its
/// Material slot.
const ColorScheme registryLightScheme = ColorScheme(
  brightness: Brightness.light,
  primary: RegistryPalette.petrol,
  onPrimary: RegistryPalette.onPetrol,
  primaryContainer: RegistryPalette.petrolWash,
  onPrimaryContainer: RegistryPalette.onPetrolWash,
  secondary: RegistryPalette.graphite,
  onSecondary: RegistryPalette.sheet,
  secondaryContainer: RegistryPalette.graphiteWash,
  onSecondaryContainer: RegistryPalette.onGraphiteWash,
  tertiary: RegistryPalette.graphite,
  onTertiary: RegistryPalette.sheet,
  tertiaryContainer: RegistryPalette.graphiteWash,
  onTertiaryContainer: RegistryPalette.onGraphiteWash,
  error: RegistryPalette.error,
  onError: RegistryPalette.onError,
  errorContainer: RegistryPalette.errorWash,
  onErrorContainer: RegistryPalette.onErrorWash,
  surface: RegistryPalette.ground,
  onSurface: RegistryPalette.ink,
  onSurfaceVariant: RegistryPalette.inkMuted,
  surfaceContainerLowest: RegistryPalette.sheet,
  surfaceContainerLow: RegistryPalette.groundLow,
  surfaceContainer: RegistryPalette.board,
  surfaceContainerHigh: RegistryPalette.boardHigh,
  surfaceContainerHighest: RegistryPalette.boardHighest,
  outline: RegistryPalette.outline,
  outlineVariant: RegistryPalette.hairline,
  shadow: RegistryPalette.ink,
  scrim: RegistryPalette.ink,
  inverseSurface: RegistryPalette.ink,
  onInverseSurface: RegistryPalette.sheet,
  inversePrimary: RegistryPalette.petrolLight,
  surfaceTint: RegistryPalette.petrol,
);

/// The bundled UI font family (FD9). It must be declared in `pubspec.yaml`:
/// a family that is not bundled makes CanvasKit download it from
/// fonts.gstatic.com, and the CSP blocks that.
const String appFontFamily = 'AtkinsonHyperlegibleNext';

/// The bundled monospace family, for code and secrets only (FD9). CanvasKit
/// has no generic `monospace` family, so it must be bundled.
const String monoFontFamily = 'AtkinsonHyperlegibleMono';

/// The fixed type scale (FD15): Material 3 sizes, weights 400 and 600,
/// tracking close to zero. Colours come from the colour scheme.
final TextTheme registryTextTheme = TextTheme(
  displaySmall: _style(32, 600, 40, -0.4),
  headlineMedium: _style(28, 600, 36, -0.3),
  headlineSmall: _style(24, 600, 32, -0.2),
  titleLarge: _style(20, 600, 28, -0.1),
  titleMedium: _style(16, 600, 24, 0),
  titleSmall: _style(14, 600, 20, 0),
  bodyLarge: _style(16, 400, 24, 0),
  bodyMedium: _style(14, 400, 20, 0),
  bodySmall: _style(12, 400, 16, 0.1),
  labelLarge: _style(14, 600, 20, 0.1),
  labelMedium: _style(12, 600, 16, 0.2),
  labelSmall: _style(11, 600, 16, 0.3),
);

TextStyle _style(double size, int weight, double lineHeight, double tracking) =>
    TextStyle(
      fontFamily: appFontFamily,
      fontSize: size,
      fontWeight: FontWeight.values[weight ~/ 100 - 1],
      height: lineHeight / size,
      letterSpacing: tracking,
    );

/// Smallest tap target (guidelines section 18).
const Size minTapTarget = Size(48, 48);

/// Corner radii (FD15). Tight corners, no pills.
const double badgeRadius = 4;
const double controlRadius = 6;
const double panelRadius = 6;
const double dialogRadius = 8;

/// A button or icon button shape: a [radius] rounded rectangle that, while
/// focused ([ring] is 1), also draws the "gap ring": a 2 px ring in
/// [ringColor], 2 px outside the control. [ring] runs from 0 to 1 so the ring
/// fades in with the button's own animation.
class GapRingBorder extends OutlinedBorder {
  const GapRingBorder({
    super.side,
    this.radius = controlRadius,
    this.ringColor = RegistryPalette.petrol,
    this.ring = 0,
  });

  static const double ringWidth = 2;
  static const double ringGap = 2;

  final double radius;
  final Color ringColor;

  /// 0 (no ring) to 1 (full ring).
  final double ring;

  RoundedRectangleBorder get _base => RoundedRectangleBorder(
    side: side,
    borderRadius: BorderRadius.circular(radius),
  );

  @override
  EdgeInsetsGeometry get dimensions => _base.dimensions;

  @override
  Path getInnerPath(Rect rect, {TextDirection? textDirection}) =>
      _base.getInnerPath(rect, textDirection: textDirection);

  @override
  Path getOuterPath(Rect rect, {TextDirection? textDirection}) =>
      _base.getOuterPath(rect, textDirection: textDirection);

  @override
  GapRingBorder copyWith({
    BorderSide? side,
    double? radius,
    Color? ringColor,
    double? ring,
  }) => GapRingBorder(
    side: side ?? this.side,
    radius: radius ?? this.radius,
    ringColor: ringColor ?? this.ringColor,
    ring: ring ?? this.ring,
  );

  @override
  ShapeBorder scale(double t) => GapRingBorder(
    side: side.scale(t),
    radius: radius * t,
    ringColor: ringColor,
    ring: ring,
  );

  @override
  ShapeBorder? lerpFrom(ShapeBorder? a, double t) {
    if (a is GapRingBorder) return _lerp(a, this, t);
    return super.lerpFrom(a, t);
  }

  @override
  ShapeBorder? lerpTo(ShapeBorder? b, double t) {
    if (b is GapRingBorder) return _lerp(this, b, t);
    return super.lerpTo(b, t);
  }

  static GapRingBorder _lerp(GapRingBorder a, GapRingBorder b, double t) =>
      GapRingBorder(
        side: BorderSide.lerp(a.side, b.side, t),
        radius: a.radius + (b.radius - a.radius) * t,
        ringColor: Color.lerp(a.ringColor, b.ringColor, t)!,
        ring: a.ring + (b.ring - a.ring) * t,
      );

  @override
  void paint(Canvas canvas, Rect rect, {TextDirection? textDirection}) {
    _base.paint(canvas, rect, textDirection: textDirection);
    if (ring <= 0) return;
    // The stroke is centred on this line, so it covers 2 px to 4 px outside.
    final centre = ringGap + ringWidth / 2;
    final ringRect = RRect.fromRectAndRadius(
      rect.inflate(centre),
      Radius.circular(radius + centre),
    );
    canvas.drawRRect(
      ringRect,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = ringWidth
        ..color = ringColor.withValues(alpha: ringColor.a * ring.clamp(0, 1)),
    );
  }

  @override
  bool operator ==(Object other) =>
      other is GapRingBorder &&
      other.side == side &&
      other.radius == radius &&
      other.ringColor == ringColor &&
      other.ring == ring;

  @override
  int get hashCode => Object.hash(side, radius, ringColor, ring);

  @override
  String toString() => 'GapRingBorder(radius: $radius, ring: $ring)';
}

/// How long a button state change takes (`quick` in FD15).
const Duration buttonAnimationDuration = Duration(milliseconds: 120);

/// The app runs in light mode only (FD14). [brightness] stays a parameter so
/// tests and a later dark mode build from the same code.
ThemeData buildTheme(Brightness brightness) {
  // Dark mode is not used (FD14). The fallback scheme keeps the parameter
  // working for tests and for a later dark theme.
  final scheme = brightness == Brightness.light
      ? registryLightScheme
      : ColorScheme.fromSeed(
          seedColor: RegistryPalette.petrol,
          brightness: Brightness.dark,
        );
  const registry = RegistryColors.standard;
  final base = ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    fontFamily: appFontFamily,
    // Metadata (bodySmall) is always muted ink.
    textTheme: registryTextTheme.copyWith(
      bodySmall: registryTextTheme.bodySmall?.copyWith(
        color: scheme.onSurfaceVariant,
      ),
    ),
    extensions: const [registry],
  );
  // ThemeData.textTheme has colours but no sizes until Theme.of adds them;
  // merge the Material 3 sizes so the styles below are complete.
  final text = Typography.englishLike2021.merge(base.textTheme);
  final ink = scheme.onSurface;
  final muted = scheme.onSurfaceVariant;
  const tabular = [FontFeature.tabularFigures()];

  RoundedRectangleBorder rounded(double radius, {BorderSide? side}) =>
      RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(radius),
        side: side ?? BorderSide.none,
      );
  final hairline = BorderSide(color: scheme.outlineVariant);
  // Panels (cards, tables) sit on the ground colour as white sheets with a
  // hairline edge, not as grey raised blocks.
  final panelShape = rounded(panelRadius, side: hairline);
  final overlayShape = rounded(controlRadius, side: hairline);

  // Buttons and icon buttons share one shape that adds the gap ring on focus.
  final gapRing = WidgetStateProperty.resolveWith<OutlinedBorder>(
    (states) => GapRingBorder(
      ringColor: scheme.primary,
      ring: states.contains(WidgetState.focused) ? 1 : 0,
    ),
  );
  WidgetStateProperty<Color?> inkOrDisabled(Color enabled) =>
      WidgetStateProperty.resolveWith(
        (states) => states.contains(WidgetState.disabled)
            ? registry.inkDisabled
            : enabled,
      );
  // Quiet buttons (outlined, text, icon) tint on hover and press.
  final tintOverlay = WidgetStateProperty.resolveWith<Color?>((states) {
    if (states.contains(WidgetState.pressed)) return scheme.primaryContainer;
    if (states.contains(WidgetState.hovered)) return registry.hoverTint;
    return Colors.transparent;
  });
  // The filled and tonal buttons share one theme, so hover and pressed are
  // a darkening overlay (about petrol deep and petrol pressed on petrol).
  final darkenOverlay = WidgetStateProperty.resolveWith<Color?>((states) {
    if (states.contains(WidgetState.pressed)) {
      return Colors.black.withValues(alpha: 0.42);
    }
    if (states.contains(WidgetState.hovered)) {
      return Colors.black.withValues(alpha: 0.27);
    }
    return Colors.transparent;
  });
  ButtonStyle buttonStyle({
    WidgetStateProperty<Color?>? foreground,
    WidgetStateProperty<Color?>? background,
    WidgetStateProperty<Color?>? overlay,
    WidgetStateProperty<BorderSide?>? side,
  }) => ButtonStyle(
    minimumSize: const WidgetStatePropertyAll(minTapTarget),
    shape: gapRing,
    animationDuration: buttonAnimationDuration,
    elevation: const WidgetStatePropertyAll(0),
    shadowColor: const WidgetStatePropertyAll(Colors.transparent),
    surfaceTintColor: const WidgetStatePropertyAll(Colors.transparent),
    foregroundColor: foreground,
    backgroundColor: background,
    overlayColor: overlay ?? tintOverlay,
    side: side,
  );

  return base.copyWith(
    visualDensity: VisualDensity.standard,
    // Web counts as a desktop platform, which would shrink the tap targets.
    materialTapTargetSize: MaterialTapTargetSize.padded,
    scaffoldBackgroundColor: scheme.surface,
    canvasColor: scheme.surfaceContainerLowest,
    hoverColor: registry.hoverTint,
    focusColor: scheme.primary.withValues(alpha: 0.24),
    appBarTheme: AppBarTheme(
      backgroundColor: scheme.surfaceContainer,
      foregroundColor: ink,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      scrolledUnderElevation: 0,
      iconTheme: IconThemeData(color: muted),
      actionsIconTheme: IconThemeData(color: muted),
      titleTextStyle: text.titleLarge?.copyWith(color: ink),
    ),
    cardTheme: CardThemeData(
      color: scheme.surfaceContainerLowest,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      shape: panelShape,
    ),
    dividerTheme: DividerThemeData(color: scheme.outlineVariant),
    inputDecorationTheme: _inputTheme(scheme, text, registry),
    dataTableTheme: DataTableThemeData(
      headingRowColor: WidgetStatePropertyAll(scheme.surfaceContainerLow),
      headingTextStyle: text.labelLarge?.copyWith(color: muted),
      dataTextStyle: text.bodyMedium?.copyWith(
        color: ink,
        fontFeatures: tabular,
      ),
      dataRowColor: WidgetStateProperty.resolveWith(
        (states) =>
            states.contains(WidgetState.hovered) ? registry.hoverTint : null,
      ),
      headingRowHeight: 48,
      dataRowMinHeight: 52,
      dataRowMaxHeight: double.infinity,
      horizontalMargin: 16,
      columnSpacing: 24,
      dividerThickness: 1,
    ),
    tabBarTheme: TabBarThemeData(
      labelStyle: text.titleSmall,
      unselectedLabelStyle: text.titleSmall,
      labelColor: scheme.primary,
      unselectedLabelColor: muted,
      indicator: UnderlineTabIndicator(
        borderSide: BorderSide(color: scheme.primary, width: 2),
      ),
      indicatorSize: TabBarIndicatorSize.tab,
      dividerColor: scheme.outlineVariant,
      overlayColor: WidgetStatePropertyAll(registry.hoverTint),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: buttonStyle(
        foreground: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.disabled)
              ? registry.inkDisabled
              : null,
        ),
        background: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.disabled)
              ? scheme.surfaceContainerHigh
              : null,
        ),
        overlay: darkenOverlay,
      ),
    ),
    elevatedButtonTheme: ElevatedButtonThemeData(
      style: buttonStyle(
        foreground: inkOrDisabled(scheme.primary),
        background: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.disabled)
              ? scheme.surfaceContainerHigh
              : scheme.surfaceContainerLowest,
        ),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: buttonStyle(
        foreground: inkOrDisabled(scheme.primary),
        side: WidgetStateProperty.resolveWith(
          (states) => BorderSide(
            color: states.contains(WidgetState.disabled)
                ? scheme.outlineVariant
                : scheme.outline,
          ),
        ),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: buttonStyle(foreground: inkOrDisabled(scheme.primary)),
    ),
    iconButtonTheme: IconButtonThemeData(
      style: buttonStyle(foreground: inkOrDisabled(muted)),
    ),
    floatingActionButtonTheme: FloatingActionButtonThemeData(
      backgroundColor: scheme.primary,
      foregroundColor: scheme.onPrimary,
      elevation: 2,
      shape: rounded(controlRadius),
    ),
    chipTheme: ChipThemeData(
      backgroundColor: scheme.surfaceContainerLowest,
      selectedColor: scheme.primaryContainer,
      checkmarkColor: scheme.onPrimaryContainer,
      labelStyle: text.labelLarge?.copyWith(color: ink),
      side: BorderSide(color: scheme.outline),
      shape: rounded(controlRadius),
    ),
    listTileTheme: ListTileThemeData(
      minTileHeight: 48,
      shape: rounded(controlRadius),
      iconColor: muted,
      textColor: ink,
      selectedColor: scheme.onPrimaryContainer,
      selectedTileColor: scheme.primaryContainer,
    ),
    navigationRailTheme: NavigationRailThemeData(
      backgroundColor: scheme.surfaceContainer,
      elevation: 0,
      minWidth: 72,
      minExtendedWidth: 220,
      useIndicator: true,
      indicatorColor: scheme.primary,
      indicatorShape: rounded(controlRadius),
      selectedIconTheme: IconThemeData(color: scheme.onPrimary),
      unselectedIconTheme: IconThemeData(color: muted),
      selectedLabelTextStyle: text.labelLarge?.copyWith(color: ink),
      unselectedLabelTextStyle: text.labelLarge?.copyWith(
        color: muted,
        fontWeight: FontWeight.w500,
      ),
    ),
    drawerTheme: DrawerThemeData(
      backgroundColor: scheme.surfaceContainer,
      surfaceTintColor: Colors.transparent,
      elevation: 4,
      shadowColor: scheme.shadow,
      scrimColor: RegistryPalette.scrim,
      shape: Border(right: hairline),
    ),
    popupMenuTheme: PopupMenuThemeData(
      color: scheme.surfaceContainerLowest,
      surfaceTintColor: Colors.transparent,
      shadowColor: scheme.shadow,
      elevation: 2,
      shape: overlayShape,
      textStyle: text.bodyMedium?.copyWith(color: ink),
    ),
    menuTheme: MenuThemeData(
      style: MenuStyle(
        backgroundColor: WidgetStatePropertyAll(scheme.surfaceContainerLowest),
        surfaceTintColor: const WidgetStatePropertyAll(Colors.transparent),
        shadowColor: WidgetStatePropertyAll(scheme.shadow),
        elevation: const WidgetStatePropertyAll(2),
        shape: WidgetStatePropertyAll(overlayShape),
      ),
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: scheme.surfaceContainerLowest,
      surfaceTintColor: Colors.transparent,
      shadowColor: scheme.shadow,
      elevation: 4,
      barrierColor: RegistryPalette.scrim,
      shape: rounded(dialogRadius, side: hairline),
      titleTextStyle: text.titleLarge?.copyWith(color: ink),
      contentTextStyle: text.bodyMedium?.copyWith(color: ink),
    ),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: scheme.inverseSurface,
      contentTextStyle: text.bodyMedium?.copyWith(
        color: scheme.onInverseSurface,
      ),
      actionTextColor: scheme.inversePrimary,
      elevation: 2,
      shape: rounded(controlRadius),
    ),
    tooltipTheme: TooltipThemeData(
      decoration: BoxDecoration(
        color: scheme.inverseSurface,
        borderRadius: BorderRadius.circular(badgeRadius),
      ),
      textStyle: text.bodySmall?.copyWith(color: scheme.onInverseSurface),
      waitDuration: const Duration(milliseconds: 500),
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
    ),
    scrollbarTheme: ScrollbarThemeData(
      thickness: const WidgetStatePropertyAll(8),
      radius: const Radius.circular(badgeRadius),
      thumbColor: WidgetStateProperty.resolveWith(
        (states) =>
            states.contains(WidgetState.hovered) ||
                states.contains(WidgetState.dragged)
            ? scheme.outline
            : registry.ruleColor,
      ),
    ),
    progressIndicatorTheme: ProgressIndicatorThemeData(
      color: scheme.primary,
      circularTrackColor: scheme.primaryContainer,
      linearTrackColor: scheme.primaryContainer,
      strokeWidth: 2.5,
    ),
    textSelectionTheme: TextSelectionThemeData(
      cursorColor: scheme.primary,
      selectionColor: registry.selection,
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

InputDecorationTheme _inputTheme(
  ColorScheme scheme,
  TextTheme text,
  RegistryColors registry,
) {
  OutlineInputBorder border(Color color, double width) => OutlineInputBorder(
    borderRadius: BorderRadius.circular(controlRadius),
    borderSide: BorderSide(color: color, width: width),
  );
  final labelColor = WidgetStateColor.resolveWith((states) {
    if (states.contains(WidgetState.error)) return scheme.error;
    if (states.contains(WidgetState.disabled)) return registry.inkDisabled;
    if (states.contains(WidgetState.focused)) return scheme.primary;
    return scheme.onSurfaceVariant;
  });
  return InputDecorationTheme(
    filled: true,
    fillColor: WidgetStateColor.resolveWith(
      (states) => states.contains(WidgetState.disabled)
          ? scheme.surfaceContainerLow
          : scheme.surfaceContainerLowest,
    ),
    border: border(scheme.outline, 1),
    enabledBorder: border(scheme.outline, 1),
    focusedBorder: border(scheme.primary, 2),
    errorBorder: border(scheme.error, 1),
    focusedErrorBorder: border(scheme.error, 2),
    disabledBorder: border(scheme.outlineVariant, 1),
    labelStyle: WidgetStateTextStyle.resolveWith(
      (states) => text.bodyLarge!.copyWith(color: labelColor.resolve(states)),
    ),
    floatingLabelStyle: WidgetStateTextStyle.resolveWith(
      (states) => text.bodyLarge!.copyWith(color: labelColor.resolve(states)),
    ),
    hintStyle: text.bodyLarge?.copyWith(color: scheme.onSurfaceVariant),
    helperStyle: text.labelMedium?.copyWith(color: scheme.onSurfaceVariant),
    errorStyle: text.labelMedium?.copyWith(color: scheme.error),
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
