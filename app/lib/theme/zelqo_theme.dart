// Logo colours for dark and light. Dark is the default.
import 'package:material_ui/material_ui.dart';

/// Brand palette taken from the ZelqoPay logo: navy, green, and canvas.
class ZelqoColors {
  static const canvas = Color(0xFF05070A);
  static const navy = Color(0xFF081834);
  static const navyElevated = Color(0xFF0D1B37);
  static const green = Color(0xFF04AC4C);
  static const greenBright = Color(0xFF06AE50);
  static const text = Color(0xFFFFFFFF);
  static const muted = Color(0xFFB7C0CC);
  static const danger = Color(0xFFE5484D);
  static const pending = Color(0xFFE0B14A);
  static const lightCanvas = Color(0xFFF3F6F4);
  static const lightSurface = Color(0xFFFFFFFF);
  static const lightInk = Color(0xFF081834);
  static const lightMuted = Color(0xFF5C6778);
}

/// Primary text colour for the current brightness.
Color zelqoInk(BuildContext context) {
  return Theme.of(context).brightness == Brightness.dark ? Colors.white : ZelqoColors.lightInk;
}

/// Secondary text colour for the current brightness.
Color zelqoMuted(BuildContext context) {
  return Theme.of(context).brightness == Brightness.dark ? ZelqoColors.muted : ZelqoColors.lightMuted;
}

