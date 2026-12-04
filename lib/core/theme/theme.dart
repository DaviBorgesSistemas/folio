import 'package:flutter/material.dart';
import 'package:folio/core/theme/app_colors.dart';
import 'package:folio/core/theme/app_fonts.dart';
import 'package:folio/core/navigation/fade_route.dart';

/// Monta o tema a partir da paleta atual: chame depois de [AppColors.setDark].
ThemeData buildTheme(Brightness brightness) {
  final base = ThemeData(
    brightness: brightness,
    useMaterial3: true,
    fontFamily: AppFonts.family,
  );
  final scheme = brightness == Brightness.dark
      ? ColorScheme.dark(
          primary: AppColors.accent,
          onPrimary: AppColors.onAccent,
          secondaryContainer: AppColors.secContainer,
          onSecondaryContainer: AppColors.onSecContainer,
          outline: AppColors.line,
          surface: AppColors.surface,
          error: AppColors.danger,
        )
      : ColorScheme.light(
          primary: AppColors.accent,
          onPrimary: AppColors.onAccent,
          secondaryContainer: AppColors.secContainer,
          onSecondaryContainer: AppColors.onSecContainer,
          outline: AppColors.line,
          surface: AppColors.surface,
          error: AppColors.danger,
        );
  return base.copyWith(
    scaffoldBackgroundColor: Colors.transparent,
    pageTransitionsTheme: fadePageTransitions,
    colorScheme: scheme,
    appBarTheme: AppBarTheme(
      backgroundColor: Colors.transparent,
      elevation: 0,
      scrolledUnderElevation: 0,
      foregroundColor: AppColors.text,
    ),
    textTheme: base.textTheme.apply(
      bodyColor: AppColors.text,
      displayColor: AppColors.text,
    ),
  );
}
