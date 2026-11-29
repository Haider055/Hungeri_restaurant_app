import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'app_colors.dart';

class AppText {
  static TextStyle h1 = TextStyle(
      fontSize: 26.sp,
      fontWeight: FontWeight.w700,
      color: const Color(MyColors.base));
  static TextStyle h2 = TextStyle(
      fontSize: 22.sp,
      fontWeight: FontWeight.w600,
      color: const Color(MyColors.base));
  static TextStyle h3 = TextStyle(
      fontSize: 19.sp,
      fontWeight: FontWeight.w600,
      color: const Color(MyColors.base));
  static TextStyle body = TextStyle(
      fontSize: 16.sp,
      fontWeight: FontWeight.w400,
      color: const Color(MyColors.base));
  static TextStyle bodyMid = TextStyle(
      fontSize: 16.sp,
      fontWeight: FontWeight.w500,
      color: const Color(MyColors.base));
  static TextStyle small =
      TextStyle(fontSize: 14.sp, color: const Color(MyColors.textMute));
  static TextStyle caption =
      TextStyle(fontSize: 13.sp, color: const Color(MyColors.textMute));
  static TextStyle price = TextStyle(
      fontSize: 17.sp,
      fontWeight: FontWeight.w700,
      color: const Color(MyColors.primaryInk));
}
