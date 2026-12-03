import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// Palet mengikuti SIMAGANG versi web (public/css/pages/intern-dashboard.css,
/// variabel .mdash-sec). Nama lama tetap dipertahankan supaya semua halaman
/// otomatis ikut memakai palet baru.
class AppColors {
  // Warna utama (--prim)
  static const Color primary = Color(0xFF2563EB);
  static const Color primaryDark = Color(0xFF1D4ED8);
  static const Color primaryContainer = Color(0xFF3B82F6);
  static const Color primarySoft = Color(0xFFE2ECFF);

  // Sukses (hijau) dan bahaya (merah)
  static const Color secondary = Color(0xFF059669);
  static const Color secondaryContainer = Color(0xFFDCFCE7);
  static const Color onSecondaryContainer = Color(0xFF15803D);
  static const Color tertiary = Color(0xFFE11D48);
  static const Color tertiaryContainer = Color(0xFFF43F5E);
  static const Color error = Color(0xFFDC2626);
  static const Color warning = Color(0xFFD97706);

  // Latar & teks (--txt, --mut, --faint)
  static const Color background = Color(0xFFF4F7FB);
  static const Color surface = Color(0xFFF4F7FB);
  static const Color onSurface = Color(0xFF1E293B);
  static const Color onBackground = Color(0xFF1E293B);
  static const Color onPrimary = Color(0xFFFFFFFF);
  static const Color onSecondary = Color(0xFFFFFFFF);
  static const Color outline = Color(0xFF64748B);
  static const Color outlineVariant = Color(0xFF94A3B8);

  // Garis & baris (--card-b, --line, --row, --row-h, --track)
  static const Color cardBorder = Color(0xFFE6EBF3);
  static const Color line = Color(0xFFEDF0F6);
  static const Color row = Color(0xFFF6F8FC);
  static const Color rowBorder = Color(0xFFE8EDF6);
  static const Color track = Color(0xFFE8EDF7);
  static const Color inputBorder = Color(0xFFDFE5EF);

  // Banner hero (--hero, --hero-b, --hero-sub)
  static const Color hero = Color(0xFFEAF1FF);
  static const Color heroBorder = Color(0xFFD6E4FF);
  static const Color heroSub = Color(0xFF3B5B94);

  // Tingkat permukaan
  static const Color surfaceContainerLowest = Color(0xFFFFFFFF);
  static const Color surfaceContainerLow = Color(0xFFF6F8FC);
  static const Color surfaceContainer = Color(0xFFEEF2F8);
  static const Color surfaceContainerHigh = Color(0xFFE2ECFF);
  static const Color surfaceContainerHighest = Color(0xFFD6E4FF);
  static const Color surfaceDim = Color(0xFFE8EDF7);

  // Warna huruf logo SIMAGANG
  static const Color brandSi = Color(0xFF9D272A);
  static const Color brandMa = Color(0xFF086BB0);
  static const Color brandGa = Color(0xFF2DABE2);
  static const Color brandNg = Color(0xFFEFC400);
}

/// Warna per menu/halaman (".tone-*" di web). Setiap fitur punya tone sendiri:
/// Dashboard biru, Absensi hijau, Logbook amber, Sharing teal,
/// Mikro Skill oranye, Profil ungu.
class AppTone {
  /// Latar lembut (--tb)
  final Color bg;

  /// Teks/label (--tf)
  final Color fg;

  /// Ikon & aksen (--ti)
  final Color icon;

  /// Garis tepi (--tl)
  final Color line;

  const AppTone(this.bg, this.fg, this.icon, this.line);

  static const blue = AppTone(Color(0xFFEFF5FF), Color(0xFF1D4ED8), Color(0xFF3B82F6), Color(0xFFD3E2FF));
  static const green = AppTone(Color(0xFFEDFAF4), Color(0xFF15803D), Color(0xFF22C55E), Color(0xFFCDEEDB));
  static const amber = AppTone(Color(0xFFFFF8E8), Color(0xFFB45309), Color(0xFFF59E0B), Color(0xFFF6E3B4));
  static const slate = AppTone(Color(0xFFF4F6F9), Color(0xFF475569), Color(0xFF64748B), Color(0xFFE0E5EC));
  static const violet = AppTone(Color(0xFFF6F2FF), Color(0xFF6D28D9), Color(0xFF8B5CF6), Color(0xFFE3D8FC));
  static const rose = AppTone(Color(0xFFFFF1F3), Color(0xFFBE123C), Color(0xFFF43F5E), Color(0xFFFBD0D8));
  static const teal = AppTone(Color(0xFFEDFAF8), Color(0xFF0F766E), Color(0xFF14B8A6), Color(0xFFC7EDE6));
  static const orange = AppTone(Color(0xFFFFF7ED), Color(0xFFC2410C), Color(0xFFF97316), Color(0xFFFED7AA));

  // Tone tiap fitur, selaras page-meta.php di web.
  static const dashboard = blue;
  static const attendance = green;
  static const logbook = amber;
  static const sharing = teal;
  static const microSkill = orange;
  static const profile = violet;
}

class AppRadius {
  static const double sm = 6.0;
  static const double lg = 10.0;
  static const double xl = 12.0;
  static const double card = 16.0; // .m-card
  static const double hero = 20.0; // .m-hero
  static const double button = 10.0; // .m-btn
  static const double input = 10.0;
}

/// Bayangan kartu web: 0 1px 2px rgba(15,30,80,.04), 0 6px 20px rgba(15,30,80,.04)
class AppShadow {
  static const List<BoxShadow> card = [
    BoxShadow(color: Color(0x0A0F1E50), blurRadius: 2, offset: Offset(0, 1)),
    BoxShadow(color: Color(0x0A0F1E50), blurRadius: 20, offset: Offset(0, 6)),
  ];
}

