import 'package:flutter/material.dart';
import 'app_text_styles.dart';
import 'app_spacing.dart';
import 'idilsan_theme.dart';

/// Assembles IdilsanColors tokens into a Material ThemeData.
/// A single builder produces both light and dark themes, so every Material
/// widget (Scaffold / Card / AppBar / Divider / …) swaps automatically.
class AppTheme {
  AppTheme._();

  static ThemeData get light => _build(IdilsanColors.light, Brightness.light);
  static ThemeData get dark => _build(IdilsanColors.dark, Brightness.dark);

  static ThemeData _build(IdilsanColors c, Brightness b) {
    final isDark = b == Brightness.dark;
    final onSurface = c.textPrimary;

    return ThemeData(
      useMaterial3: true,
      brightness: b,
      scaffoldBackgroundColor: c.background,
      canvasColor: c.background,
      fontFamily: AppTextStyles.fontFamily,
      extensions: [c], // make IdilsanColors reachable via Theme.of(ctx).extension
      colorScheme: ColorScheme(
        brightness: b,
        primary: c.primary,
        onPrimary: c.textOnPrimary,
        secondary: c.secondary,
        onSecondary: c.textOnPrimary,
        tertiary: c.accent,
        onTertiary: c.textOnPrimary,
        surface: c.surface,
        onSurface: onSurface,
        surfaceContainerHighest: c.surfaceElevated,
        error: c.error,
        onError: c.textOnPrimary,
        outline: c.border,
      ),
      textTheme: TextTheme(
        displayLarge: AppTextStyles.h1.copyWith(color: onSurface),
        displayMedium: AppTextStyles.h2.copyWith(color: onSurface),
        displaySmall: AppTextStyles.h3.copyWith(color: onSurface),
        headlineMedium: AppTextStyles.h3.copyWith(color: onSurface),
        headlineSmall: AppTextStyles.h4.copyWith(color: onSurface),
        titleLarge: AppTextStyles.h4.copyWith(color: onSurface),
        titleMedium: AppTextStyles.labelLarge.copyWith(color: onSurface),
        bodyLarge: AppTextStyles.bodyLarge.copyWith(color: onSurface),
        bodyMedium: AppTextStyles.bodyMedium.copyWith(color: onSurface),
        bodySmall: AppTextStyles.bodySmall.copyWith(color: c.textSecondary),
        labelLarge: AppTextStyles.button,
        labelSmall: AppTextStyles.caption.copyWith(color: c.textSecondary),
      ),
      iconTheme: IconThemeData(color: onSurface),
      appBarTheme: AppBarTheme(
        backgroundColor: c.surface,
        foregroundColor: onSurface,
        elevation: 0,
        centerTitle: false,
        titleTextStyle: AppTextStyles.h4.copyWith(color: onSurface),
        surfaceTintColor: c.surface,
        iconTheme: IconThemeData(color: onSurface),
      ),
      cardTheme: CardThemeData(
        color: c.surface,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.lg),
          side: BorderSide(color: c.border),
        ),
        margin: EdgeInsets.zero,
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: c.primary,
          foregroundColor: c.textOnPrimary,
          minimumSize: const Size.fromHeight(52),
          textStyle: AppTextStyles.button,
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadius.md),
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: c.primary,
          minimumSize: const Size.fromHeight(52),
          side: BorderSide(color: c.primary, width: 1.5),
          textStyle: AppTextStyles.button.copyWith(color: c.primary),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadius.md),
          ),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: c.primary,
          textStyle: AppTextStyles.button.copyWith(color: c.primary),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: c.primary,
          foregroundColor: c.textOnPrimary,
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: c.surface,
        hintStyle: AppTextStyles.bodyMedium.copyWith(color: c.textSecondary),
        labelStyle: AppTextStyles.bodyMedium.copyWith(color: c.textSecondary),
        prefixIconColor: c.textSecondary,
        suffixIconColor: c.textSecondary,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.lg,
          vertical: AppSpacing.lg,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadius.md),
          borderSide: BorderSide(color: c.border),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadius.md),
          borderSide: BorderSide(color: c.primary, width: 1.5),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadius.md),
          borderSide: BorderSide(color: c.error),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadius.md),
          borderSide: BorderSide(color: c.error, width: 1.5),
        ),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: c.primarySoft,
        labelStyle: AppTextStyles.caption.copyWith(
          color: c.primary,
          fontWeight: FontWeight.w600,
        ),
        side: BorderSide.none,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.pill),
        ),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 2),
      ),
      dividerTheme: DividerThemeData(
        color: c.border,
        thickness: 1,
        space: 1,
      ),
      bottomNavigationBarTheme: BottomNavigationBarThemeData(
        backgroundColor: c.surface,
        selectedItemColor: c.primary,
        unselectedItemColor: c.textSecondary,
        selectedLabelStyle: AppTextStyles.caption,
        unselectedLabelStyle: AppTextStyles.caption,
        type: BottomNavigationBarType.fixed,
        elevation: 8,
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: c.surface,
        surfaceTintColor: c.surface,
        titleTextStyle: AppTextStyles.h3.copyWith(color: onSurface),
        contentTextStyle: AppTextStyles.bodyMedium.copyWith(color: onSurface),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.xl),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: isDark ? c.surfaceElevated : c.textPrimary,
        contentTextStyle:
            AppTextStyles.bodyMedium.copyWith(color: c.textOnPrimary),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.md),
        ),
        behavior: SnackBarBehavior.floating,
      ),
      listTileTheme: ListTileThemeData(
        iconColor: c.textSecondary,
        textColor: onSurface,
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith(
          (s) => s.contains(WidgetState.selected) ? c.primary : c.textSecondary,
        ),
        trackColor: WidgetStateProperty.resolveWith(
          (s) => s.contains(WidgetState.selected)
              ? c.primary.withValues(alpha: 0.4)
              : c.border,
        ),
      ),
      datePickerTheme: DatePickerThemeData(
        backgroundColor: c.surface,
        surfaceTintColor: c.surface,
        headerBackgroundColor: c.primary,
        headerForegroundColor: c.textOnPrimary,
      ),
      splashFactory: InkRipple.splashFactory,
    );
  }
}

/// Kept for source-backward-compatibility with older imports.
class AppThemeDark {
  AppThemeDark._();
  static ThemeData get dark => AppTheme.dark;
}
