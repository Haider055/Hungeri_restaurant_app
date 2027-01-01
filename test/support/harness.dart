import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:devstine_merchant/models/user_model.dart';
import 'package:devstine_merchant/services/api_service.dart';
import 'package:devstine_merchant/services/session_service.dart';
import 'package:devstine_merchant/utils/app_theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// A request the app made, for asserting on what was sent.
typedef Sent = ({String method, String path, Map<String, String> query, dynamic body});

/// Answers API calls by "METHOD /path" (relative to /vendor), and records them.
class FakeApi {
  final Map<String, dynamic> answers;
  final List<Sent> sent = [];
  FakeApi(this.answers);

  void install() {
    ApiService.instance.testClient = MockClient((req) async {
      final path = req.url.path.split('/api/v1').last.replaceFirst('/vendor', '');
      dynamic body;
      try {
        body = req.body.isEmpty ? null : jsonDecode(req.body);
      } catch (_) {
        body = null; // multipart
      }
      sent.add((
        method: req.method,
        path: path,
        query: req.url.queryParameters,
        body: body,
      ));
      final answer = answers['${req.method} $path'];
      if (answer == null) {
        return http.Response(
            jsonEncode({'message': 'No fake for ${req.method} $path'}), 404);
      }
      if (answer is http.Response) return answer;
      return http.Response.bytes(utf8.encode(jsonEncode(answer)), 200,
          headers: {'content-type': 'application/json; charset=utf-8'});
    });
  }

  Sent last(String method) => sent.lastWhere((s) => s.method == method);
}

/// Signs in someone with one outlet, r1, and these [abilities].
void signIn({List<String> abilities = ownerAbilities, Map<String, dynamic> outlet = const {}}) {
  SessionService.instance.user.value = UserModel.fromJson({
    'id': 'u1',
    'first_name': 'Sana',
    'last_name': 'Malik',
    'name': 'Sana Malik',
    'phone': '+923001234567',
    'email': 'sana@example.com',
    'role': 'vendor',
    'status': 'active',
    'outlets': [
      {
        'id': 'r1',
        'name': 'Karachi Grill',
        'status': 'live',
        'my_role': 'owner',
        'abilities': abilities,
        'currency': 'PKR',
        'is_open': true,
        ...outlet,
      }
    ],
  });
  addTearDown(() => SessionService.instance.user.value = null);
}

const ownerAbilities = [
  'orders.manage',
  'menu.availability',
  'hours.manage',
  'promotions.manage',
  'reviews.reply',
  'reports.view',
  'finance.view',
  'staff.manage',
  'outlet.manage',
];

Future<void> loadFonts() async {
  final poppins = FontLoader('Poppins');
  for (final w in ['Regular', 'Medium', 'SemiBold', 'Bold']) {
    poppins.addFont(rootBundle.load('assets/fonts/Poppins-$w.ttf'));
  }
  await poppins.load();
  final icons = FontLoader('MaterialIcons')
    ..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf'));
  await icons.load();
}

/// Opens [screen] on a phone-sized surface, with [arguments] as its route's.
Future<void> openScreen(
  WidgetTester tester,
  Widget Function() screen, {
  dynamic arguments,
  Bindings? binding,
}) async {
  SharedPreferences.setMockInitialValues({});
  FlutterSecureStorage.setMockInitialValues({});
  tester.view.physicalSize = const Size(780, 1688);
  tester.view.devicePixelRatio = 2;
  addTearDown(tester.view.reset);
  addTearDown(Get.reset);
  await tester.pumpWidget(ScreenUtilInit(
    designSize: const Size(375, 812),
    minTextAdapt: true,
    builder: (_, __) => GetMaterialApp(
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      initialRoute: '/',
      getPages: [
        GetPage(name: '/', page: () => const Scaffold()),
        GetPage(
            name: '/screen',
            page: screen,
            binding: binding,
            transition: Transition.noTransition),
      ],
    ),
  ));
  Get.toNamed('/screen', arguments: arguments);
  await settle(tester);
}

/// Like pumpAndSettle, but fine with spinners and periodic timers.
Future<void> settle(WidgetTester tester) async {
  for (var i = 0; i < 12; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

/// Lets a snackbar come and go, so no timer outlives the test.
Future<void> finish(WidgetTester tester) async {
  await tester.pump(const Duration(seconds: 4));
  await settle(tester);
}

/// Writes a picture of the screen when SHOTS names a folder.
Future<void> shot(WidgetTester tester, String name) async {
  final dir = Platform.environment['SHOTS'];
  if (dir == null) return;
  await tester.runAsync(() async {
    final view = tester.binding.renderViews.first;
    final image = await (view.debugLayer! as OffsetLayer)
        .toImage(view.paintBounds, pixelRatio: 1);
    final png = await image.toByteData(format: ui.ImageByteFormat.png);
    File('$dir/$name.png')
      ..createSync(recursive: true)
      ..writeAsBytesSync(png!.buffer.asUint8List());
  });
}
