import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'app_colors.dart';

class AppTheme {
  static ThemeData get light => ThemeData(
        useMaterial3: true,
        fontFamily: 'Poppins',
        scaffoldBackgroundColor: const Color(MyColors.scaffold),
        colorScheme: const ColorScheme.light(
          primary: Color(MyColors.primary),
          onPrimary: Color(MyColors.onPrimary),
          secondary: Color(MyColors.brandRed),
          onSecondary: Color(MyColors.white),
          surface: Color(MyColors.white),
          onSurface: Color(MyColors.base),
          error: Color(MyColors.error),
        ),
        chipTheme: ChipThemeData(
          selectedColor: const Color(MyColors.primary).withValues(alpha: 0.25),
          checkmarkColor: const Color(MyColors.onPrimary),
          side: const BorderSide(color: Color(MyColors.border)),
          // Without this, a picked choice chip writes white on pale yellow.
          labelStyle: TextStyle(
            color: const Color(MyColors.base),
            fontSize: 14.sp,
            fontWeight: FontWeight.w500,
            fontFamily: 'Poppins',
          ),
          secondaryLabelStyle: TextStyle(
            color: const Color(MyColors.base),
            fontSize: 14.sp,
            fontWeight: FontWeight.w600,
            fontFamily: 'Poppins',
          ),
        ),
        switchTheme: SwitchThemeData(
          thumbColor: WidgetStateProperty.resolveWith((s) =>
              s.contains(WidgetState.selected)
                  ? const Color(MyColors.white)
                  : null),
          trackColor: WidgetStateProperty.resolveWith((s) =>
              s.contains(WidgetState.selected)
                  ? const Color(MyColors.primary)
                  : null),
        ),
        appBarTheme: AppBarTheme(
          backgroundColor: const Color(MyColors.white),
          surfaceTintColor: Colors.transparent,
          elevation: 0,
          centerTitle: true,
          iconTheme: const IconThemeData(color: Color(MyColors.base)),
          systemOverlayStyle: const SystemUiOverlayStyle(
            statusBarColor: Colors.transparent,
            statusBarIconBrightness: Brightness.dark,
            statusBarBrightness: Brightness.light,
          ),
          titleTextStyle: TextStyle(
            color: const Color(MyColors.base),
            fontSize: 17.sp,
            fontWeight: FontWeight.w600,
            fontFamily: 'Poppins',
          ),
        ),
        textButtonTheme: TextButtonThemeData(
          style: TextButton.styleFrom(
            foregroundColor: const Color(MyColors.primaryInk),
            textStyle: TextStyle(
              fontSize: 14.sp,
              fontWeight: FontWeight.w600,
              fontFamily: 'Poppins',
            ),
          ),
        ),
        dividerTheme:
            const DividerThemeData(color: Color(MyColors.border), thickness: 1),
        dialogTheme: DialogThemeData(
          backgroundColor: const Color(MyColors.white),
          surfaceTintColor: Colors.transparent,
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(20.r)),
        ),
        progressIndicatorTheme: const ProgressIndicatorThemeData(
          color: Color(MyColors.primary),
        ),
        elevatedButtonTheme: ElevatedButtonThemeData(
          style: ElevatedButton.styleFrom(
            backgroundColor: const Color(MyColors.primary),
            foregroundColor: const Color(MyColors.onPrimary),
            elevation: 0,
            shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12.r)),
            textStyle: TextStyle(
                fontSize: 15.sp,
                fontWeight: FontWeight.w600,
                fontFamily: 'Poppins'),
            padding: EdgeInsets.symmetric(vertical: 14.h),
          ),
        ),
        inputDecorationTheme: InputDecorationTheme(
          filled: true,
          fillColor: const Color(MyColors.white),
          // Grey, so an example never looks like something typed in.
          hintStyle: TextStyle(
              fontSize: 15.sp, color: const Color(MyColors.grey500)),
          contentPadding:
              EdgeInsets.symmetric(horizontal: 16.w, vertical: 14.h),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12.r),
            borderSide: const BorderSide(color: Color(MyColors.border)),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12.r),
            borderSide: const BorderSide(color: Color(MyColors.border)),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12.r),
            borderSide:
                const BorderSide(color: Color(MyColors.primary), width: 1.5),
          ),
          errorBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12.r),
            borderSide: const BorderSide(color: Color(MyColors.error)),
          ),
        ),
      );
}