/// Gaya angka (DM Mono di web).
TextStyle monoStyle({double fontSize = 14, FontWeight fontWeight = FontWeight.w500, Color? color}) {
  return GoogleFonts.dmMono(fontSize: fontSize, fontWeight: fontWeight, color: color ?? AppColors.onSurface);
}

ThemeData getAppTheme() {
  final outlineBorder = OutlineInputBorder(
    borderRadius: BorderRadius.circular(AppRadius.input),
    borderSide: const BorderSide(color: AppColors.inputBorder),
  );

  final baseTheme = ThemeData(
    useMaterial3: true,
    brightness: Brightness.light,
    colorScheme: const ColorScheme.light(
      primary: AppColors.primary,
      primaryContainer: AppColors.primarySoft,
      onPrimaryContainer: AppColors.primaryDark,
      secondary: AppColors.secondary,
      secondaryContainer: AppColors.secondaryContainer,
      tertiary: AppColors.tertiary,
      tertiaryContainer: AppColors.tertiaryContainer,
      error: AppColors.error,
      surface: AppColors.surface,
      onSurface: AppColors.onSurface,
      onPrimary: AppColors.onPrimary,
      onSecondary: AppColors.onSecondary,
      outline: AppColors.outline,
      outlineVariant: AppColors.cardBorder,
      surfaceContainerLowest: AppColors.surfaceContainerLowest,
      surfaceContainerLow: AppColors.surfaceContainerLow,
      surfaceContainer: AppColors.surfaceContainer,
    ),
    scaffoldBackgroundColor: AppColors.background,
    appBarTheme: const AppBarTheme(
      backgroundColor: AppColors.surfaceContainerLowest,
      foregroundColor: AppColors.onSurface,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      scrolledUnderElevation: 0,
      centerTitle: false,
      shape: Border(bottom: BorderSide(color: AppColors.line)),
    ),
    cardTheme: CardThemeData(
      color: AppColors.surfaceContainerLowest,
      elevation: 0,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.card),
        side: const BorderSide(color: AppColors.cardBorder),
      ),
    ),
    dividerTheme: const DividerThemeData(color: AppColors.line, thickness: 1, space: 1),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: AppColors.surfaceContainerLowest,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      border: outlineBorder,
      enabledBorder: outlineBorder,
      disabledBorder: outlineBorder,
      focusedBorder: outlineBorder.copyWith(
        borderSide: const BorderSide(color: AppColors.primary, width: 1.5),
      ),
      errorBorder: outlineBorder.copyWith(
        borderSide: const BorderSide(color: AppColors.error),
      ),
      focusedErrorBorder: outlineBorder.copyWith(
        borderSide: const BorderSide(color: AppColors.error, width: 1.5),
      ),
      labelStyle: const TextStyle(color: AppColors.outline),
      hintStyle: const TextStyle(color: AppColors.outlineVariant),
      prefixIconColor: AppColors.outlineVariant,
    ),
    elevatedButtonTheme: ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(
        elevation: 0,
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        disabledBackgroundColor: AppColors.surfaceContainer,
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
        textStyle: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.button),
        ),
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
        textStyle: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.button),
        ),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: AppColors.primary,
        side: const BorderSide(color: AppColors.inputBorder),
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
        textStyle: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.button),
        ),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        foregroundColor: AppColors.primary,
        textStyle: const TextStyle(fontWeight: FontWeight.w700),
      ),
    ),
    floatingActionButtonTheme: const FloatingActionButtonThemeData(
      backgroundColor: AppColors.primary,
      foregroundColor: Colors.white,
      elevation: 2,
    ),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppRadius.xl)),
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: AppColors.surfaceContainerLowest,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
    ),
    bottomSheetTheme: const BottomSheetThemeData(
      backgroundColor: AppColors.surfaceContainerLowest,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
    ),
    progressIndicatorTheme: const ProgressIndicatorThemeData(color: AppColors.primary),
  );

  TextStyle jakarta(double size, FontWeight weight, {double? height, double? spacing, Color? color}) {
    return GoogleFonts.plusJakartaSans(
      fontSize: size,
      fontWeight: weight,
      height: height,
      letterSpacing: spacing,
      color: color ?? AppColors.onSurface,
    );
  }

  return baseTheme.copyWith(
    textTheme: GoogleFonts.plusJakartaSansTextTheme(baseTheme.textTheme).copyWith(
      headlineLarge: jakarta(30, FontWeight.w800, height: 1.25, spacing: -0.6),
      headlineMedium: jakarta(24, FontWeight.w800, height: 1.3, spacing: -0.3),
      headlineSmall: jakarta(20, FontWeight.w800, height: 1.3, spacing: -0.2),
      titleLarge: jakarta(18, FontWeight.w800, height: 1.35, spacing: -0.1),
      titleMedium: jakarta(15, FontWeight.w800, height: 1.4),
      titleSmall: jakarta(14, FontWeight.w700, height: 1.4),
      bodyLarge: jakarta(15, FontWeight.w400, height: 1.55),
      bodyMedium: jakarta(13.5, FontWeight.w400, height: 1.5),
      bodySmall: jakarta(12, FontWeight.w400, height: 1.45, color: AppColors.outline),
      labelLarge: jakarta(14, FontWeight.w700),
      labelMedium: jakarta(12, FontWeight.w600, height: 1.35, color: AppColors.outline),
      labelSmall: jakarta(11, FontWeight.w600, height: 1.3, spacing: 0.2, color: AppColors.outline),
    ),
  );
}
