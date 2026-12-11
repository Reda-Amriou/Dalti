import 'package:flutter/material.dart';

import '../data/models.dart';

/// Design tokens taken from the Dalti Figma design (navy + blue system),
/// with the light and dark palettes of the design (`:root` and `.dark`).
///
/// [AppColors.dark] is switched by the app before building the theme, so
/// every widget that reads these getters during build follows the theme.
class AppColors {
  static bool dark = false;

  static Color _c(int light, int darkValue) => Color(dark ? darkValue : light);

  static Color get brand => _c(0xFF0F172A, 0xFF4D8DFF); // primary buttons, logo
  static Color get navy => _c(0xFF142B45, 0xFF1D2B40); // ticket cards
  static Color get accent => _c(0xFF367BF5, 0xFF4D8DFF);
  static Color get accentSoft => _c(0xFFEAF1FC, 0xFF263B5C);
  static Color get bg => _c(0xFFF7F8FA, 0xFF0B1220);
  static Color get surface => _c(0xFFFFFFFF, 0xFF142033);
  static Color get text => _c(0xFF142B45, 0xFFF1F5F9);
  static Color get muted => _c(0xFF64748B, 0xFFA0AEC0);
  static Color get line => _c(0xFFE2E8F0, 0xFF2D3B50);
  static Color get success => _c(0xFF16A34A, 0xFF4ADE80);
  static Color get successSoft => _c(0xFFEDF9F1, 0xFF173A2A);
  static Color get warning => _c(0xFFC77800, 0xFFFBBF24);
  static Color get warningSoft => _c(0xFFFFF7E6, 0xFF3D321E);
  static Color get danger => _c(0xFFDC2626, 0xFFF87171);
  static Color get dangerSoft => _c(0xFFFDECEC, 0xFF3B1D22);
}

class AppRadius {
  static const sm = 10.0;
  static const md = 14.0;
  static const lg = 20.0;
}

List<BoxShadow> get shadowSm => [
      BoxShadow(
        color: (AppColors.dark ? Colors.black : AppColors.navy)
            .withValues(alpha: AppColors.dark ? 0.18 : 0.06),
        blurRadius: 12,
        offset: const Offset(0, 3),
      ),
    ];

List<BoxShadow> get shadowMd => [
      BoxShadow(
        color: (AppColors.dark ? Colors.black : AppColors.navy)
            .withValues(alpha: AppColors.dark ? 0.24 : 0.08),
        blurRadius: 32,
        offset: const Offset(0, 10),
      ),
    ];

/// Builds the theme for the current palette ([AppColors.dark]).
ThemeData buildTheme() {
  final brightness = AppColors.dark ? Brightness.dark : Brightness.light;
  final scheme = ColorScheme.fromSeed(
    seedColor: AppColors.accent,
    brightness: brightness,
    primary: AppColors.brand,
    onPrimary: Colors.white,
    secondary: AppColors.accent,
    surface: AppColors.surface,
    onSurface: AppColors.text,
    error: AppColors.danger,
  );
  return ThemeData(
    useMaterial3: true,
    brightness: brightness,
    colorScheme: scheme,
    scaffoldBackgroundColor: AppColors.bg,
    dividerColor: AppColors.line,
    appBarTheme: AppBarTheme(
      backgroundColor: AppColors.bg,
      foregroundColor: AppColors.text,
      elevation: 0,
      scrolledUnderElevation: 0,
      centerTitle: false,
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: AppColors.brand,
        foregroundColor: Colors.white,
        shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadius.sm)),
        textStyle: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: AppColors.text,
        side: BorderSide(color: AppColors.line),
        backgroundColor: AppColors.surface,
        shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadius.sm)),
        textStyle: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
      ),
    ),
    dialogTheme: DialogThemeData(backgroundColor: AppColors.surface),
    bottomSheetTheme: BottomSheetThemeData(backgroundColor: AppColors.surface),
    snackBarTheme: SnackBarThemeData(
      backgroundColor: AppColors.dark ? const Color(0xFF1D2B40) : const Color(0xFF142B45),
      contentTextStyle: const TextStyle(color: Colors.white),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        foregroundColor: AppColors.accent,
        textStyle: const TextStyle(fontWeight: FontWeight.w700),
      ),
    ),
  );
}

InputDecoration inputDeco(String hint, {IconData? icon, String? prefixText}) {
  OutlineInputBorder border(Color c, [double w = 1]) => OutlineInputBorder(
        borderRadius: BorderRadius.circular(AppRadius.sm),
        borderSide: BorderSide(color: c, width: w),
      );
  return InputDecoration(
    hintText: hint,
    hintStyle: TextStyle(color: AppColors.muted.withValues(alpha: 0.7)),
    prefixIcon: icon == null ? null : Icon(icon, color: AppColors.muted),
    prefixText: prefixText,
    filled: true,
    fillColor: AppColors.surface,
    contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 15),
    border: border(AppColors.line),
    enabledBorder: border(AppColors.line),
    focusedBorder: border(AppColors.accent, 1.6),
    errorBorder: border(AppColors.danger),
    focusedErrorBorder: border(AppColors.danger, 1.6),
  );
}

IconData categoryIcon(EstCategory c) {
  switch (c) {
    case EstCategory.clinic:
      return Icons.local_hospital_outlined;
    case EstCategory.post:
      return Icons.local_post_office_outlined;
    case EstCategory.barber:
      return Icons.content_cut_rounded;
    case EstCategory.restaurant:
      return Icons.restaurant_outlined;
  }
}

String categoryKey(EstCategory c) {
  switch (c) {
    case EstCategory.clinic:
      return 'catClinic';
    case EstCategory.post:
      return 'catPost';
    case EstCategory.barber:
      return 'catBarber';
    case EstCategory.restaurant:
      return 'catRestaurant';
  }
}

String categorySingularKey(EstCategory c) {
  switch (c) {
    case EstCategory.clinic:
      return 'cat1Clinic';
    case EstCategory.post:
      return 'cat1Post';
    case EstCategory.barber:
      return 'cat1Barber';
    case EstCategory.restaurant:
      return 'cat1Restaurant';
  }
}