/// Builds Material 3 theme data. Dark is the default wallet look.
ThemeData zelqoTheme({Brightness brightness = Brightness.dark}) {
  final dark = brightness == Brightness.dark;
  final ink = dark ? Colors.white : ZelqoColors.lightInk;
  final muted = dark ? ZelqoColors.muted : ZelqoColors.lightMuted;
  final surface = dark ? ZelqoColors.navy : ZelqoColors.lightSurface;
  final elevated = dark ? ZelqoColors.navyElevated : ZelqoColors.lightSurface;
  final scheme = dark
      ? const ColorScheme.dark(
          primary: ZelqoColors.green,
          onPrimary: Colors.white,
          secondary: ZelqoColors.greenBright,
          onSecondary: Colors.white,
          secondaryContainer: ZelqoColors.green,
          onSecondaryContainer: Colors.white,
          surface: ZelqoColors.navy,
          onSurface: Colors.white,
          onSurfaceVariant: ZelqoColors.muted,
          surfaceContainer: ZelqoColors.navyElevated,
          surfaceContainerHigh: ZelqoColors.navyElevated,
          error: ZelqoColors.danger,
          onError: Colors.white,
        )
      : const ColorScheme.light(
          primary: ZelqoColors.green,
          onPrimary: Colors.white,
          secondary: ZelqoColors.navy,
          onSecondary: Colors.white,
          secondaryContainer: ZelqoColors.green,
          onSecondaryContainer: Colors.white,
          surface: ZelqoColors.lightSurface,
          onSurface: ZelqoColors.lightInk,
          onSurfaceVariant: ZelqoColors.lightMuted,
          surfaceContainer: Color(0xFFEEF3F0),
          surfaceContainerHigh: Color(0xFFEEF3F0),
          error: ZelqoColors.danger,
          onError: Colors.white,
        );

  final selectedSegment = ButtonStyle(
    foregroundColor: WidgetStateProperty.resolveWith((states) {
      return states.contains(WidgetState.selected) ? Colors.white : ink;
    }),
    backgroundColor: WidgetStateProperty.resolveWith((states) {
      return states.contains(WidgetState.selected) ? ZelqoColors.green : elevated;
    }),
    iconColor: WidgetStateProperty.resolveWith((states) {
      return states.contains(WidgetState.selected) ? Colors.white : ink;
    }),
    side: WidgetStatePropertyAll(BorderSide(color: dark ? const Color(0xFF243656) : const Color(0xFFD5DED8))),
  );

  return ThemeData(
    useMaterial3: true,
    brightness: brightness,
    colorScheme: scheme,
    canvasColor: elevated,
    scaffoldBackgroundColor: dark ? ZelqoColors.canvas : ZelqoColors.lightCanvas,
    iconTheme: IconThemeData(color: ink),
    primaryIconTheme: const IconThemeData(color: Colors.white),
    textTheme: ThemeData(brightness: brightness).textTheme.apply(
          bodyColor: ink,
          displayColor: ink,
        ),
    appBarTheme: AppBarTheme(
      backgroundColor: Colors.transparent,
      foregroundColor: ink,
      elevation: 0,
      scrolledUnderElevation: 0,
      centerTitle: false,
      iconTheme: IconThemeData(color: ink),
      titleTextStyle: TextStyle(color: ink, fontSize: 20, fontWeight: FontWeight.w700),
    ),
    cardTheme: CardThemeData(
      color: elevated,
      elevation: 0,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: dark ? const Color(0xFF101C33) : const Color(0xFFEEF3F0),
      hintStyle: TextStyle(color: muted),
      labelStyle: TextStyle(color: muted),
      floatingLabelStyle: TextStyle(color: ink),
      prefixStyle: TextStyle(color: ink, fontWeight: FontWeight.w700),
      suffixIconColor: ink,
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(18), borderSide: BorderSide.none),
      enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(18), borderSide: BorderSide.none),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(18),
        borderSide: const BorderSide(color: ZelqoColors.green, width: 1.4),
      ),
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
    ),
    textSelectionTheme: TextSelectionThemeData(
      cursorColor: ZelqoColors.green,
      selectionColor: ZelqoColors.green.withValues(alpha: 0.28),
      selectionHandleColor: ZelqoColors.green,
    ),
    elevatedButtonTheme: ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(
        backgroundColor: ZelqoColors.green,
        foregroundColor: Colors.white,
        disabledBackgroundColor: ZelqoColors.green.withValues(alpha: 0.4),
        disabledForegroundColor: Colors.white70,
        minimumSize: const Size.fromHeight(54),
        textStyle: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16, color: Colors.white),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: ink,
        minimumSize: const Size.fromHeight(52),
        side: BorderSide(color: dark ? const Color(0xFF243656) : const Color(0xFFD5DED8)),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(foregroundColor: ZelqoColors.green),
    ),
    segmentedButtonTheme: SegmentedButtonThemeData(style: selectedSegment),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: surface,
      indicatorColor: ZelqoColors.green.withValues(alpha: 0.18),
      elevation: 0,
      height: 72,
      iconTheme: WidgetStateProperty.resolveWith((states) {
        return IconThemeData(color: states.contains(WidgetState.selected) ? ZelqoColors.green : muted);
      }),
      labelTextStyle: WidgetStateProperty.resolveWith((states) {
        return TextStyle(
          fontWeight: FontWeight.w600,
          fontSize: 12,
          color: states.contains(WidgetState.selected) ? ink : muted,
        );
      }),
    ),
    navigationRailTheme: NavigationRailThemeData(
      backgroundColor: surface,
      indicatorColor: ZelqoColors.green.withValues(alpha: 0.18),
      selectedIconTheme: const IconThemeData(color: ZelqoColors.green),
      unselectedIconTheme: IconThemeData(color: muted),
      selectedLabelTextStyle: TextStyle(color: ink, fontWeight: FontWeight.w700, fontSize: 12),
      unselectedLabelTextStyle: TextStyle(color: muted, fontWeight: FontWeight.w600, fontSize: 12),
    ),
    chipTheme: ChipThemeData(
      selectedColor: ZelqoColors.green,
      backgroundColor: dark ? ZelqoColors.navyElevated : const Color(0xFFEEF3F0),
      labelStyle: TextStyle(color: ink, fontWeight: FontWeight.w600),
      secondaryLabelStyle: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600),
      checkmarkColor: Colors.white,
      side: BorderSide.none,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
    ),
    listTileTheme: ListTileThemeData(
      textColor: ink,
      iconColor: ink,
      titleTextStyle: TextStyle(color: ink, fontWeight: FontWeight.w700),
      subtitleTextStyle: TextStyle(color: muted),
    ),
    dropdownMenuTheme: DropdownMenuThemeData(
      textStyle: TextStyle(color: ink),
      menuStyle: MenuStyle(
        backgroundColor: WidgetStatePropertyAll(elevated),
      ),
    ),
    popupMenuTheme: PopupMenuThemeData(
      color: elevated,
      textStyle: TextStyle(color: ink),
    ),
    snackBarTheme: const SnackBarThemeData(
      contentTextStyle: TextStyle(color: Colors.white, fontWeight: FontWeight.w600),
      actionTextColor: Colors.white,
    ),
    switchTheme: SwitchThemeData(
      thumbColor: WidgetStateProperty.resolveWith((states) {
        return states.contains(WidgetState.selected) ? Colors.white : muted;
      }),
      trackColor: WidgetStateProperty.resolveWith((states) {
        return states.contains(WidgetState.selected) ? ZelqoColors.green : (dark ? const Color(0xFF243656) : const Color(0xFFD5DED8));
      }),
    ),
    dividerColor: dark ? const Color(0xFF1C2C4A) : const Color(0xFFE2EAE5),
    progressIndicatorTheme: const ProgressIndicatorThemeData(color: ZelqoColors.green),
  );
}
