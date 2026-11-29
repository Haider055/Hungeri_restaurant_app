import 'package:devstine_merchant/utils/app_routes.dart';
import 'package:devstine_merchant/utils/app_theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';
import 'routes/app_pages.dart';
import 'services/push_service.dart';
import 'services/realtime_service.dart';
import 'services/session_service.dart';
import 'services/storage_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await SystemChrome.setPreferredOrientations([
    DeviceOrientation.portraitUp,
    DeviceOrientation.portraitDown,
  ]);

  SystemChrome.setSystemUIOverlayStyle(const SystemUiOverlayStyle(
    statusBarColor: Colors.transparent,
    statusBarIconBrightness: Brightness.dark,
  ));

  await StorageService.instance.init();
  await SessionService.instance.loadFromStorage();
  await PushService.instance.init();

  // The doc: socket only in the foreground; FCM covers the background.
  _lifecycle = AppLifecycleListener(
    onResume: () => RealtimeService.instance.setForeground(true),
    onPause: () => RealtimeService.instance.setForeground(false),
  );

  runApp(const MerchantApp());
}

// ignore: unused_element
late final AppLifecycleListener _lifecycle;

class MerchantApp extends StatelessWidget {
  const MerchantApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ScreenUtilInit(
      designSize: const Size(375, 812),
      minTextAdapt: true,
      splitScreenMode: true,
      builder: (context, child) => GetMaterialApp(
        debugShowCheckedModeBanner: false,
        title: "Hungeri Restaurant",
        theme: AppTheme.light,
        initialRoute: AppRoutes.splash,
        getPages: AppPages.pages,
      ),
    );
  }
}
