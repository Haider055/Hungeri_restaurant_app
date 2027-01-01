import 'package:devstine_merchant/bindings/initial_binding.dart';
import 'package:devstine_merchant/controllers/OrdersController.dart';
import 'package:devstine_merchant/controllers/order_history_controller.dart';
import 'package:devstine_merchant/models/order_model.dart';
import 'package:devstine_merchant/screens/menu_screen.dart';
import 'package:devstine_merchant/screens/order_detail_screen.dart';
import 'package:devstine_merchant/screens/order_history_screen.dart';
import 'package:devstine_merchant/screens/orders_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';

import 'support/harness.dart';

Map<String, dynamic> order(String status, [Map<String, dynamic> more = const {}]) => {
      'id': 'o-$status',
      'code': 'HG-TKS3HK',
      'type': 'delivery',
      'status': status,
      'status_label': status,
      'is_active': !['cancelled', 'delivered', 'rejected'].contains(status),
      'is_final': ['cancelled', 'delivered', 'rejected'].contains(status),
      'allowed_next': status == 'pending' ? ['accepted', 'rejected'] : [],
      'payment_method': 'cash',
      'payment_status': 'pending',
      'currency': 'PKR',
      'subtotal': 2980,
      'discount_total': 1490,
      'total': 1734,
      'commission_rate': 0,
      'commission_amount': 120,
      'you_earn': 1370,
      'customer': {'name': 'Ayesha Khan', 'phone': '+923001234567'},
      'item_count': 2,
      'placed_at': DateTime.now()
          .subtract(const Duration(minutes: 7))
          .toUtc()
          .toIso8601String(),
      'items': [
        {
          'name': 'Chicken Fajita Pizza',
          'variant': 'Large',
          'unit_price': 1490,
          'quantity': 2,
          'line_total': 2980,
          'options': [
            {'group': 'Extras', 'name': 'Extra cheese', 'price_delta': 0}
          ],
        }
      ],
      ...more,
    };

const status = {
  'data': {
    'status': 'live',
    'is_accepting_orders': true,
    'is_open_now': true,
    'closed_reason': null,
    'next_opening_at': null,
  }
};

