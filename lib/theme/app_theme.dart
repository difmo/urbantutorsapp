import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import 'theme_constants.dart';

class AppTheme {
  static const _text = TextTheme(
    headlineMedium: TextStyle(
        fontSize: 26,
        height: 1.2,
        fontWeight: FontWeight.w700,
        letterSpacing: -.4),
    headlineSmall: TextStyle(
        fontSize: 22,
        height: 1.25,
        fontWeight: FontWeight.w700,
        letterSpacing: -.2),
    titleLarge:
        TextStyle(fontSize: 18, height: 1.3, fontWeight: FontWeight.w600),
    titleMedium: TextStyle(
        fontSize: 16,
        height: 1.35,
        fontWeight: FontWeight.w600,
        letterSpacing: 0),
    titleSmall: TextStyle(
        fontSize: 14,
        height: 1.4,
        fontWeight: FontWeight.w600,
        letterSpacing: 0),
    bodyLarge: TextStyle(fontSize: 16, height: 1.45, letterSpacing: 0),
    bodyMedium: TextStyle(fontSize: 14, height: 1.45, letterSpacing: 0),
    bodySmall: TextStyle(
        fontSize: 13,
        height: 1.4,
        letterSpacing: 0,
        color: AppColors.textMuted),
    labelLarge: TextStyle(
        fontSize: 15,
        height: 1.2,
        fontWeight: FontWeight.w600,
        letterSpacing: 0),
    labelMedium:
        TextStyle(fontSize: 12, height: 1.3, fontWeight: FontWeight.w600),
    labelSmall:
        TextStyle(fontSize: 11, height: 1.3, fontWeight: FontWeight.w500),
  );

  static ThemeData get lightTheme {
    final scheme = ColorScheme.fromSeed(
      seedColor: AppColors.primaryColor,
      primary: AppColors.primaryColor,
      onPrimary: Colors.white,
      secondary: AppColors.primaryColor,
      error: AppColors.danger,
      surface: AppColors.surface,
      onSurface: AppColors.textColor,
      onSurfaceVariant: AppColors.textMuted,
      outline: AppColors.fieldBorder,
      outlineVariant: AppColors.border,
      surfaceTint: Colors.transparent,
      surfaceContainerLowest: Colors.white,
      surfaceContainerLow: Colors.white,
      surfaceContainer: Colors.white,
      surfaceContainerHigh: Colors.white,
      surfaceContainerHighest: const Color(0xFFEDF0F3),
    );
    final shape = RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.control));
    // Start from the platform's own typeface.
    final text = Typography.material2021(platform: defaultTargetPlatform)
        .black
        .merge(_text)
        .apply(
            bodyColor: AppColors.textColor, displayColor: AppColors.textColor);
    OutlineInputBorder border(Color c, [double w = 1]) => OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadius.control),
          borderSide: BorderSide(color: c, width: w),
        );

    return ThemeData(
      colorScheme: scheme,
      primaryColor: AppColors.primaryColor,
      scaffoldBackgroundColor: AppColors.surface,
      textTheme: text.copyWith(
          bodySmall: text.bodySmall!.copyWith(color: AppColors.textMuted)),
      pageTransitionsTheme: const PageTransitionsTheme(builders: {
        TargetPlatform.android: FadeForwardsPageTransitionsBuilder(),
        TargetPlatform.iOS: CupertinoPageTransitionsBuilder(),
      }),
      appBarTheme: AppBarTheme(
        backgroundColor: AppColors.surface,
        foregroundColor: AppColors.textColor,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: text.titleLarge,
        shape: const Border(bottom: BorderSide(color: AppColors.border)),
        systemOverlayStyle: SystemUiOverlayStyle.dark
            .copyWith(statusBarColor: Colors.transparent),
      ),
      dividerTheme: const DividerThemeData(
          color: AppColors.border, thickness: 1, space: 1),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.primaryColor,
          foregroundColor: Colors.white,
          disabledBackgroundColor: const Color(0xFFE4E8ED),
          disabledForegroundColor: AppColors.textFaint,
          elevation: 0,
          shape: shape,
          textStyle: text.labelLarge,
          minimumSize: const Size(double.infinity, 50),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: AppColors.textColor,
          side: const BorderSide(color: AppColors.fieldBorder),
          shape: shape,
          textStyle: text.labelLarge,
          minimumSize: const Size(0, 50),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: AppColors.primaryColor,
          textStyle: text.labelLarge,
          shape: shape,
          minimumSize: const Size(0, 44),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: AppColors.surface,
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 14, vertical: 15),
        border: border(AppColors.fieldBorder),
        enabledBorder: border(AppColors.fieldBorder),
        disabledBorder: border(AppColors.border),
        focusedBorder: border(AppColors.primaryColor, 1.6),
        errorBorder: border(AppColors.danger),
        focusedErrorBorder: border(AppColors.danger, 1.6),
        labelStyle: const TextStyle(color: AppColors.textMuted),
        hintStyle: const TextStyle(color: AppColors.textFaint),
        helperStyle: const TextStyle(color: AppColors.textMuted, fontSize: 12),
        prefixIconColor: AppColors.textMuted,
        suffixIconColor: AppColors.textMuted,
      ),
      tabBarTheme: TabBarThemeData(
        labelColor: AppColors.primaryColor,
        unselectedLabelColor: AppColors.textMuted,
        indicatorColor: AppColors.primaryColor,
        indicatorSize: TabBarIndicatorSize.label,
        dividerColor: AppColors.border,
        labelStyle: text.titleSmall,
        unselectedLabelStyle:
            text.titleSmall!.copyWith(fontWeight: FontWeight.w500),
      ),
      listTileTheme: ListTileThemeData(
        iconColor: AppColors.textMuted,
        titleTextStyle: text.bodyLarge!.copyWith(fontSize: 15),
        subtitleTextStyle: text.bodySmall!.copyWith(color: AppColors.textMuted),
        contentPadding: const EdgeInsets.symmetric(horizontal: AppSpace.page),
      ),
      checkboxTheme: CheckboxThemeData(
        side: const BorderSide(color: AppColors.textFaint, width: 1.5),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(4)),
      ),
      cardTheme: CardThemeData(
        elevation: 0,
        color: AppColors.surface,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.card),
          side: const BorderSide(color: AppColors.border),
        ),
      ),
      bottomSheetTheme: const BottomSheetThemeData(
        backgroundColor: AppColors.surface,
        shape: RoundedRectangleBorder(
          borderRadius:
              BorderRadius.vertical(top: Radius.circular(AppRadius.sheet)),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: AppColors.surface,
        titleTextStyle: text.titleLarge,
        contentTextStyle: text.bodyMedium,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: AppColors.textColor,
        contentTextStyle: text.bodyMedium!.copyWith(color: Colors.white),
        shape: shape,
      ),
      sliderTheme: const SliderThemeData(
        trackHeight: 3,
        activeTrackColor: AppColors.primaryColor,
        inactiveTrackColor: AppColors.border,
        thumbColor: AppColors.primaryColor,
      ),
      expansionTileTheme: const ExpansionTileThemeData(
        shape: Border(),
        collapsedShape: Border(),
        iconColor: AppColors.textMuted,
        collapsedIconColor: AppColors.textMuted,
      ),
      progressIndicatorTheme:
          const ProgressIndicatorThemeData(color: AppColors.primaryColor),
    );
  }
}
