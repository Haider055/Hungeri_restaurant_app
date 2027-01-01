import 'package:devstine_merchant/bindings/initial_binding.dart';
import 'package:devstine_merchant/controllers/HomeController.dart';
import 'package:devstine_merchant/controllers/account_controller.dart';
import 'package:devstine_merchant/controllers/hours_controller.dart';
import 'package:devstine_merchant/controllers/outlet_settings_controller.dart';
import 'package:devstine_merchant/controllers/sign_up_controller.dart';
import 'package:devstine_merchant/controllers/team_controller.dart';
import 'package:devstine_merchant/models/week_hours_model.dart';
import 'package:devstine_merchant/screens/account_screen.dart';
import 'package:devstine_merchant/screens/forgot_password_screen.dart';
import 'package:devstine_merchant/screens/home_screen.dart';
import 'package:devstine_merchant/screens/hours_screen.dart';
import 'package:devstine_merchant/screens/login_screen.dart';
import 'package:devstine_merchant/screens/outlet_screen.dart';
import 'package:devstine_merchant/screens/outlet_settings_screen.dart';
import 'package:devstine_merchant/screens/sign_up_screen.dart';
import 'package:devstine_merchant/screens/team_screen.dart';
import 'package:devstine_merchant/services/session_service.dart';
import 'package:devstine_merchant/services/storage_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import 'support/harness.dart';

const _names = [
  'Monday',
  'Tuesday',
  'Wednesday',
  'Thursday',
  'Friday',
  'Saturday',
  'Sunday'
];

Map<String, dynamic> week(List<Map<String, String>> Function(int day) shifts) => {
      'data': {
        'timezone': 'Asia/Karachi',
        'days': [
          for (var d = 1; d <= 7; d++)
            {'day': d, 'name': _names[d - 1], 'shifts': shifts(d)},
        ],
        'always_open': false,
      }
    };

Future<void> tapInView(WidgetTester t, Finder f) async {
  FocusManager.instance.primaryFocus?.unfocus();
  await settle(t);
  await t.scrollUntilVisible(f, 250,
      scrollable: find.byType(Scrollable).first);
  await t.ensureVisible(f);
  await settle(t);
  await t.tap(f);
  await settle(t);
}

/// The text box under [label].
Finder box(String label) => find.descendant(
    of: find.ancestor(of: find.text(label), matching: find.byType(Column)).first,
    matching: find.byType(TextFormField));

