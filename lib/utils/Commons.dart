import 'dart:io';

import 'package:device_info_plus/device_info_plus.dart';
import 'package:devstine_merchant/utils/CupertinoProgressDialog.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';

class Commons {
  static bool isValidEmail(String email) {
    final emailRegex = RegExp(
      r'^[a-zA-Z0-9._%+-]+@[a-zA-Z0-9.-]+\.[a-zA-Z]{2,}$',
    );
    return emailRegex.hasMatch(email);
  }

  static Future<String> getPrefLanguageValue() async {
    late SharedPreferences prefs;
    String value = "";
    prefs = await SharedPreferences.getInstance();
    value = prefs.getString("language")!;

    return value;
  }

  static Future<String> getUserToken() async {
    late SharedPreferences prefs;
    String value = "";
    prefs = await SharedPreferences.getInstance();
    value = prefs.getString("token") ?? "";

    return value;
  }

  static Future<Map<String, String>> manageRequestHeader() async {
    Map<String, String> request = <String, String>{
      'Content-Type': 'application/json',
    };

    return request;
  }

  static void showProgressDialog(BuildContext context) {
    Get.dialog(
      WillPopScope(
        onWillPop: () async => false,
        child: const CupertinoProgressDialog(msg: 'Please Wait'),
      ),
      barrierDismissible: false,
    );
  }

  static void hideProgressDialog() {
    if (Get.isDialogOpen!) {
      Get.back();
    }
  }

  static Future<String> getDeviceName() async {
    final deviceInfo = DeviceInfoPlugin();
    if (Platform.isAndroid) {
      final info = await deviceInfo.androidInfo;
      return '${info.brand} ${info.model}';
    } else if (Platform.isIOS) {
      final info = await deviceInfo.iosInfo;
      return info.name; // returns the device's custom name set by user
    }
    return 'Unknown';
  }
}