void main() {
  setUpAll(loadFonts);

  testWidgets('board: size, waiting warning and pausing orders', (t) async {
    final api = FakeApi({
      'GET /outlets/r1/orders/live': {
        'data': [order('pending')]
      },
      'GET /outlets/r1/orders/history': {'data': []},
      'GET /outlets/r1/status': status,
      'POST /outlets/r1/open-for-orders': {
        'data': {
          ...status['data']!,
          'is_accepting_orders': false,
          'is_open_now': false,
          'closed_reason': 'Paused until 15:30.',
          'next_opening_at': '2026-12-31T15:30:00+05:00',
        }
      },
    })..install();
    await openScreen(t, () => const OrdersScreen(),
        arguments: 'r1', binding: OrdersBinding());
    expect(find.text('2x Chicken Fajita Pizza (Large)'), findsOneWidget);
    expect(find.textContaining('Waiting 7 min'), findsOneWidget);
    await shot(t, 'board');

    await t.tap(find.byType(Switch));
    await settle(t);
    await t.tap(find.text('30 minutes'));
    await settle(t);
    expect(api.last('POST').body, {'open': false, 'minutes': 30});
    expect(find.text('New orders paused'), findsOneWidget);
    await finish(t);
    await t.pumpWidget(const SizedBox());
  });

  testWidgets('order detail: banded commission and who cancelled', (t) async {
    FakeApi({
      'GET /outlets/r1/orders/live': {'data': []},
      'GET /outlets/r1/orders/history': {'data': []},
      'GET /outlets/r1/orders/o-cancelled': {
        'data': order('cancelled', {
          'cancelled_by': 'platform',
          'cancellation_reason': 'no_response',
          'cancellation_reason_label': 'Restaurant did not respond',
        })
      },
    }).install();
    await openScreen(t, () => const OrderDetailScreen(),
        arguments: const OrderRef(outletId: 'r1', orderId: 'o-cancelled'),
        binding: BindingsBuilder(() {
      Get.put(OrdersController('r1'));
      OrderDetailBinding().dependencies();
    }));
    expect(find.text('By Hungeri: Restaurant did not respond'), findsOneWidget);
    await shot(t, 'detail');
    await t.scrollUntilVisible(find.text('Hungeri commission'), 200);
    expect(find.text('Hungeri commission'), findsOneWidget); // no "(0%)"
    await t.pumpWidget(const SizedBox());
    await finish(t);
  });

  testWidgets('history: search and filter reach the server', (t) async {
    final api = FakeApi({
      'GET /outlets/r1/orders/history': {
        'data': [
          order('delivered'),
          order('cancelled', {'delivery_failed': true})
        ],
        'meta': {'current_page': 1, 'last_page': 1}
      },
    })..install();
    await openScreen(t, () => const OrderHistoryScreen(),
        arguments: 'r1', binding: OutletBinding(OrderHistoryController.new));
    expect(find.text('Delivery failed'), findsOneWidget);
    await shot(t, 'history');
    await t.tap(find.text('Rejected'));
    await t.enterText(find.byType(TextField), 'Ayesha');
    await settle(t);
    expect(api.sent.last.query,
        {'q': 'Ayesha', 'status': 'rejected', 'per_page': '25', 'page': '1'});
  });

  testWidgets('menu: one size, and several dishes at once', (t) async {
    Map<String, dynamic> dish(String id, String name, [Map<String, dynamic> more = const {}]) => {
          'id': id,
          'name': name,
          'price': 620,
          'is_available': true,
          'is_served_now': true,
          ...more
        };
    final pizza = dish('d1', 'Fajita Pizza', {
      'price_is_from': true,
      'variants': [
        {'id': 'v1', 'name': 'Small', 'price': 620, 'is_available': true},
        {'id': 'v2', 'name': 'Large', 'price': 1490, 'is_available': true},
      ],
    });
    final api = FakeApi({
      'GET /outlets/r1/menu': {
        'data': [
          {'id': 's1', 'name': 'Popular', 'items': [pizza]},
          {'id': 's2', 'name': 'Pizza', 'items': [pizza, dish('d2', 'Naan')]},
        ]
      },
      'POST /outlets/r1/menu/items/d1/variants/v2/availability': {
        'data': {
          ...pizza,
          'variants': [
            {'id': 'v1', 'name': 'Small', 'price': 620, 'is_available': true},
            {'id': 'v2', 'name': 'Large', 'price': 1490, 'is_available': false},
          ],
        }
      },
      'POST /outlets/r1/menu/items/d1/variants/v1/availability': {'data': pizza},
      'POST /outlets/r1/menu/availability': {'data': {'applied': 2, 'unknown': []}},
    })..install();
    await openScreen(t, () => const MenuScreen(),
        arguments: 'r1', binding: MenuBinding());
    await shot(t, 'menu');
    await t.tap(find.byType(Switch).at(2)); // Large, in the first section
    await settle(t);
    await t.tap(find.text('1 hour'));
    await settle(t);
    expect(api.last('POST').body, {'available': false, 'minutes': 60});
    // Listed twice: both copies change.
    expect(t.widget<Switch>(find.byType(Switch).at(2)).value, isFalse);
    expect(t.widget<Switch>(find.byType(Switch).at(5)).value, isFalse);

    // Back to back: a snackbar still on screen must not swallow the choice.
    Get.snackbar('Saved', 'Something', snackPosition: SnackPosition.BOTTOM);
    await settle(t);
    await t.tap(find.byType(Switch).at(1)); // Small
    await settle(t);
    await t.tap(find.text('2 hours'));
    await settle(t);
    expect(api.sent.last.path, '/outlets/r1/menu/items/d1/variants/v1/availability');
    await finish(t);

    await t.tap(find.text('Select'));
    await settle(t);
    await t.tap(find.byType(Checkbox).first);
    await t.ensureVisible(find.text('Naan'));
    await t.tap(find.byType(Checkbox).last);
    await settle(t);
    await shot(t, 'menu_select');
    await t.tap(find.text('Turn on'));
    await settle(t);
    expect(api.last('POST').body, {
      'items': ['d1', 'd2'],
      'available': true
    });
    await finish(t);
  });
}
