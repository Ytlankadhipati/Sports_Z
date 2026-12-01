import 'package:flutter/material.dart';
import 'app_colors.dart';
import 'app_spacing.dart';
import 'app_typography.dart';

class AppTheme {
  AppTheme._();

  static OutlineInputBorder _border(Color c) => OutlineInputBorder(
        borderRadius: AppRadius.mediumAll,
        borderSide: BorderSide(color: c),
      );

  static ThemeData get light => ThemeData(
        useMaterial3: true,
        scaffoldBackgroundColor: AppColors.background,
        colorScheme: const ColorScheme.light(
          primary: AppColors.gold,
          onPrimary: Colors.white,
          secondary: AppColors.deepGold,
          surface: AppColors.surface,
          onSurface: AppColors.textPrimary,
          error: AppColors.error,
          outline: AppColors.border,
        ),
        textTheme: AppText.textTheme,
        dividerTheme: const DividerThemeData(
            color: AppColors.divider, thickness: 1, space: 1),
        appBarTheme: AppBarTheme(
          toolbarHeight: 56,
          backgroundColor: AppColors.background,
          foregroundColor: AppColors.textPrimary,
          elevation: 0,
          scrolledUnderElevation: 0,
          centerTitle: false,
          titleTextStyle: AppText.h3,
        ),
        cardTheme: CardThemeData(
          color: AppColors.surface,
          elevation: 0,
          margin: EdgeInsets.zero,
          shape: RoundedRectangleBorder(
            borderRadius: AppRadius.cardAll,
            side: const BorderSide(color: AppColors.border),
          ),
        ),
        inputDecorationTheme: InputDecorationTheme(
          filled: true,
          fillColor: AppColors.background,
          contentPadding:
              const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          hintStyle: AppText.bodyMedium.copyWith(color: AppColors.textMuted),
          border: _border(AppColors.border),
          enabledBorder: _border(AppColors.border),
          focusedBorder: _border(AppColors.gold),
          errorBorder: _border(AppColors.error),
          focusedErrorBorder: _border(AppColors.error),
          disabledBorder: _border(AppColors.divider),
        ),
        switchTheme: SwitchThemeData(
          thumbColor: WidgetStateProperty.all(Colors.white),
          trackColor: WidgetStateProperty.resolveWith((s) =>
              s.contains(WidgetState.selected)
                  ? AppColors.gold
                  : AppColors.textDisabled),
          trackOutlineColor: WidgetStateProperty.all(Colors.transparent),
        ),
        dialogTheme: DialogThemeData(
          backgroundColor: AppColors.surface,
          shape: RoundedRectangleBorder(borderRadius: AppRadius.cardAll),
          titleTextStyle: AppText.h3,
          contentTextStyle: AppText.bodyMedium,
        ),
        bottomSheetTheme: const BottomSheetThemeData(
          backgroundColor: AppColors.surface,
          shape: RoundedRectangleBorder(borderRadius: AppRadius.sheetTop),
          showDragHandle: true,
        ),
        snackBarTheme: SnackBarThemeData(
          behavior: SnackBarBehavior.floating,
          backgroundColor: AppColors.textPrimary,
          contentTextStyle:
              AppText.bodyMedium.copyWith(color: Colors.white),
          shape: RoundedRectangleBorder(borderRadius: AppRadius.mediumAll),
        ),
        bottomNavigationBarTheme: BottomNavigationBarThemeData(
          type: BottomNavigationBarType.fixed,
          selectedItemColor: AppColors.gold,
          unselectedItemColor: AppColors.textMuted,
          selectedLabelStyle: AppText.labelSmall,
          unselectedLabelStyle: AppText.labelSmall,
          backgroundColor: AppColors.background,
        ),
      );
}