void main() {
  setUpAll(loadFonts);
  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await StorageService.instance.init();
  });

  test('a shift that closes after midnight says so', () {
    expect(const Shift('18:00', '02:00').pastMidnight, isTrue);
    expect(const Shift('00:00', '00:00').pastMidnight, isTrue);
    expect(const Shift('11:00', '23:00').pastMidnight, isFalse);
  });

  testWidgets('hours: copy a day to the week, and save it whole', (t) async {
    signIn();
    final api = FakeApi({
      'GET /outlets/r1/hours': week((d) => d == 1
          ? [
              {'opens_at': '11:00', 'closes_at': '15:00'},
              {'opens_at': '18:00', 'closes_at': '02:00'}
            ]
          : []),
      'PUT /outlets/r1/hours': week((d) => [
            {'opens_at': '11:00', 'closes_at': '15:00'}
          ]),
      'GET /outlets/r1/closures': {
        'data': [
          {
            'id': 7,
            'starts_at': '2027-03-20T19:00:00+00:00',
            'ends_at': '2027-03-22T18:59:00+00:00',
            'reason': 'Eid',
            'is_active': false,
            'has_ended': false
          },
          {
            'id': 6,
            'starts_at': '2026-03-20T19:00:00+00:00',
            'ends_at': '2026-03-22T18:59:00+00:00',
            'reason': 'Last year',
            'is_active': false,
            'has_ended': true
          }
        ]
      },
      'POST /outlets/r1/closures': {
        'data': {'id': 8}
      },
    })..install();
    await openScreen(t, () => const HoursScreen(),
        arguments: 'r1', binding: OutletBinding(HoursController.new));
    expect(find.text('Save opening hours'), findsNothing);
    expect(find.text('Closed'), findsNWidgets(6));
    expect(find.text('Closes the next day'), findsOneWidget);
    await shot(t, 'hours');
    await t.tap(find.byTooltip('Change Monday'));
    await settle(t);
    await t.tap(find.text('Use these hours every day'));
    await settle(t);
    await t.tap(find.text('Save opening hours'));
    await settle(t);
    final shifts = (api.last('PUT').body as Map)['shifts'] as List;
    expect(shifts, hasLength(14));
    expect(shifts.last, {'day': 7, 'opens_at': '18:00', 'closes_at': '02:00'});
    expect(find.text('Save opening hours'), findsNothing);
    await finish(t);

    await tapInView(t, find.text('Add a day off'));
    expect(find.text('Last year'), findsNothing);
    await shot(t, 'day_off');
    await t.tap(find.text('Close for this time'));
    await settle(t);
    final off = api.last('POST').body as Map;
    expect(DateTime.parse(off['ends_at']).isAfter(DateTime.parse(off['starts_at'])),
        isTrue);
    expect(off['starts_at'], endsWith('Z'));
    await finish(t);
  });

  testWidgets('settings: what was read goes back, blanks as null', (t) async {
    signIn();
    final settings = {
      'name': 'Karachi Grill',
      'legal_name': null,
      'description': null,
      'cuisines': ['BBQ', 'Karahi'],
      'phone_e164': '+923001234567',
      'email': 'hello@example.com',
      'address_line1': '12 Khayaban-e-Ittehad',
      'address_line2': null,
      'area': 'DHA Phase 6',
      'city': 'Karachi',
      'postal_code': '75500',
      'latitude': 24.8,
      'longitude': 67.06,
      'prep_time_minutes': 20,
      'auto_accept_orders': false,
      'delivery_fee': 60,
      'packaging_fee': 20.5,
      'min_order_amount': 300,
      'delivery_radius_km': null,
      'delivery_radius_default_km': 5,
      'logo_url': null,
      'cover_url': null,
      'currency': 'PKR',
    };
    final api = FakeApi({
      'GET /outlets/r1/settings': {'data': settings},
      'PUT /outlets/r1/settings': {'data': settings},
    })..install();
    await openScreen(t, () => const OutletSettingsScreen(),
        arguments: 'r1', binding: OutletBinding(OutletSettingsController.new));
    await shot(t, 'settings');
    await t.enterText(box('Cuisines'), 'BBQ, , Karahi , Rolls');
    await tapInView(t, find.text('Save settings'));
    final body = api.last('PUT').body as Map;
    expect(body['cuisines'], ['BBQ', 'Karahi', 'Rolls']);
    expect(body['legal_name'], isNull);
    expect(body['prep_time_minutes'], 20);
    expect(body['packaging_fee'], 20.5);
    expect(body['delivery_radius_km'], isNull);
    expect(body['phone_e164'], '+923001234567');
    // The pin isn't edited here, so it must not be sent.
    expect(body.containsKey('latitude'), isFalse);
    await finish(t);
  });

  testWidgets('team: no changing yourself, and invites start as staff',
      (t) async {
    signIn();
    final api = FakeApi({
      'GET /outlets/r1/staff': {
        'data': [
          {
            'id': 'u1',
            'name': 'Sana Malik',
            'email': 'sana@example.com',
            'role': 'owner',
            'role_label': 'Owner',
            'can_sign_in': true,
            'is_you': true
          },
          {
            'id': 'u2',
            'name': '',
            'email': 'bilal@example.com',
            'role': 'staff',
            'role_label': 'Staff',
            'can_sign_in': false,
            'is_you': false
          }
        ],
        'meta': {
          'roles': [
            {'value': 'owner', 'label': 'Owner', 'abilities': []},
            {'value': 'manager', 'label': 'Manager', 'abilities': []},
            {'value': 'staff', 'label': 'Staff', 'abilities': []}
          ]
        }
      },
      'PUT /outlets/r1/staff/u2': {'message': 'ok'},
      'POST /outlets/r1/staff': {
        'message': 'Invited c@example.com. They need a password set before '
            'they can sign in.',
        'data': {'id': 'u3'}
      },
    })..install();
    await openScreen(t, () => const TeamScreen(),
        arguments: 'r1', binding: OutletBinding(TeamController.new));
    await shot(t, 'team');
    await t.tap(find.text('Sana Malik (you)'));
    await settle(t);
    expect(find.text('Remove from this outlet'), findsNothing);
    await t.tap(find.text('bilal@example.com'));
    await settle(t);
    await t.tap(find.text('Manager'));
    await settle(t);
    expect(api.last('PUT').body, {'role': 'manager'});
    await finish(t);

    await t.tap(find.text('Invite'));
    await settle(t);
    await t.enterText(box('Email'), 'c@example.com');
    await shot(t, 'invite');
    await t.ensureVisible(find.widgetWithText(ElevatedButton, 'Invite'));
    await settle(t);
    await t.tap(find.widgetWithText(ElevatedButton, 'Invite'));
    await settle(t);
    expect((api.last('POST').body as Map)['role'], 'staff');
    expect(find.textContaining('They need a password'), findsOneWidget);
    await finish(t);
  });

  testWidgets('account: a new email asks for the password', (t) async {
    signIn();
    final api = FakeApi({
      'PUT /auth/me': {'data': {}},
      'PUT /auth/me/password': http.Response(
          '{"message":"Wrong","errors":{"current_password":["That is not your current password."]}}',
          422),
    })..install();
    await openScreen(t, () => const AccountScreen(),
        binding: BindingsBuilder(() => Get.lazyPut(AccountController.new)));
    expect(find.text('Your password, to change the email'), findsNothing);
    await t.tap(find.text('Save'));
    await settle(t);
    expect(api.last('PUT').body, {'first_name': 'Sana', 'last_name': 'Malik'});
    await finish(t);
    await t.enterText(box('Email'), 'new@example.com');
    await settle(t);
    await t.enterText(
        box('Your password, to change the email'), 'secret-pass');
    await shot(t, 'account');
    await tapInView(t, find.text('Save'));
    expect((api.last('PUT').body as Map)['current_password'], 'secret-pass');
    await finish(t);

    await tapInView(t, find.text('Change password'));
    await t.enterText(box('Current password'), 'nope');
    await t.enterText(box('New password'), 'longenough');
    await t.enterText(box('New password again'), 'longenough');
    await t.tap(find.widgetWithText(ElevatedButton, 'Change password'));
    await settle(t);
    expect(find.text('That is not your current password.'), findsOneWidget);
    expect(find.text('New password again'), findsOneWidget); // still here
    await finish(t);
  });

  testWidgets('forgotten password: email, then code', (t) async {
    final api = FakeApi({
      'POST /auth/password/forgot': {'message': 'ok'},
    })..install();
    await openScreen(t, () => const ForgotPasswordScreen(),
        binding: BindingsBuilder(() => Get.lazyPut(ForgotPasswordController.new)));
    await t.tap(find.text('Send the code'));
    await settle(t);
    expect(api.sent, isEmpty);
    await t.enterText(find.byType(TextFormField), 'sana@example.com');
    await t.tap(find.text('Send the code'));
    await settle(t);
    expect(api.last('POST').body, {'email': 'sana@example.com'});
    expect(find.text('Code from the email'), findsOneWidget);
    await shot(t, 'forgot');
  });

  testWidgets('sign-up: sent, then shows its status', (t) async {
    final api = FakeApi({
      'GET /auth/otp': {
        'data': {'customer': false, 'restaurant': false, 'rider': false}
      },
      'GET /business-types': {
        'data': [
          {'value': 'restaurant', 'label': 'Restaurant'}
        ]
      },
      'POST /registrations': {
        'data': {
          'id': 'reg1',
          'business_name': 'Karachi Grill',
          'status': 'under_review'
        },
        'token': 't'
      },
    })..install();
    await openScreen(t, () => const SignUpScreen(),
        binding: BindingsBuilder(() => Get.lazyPut(SignUpController.new)));
    await StorageService.instance.init();
    await shot(t, 'sign_up');
    await t.enterText(box('Business name'), 'Karachi Grill');
    await t.tap(find.text('Choose one'));
    await settle(t);
    await t.tap(find.text('Restaurant').last);
    await settle(t);
    await t.enterText(box('Your first name'), 'Sana');
    await t.enterText(box('Your last name'), 'Malik');
    await t.enterText(box('Mobile number'), '0300 1234567');
    await t.scrollUntilVisible(find.text('Send application'), 200,
        scrollable: find.byType(Scrollable).first);
    await t.enterText(box('Email'), 'sana@example.com');
    await t.enterText(box('Choose a password'), 'longenough');
    await tapInView(t, find.text('Send application'));
    final body = api.last('POST').body as Map;
    expect(body['phone'], '+923001234567');
    expect(body['business_type'], 'restaurant');
    expect(find.text('We’re looking at it'), findsOneWidget);
    expect(StorageService.instance.registrationId, 'reg1');
    await shot(t, 'application');
  });

  testWidgets('sign-up goes to the web while phones are checked by SMS',
      (t) async {
    FakeApi({
      'GET /auth/otp': {
        'data': {'restaurant': true}
      },
      'GET /business-types': {'data': []},
    }).install();
    await openScreen(t, () => const SignUpScreen(),
        binding: BindingsBuilder(() => Get.lazyPut(SignUpController.new)));
    expect(find.text('Continue on the web'), findsOneWidget);
    expect(find.text('Send application'), findsNothing);
  });

  testWidgets('login and outlet menu draw without overflow', (t) async {
    signIn(outlet: {
      'last_payout': {
        'id': 'p',
        'net_payable': -120,
        'currency': 'PKR',
        'status': 'carried_forward',
        'status_label': 'Added to next payout',
        'period_label': '14 to 20 Dec 2026'
      }
    });
    await openScreen(t, () => const LoginScreen(), binding: LoginBinding());
    await shot(t, 'login');
    expect(find.text('Sell on Hungeri'), findsOneWidget);
    Get.offNamed('/');
    await settle(t);
  });

  testWidgets('outlet menu for an owner', (t) async {
    signIn(outlet: {
      'last_payout': {
        'id': 'p',
        'net_payable': -120,
        'currency': 'PKR',
        'status': 'carried_forward',
        'status_label': 'Added to next payout',
        'period_label': '14 to 20 Dec 2026'
      }
    });
    await openScreen(t, () => const OutletScreen(outletId: 'r1'));
    await shot(t, 'outlet');
    expect(find.text('Settings'), findsOneWidget);
    expect(find.text('- Rs 120.0'), findsOneWidget);
  });

  testWidgets('dashboard leads to the outlet', (t) async {
    signIn();
    final user = SessionService.instance.user.value!;
    FakeApi({
      'GET /me': {
        'data': {
          ...user.toJson(),
          'totals': {'orders': 5, 'gross': 9000, 'you_earn': 7000, 'currency': 'PKR'},
          'outlets': [
            {
              'id': 'r1',
              'name': 'Karachi Grill',
              'status': 'live',
              'my_role': 'owner',
              'abilities': ownerAbilities,
              'currency': 'PKR',
              'is_open': true
            }
          ]
        }
      },
      'GET /notifications': {'data': []},
      'GET /notifications/unread-count': {
        'data': {'unread': 2}
      },
    }).install();
    for (final c in ['dexterous.com/flutter/local_notifications', 'pusher_channels_flutter']) {
      t.binding.defaultBinaryMessenger.setMockMethodCallHandler(
          MethodChannel(c), (_) async => null);
    }
    await openScreen(t, () => const HomeScreen(), binding: HomeBinding());
    await shot(t, 'home');
    await t.scrollUntilVisible(find.text('Manage outlet'), 200,
        scrollable: find.byType(Scrollable).first);
    expect(find.text('Manage outlet'), findsOneWidget);
    await shot(t, 'home_bottom');
    Get.delete<HomeController>(force: true);
    await t.pumpWidget(const SizedBox());
    await finish(t);
  });
}
