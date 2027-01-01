import 'package:devstine_merchant/bindings/initial_binding.dart';
import 'package:devstine_merchant/controllers/payouts_controller.dart';
import 'package:devstine_merchant/controllers/promotions_controller.dart';
import 'package:devstine_merchant/controllers/reports_controller.dart';
import 'package:devstine_merchant/controllers/reviews_controller.dart';
import 'package:devstine_merchant/models/payout_model.dart';
import 'package:devstine_merchant/models/promotion_model.dart';
import 'package:devstine_merchant/screens/outlet_screen.dart';
import 'package:devstine_merchant/screens/payouts_screen.dart';
import 'package:devstine_merchant/screens/promotions_screen.dart';
import 'package:devstine_merchant/screens/reports_screen.dart';
import 'package:devstine_merchant/screens/reviews_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';

import 'support/harness.dart';

Map<String, dynamic> statement(String id, [Map<String, dynamic> more = const {}]) => {
      'id': id,
      'period': '14 to 20 Dec 2026',
      'period_start': '2026-12-14',
      'period_end': '2026-12-20',
      'orders': 12,
      'gross': 24000,
      'fees': 1800,
      'tax': 3000,
      'tax_held': 0,
      'commission': 3600,
      'cash_collected': 0,
      'adjustments': -250.5,
      'adjustment_reason': 'Refunded order',
      'brought_forward': 0,
      'net_payable': 18349.5,
      'status': 'paid',
      'status_label': 'Paid',
      'paid_at': '2026-12-22T09:00:00+00:00',
      'reference': 'TRX-1',
      ...more,
    };

Map<String, dynamic> deal([Map<String, dynamic> more = const {}]) => {
      'id': 'p1',
      'name': 'Weekend special',
      'type': 'percentage',
      'value': 20,
      'value_label': '20% off',
      'code': null,
      'min_order_amount': 500,
      'max_discount_amount': 300,
      'starts_at': null,
      'ends_at': '2027-02-01T18:59:00+00:00',
      'usage_limit': null,
      'usage_count': 4,
      'is_active': true,
      'state': 'Running',
      'is_running': true,
      ...more,
    };

void main() {
  setUpAll(loadFonts);

  test('a statement is read with a count or with its orders', () {
    expect(PayoutModel.fromJson(statement('a')).figures.orders, 12);
    final p = PayoutModel.fromJson(statement('a', {
      'orders': [
        {
          'code': 'HG-1',
          'delivered_at': '2026-12-15T09:00:00+00:00',
          'payment_method': 'cash',
          'total': 1200,
          'commission': 180,
          'you_earn': 1020
        }
      ]
    }));
    expect(p.figures.orders, 1);
    expect(p.orderList.single.youEarn, 1020);
    expect(p.figures.taxToDeposit, 3000);
  });

  test('a saved deal clears what its type cannot have', () {
    final body = promotionBody(
        name: 'Two for one',
        type: PromotionType.buyOneGetOne,
        value: 20,
        maxDiscount: 300,
        code: '');
    expect(body['type'], 'buy_one_get_one');
    expect(body['value'], isNull);
    expect(body.containsKey('max_discount_amount'), isTrue);
    expect(body['max_discount_amount'], isNull);
    expect(body['code'], isNull);
  });

  testWidgets('outlet menu follows abilities', (t) async {
    signIn(abilities: [
      'orders.manage',
      'promotions.manage',
      'reviews.reply',
      'reports.view'
    ], outlet: {
      'attention': {'unanswered_reviews': 3}
    });
    await openScreen(t, () => const OutletScreen(outletId: 'r1'));
    expect(find.text('Payouts'), findsNothing);
    expect(find.text('3 waiting for a reply'), findsOneWidget);
  });

  testWidgets('payouts: below zero reads as a debt', (t) async {
    signIn();
    final api = FakeApi({
      'GET /outlets/r1/payouts': {
        'data': {
          'currency': 'PKR',
          'commission_rate': 15,
          'current_period': {
            'starts_on': '2026-12-28',
            'ends_on': '2027-01-03',
            'orders': 3,
            'gross': 4000,
            'fees': 0,
            'tax': 200,
            'tax_held': 0,
            'commission': 600,
            'cash_collected': 4000,
            'brought_forward': 0,
            'expected_payout': -600,
            'is_open': true
          },
          'statements': [
            statement('a'),
            statement('b', {
              'net_payable': -120,
              'status': 'carried_forward',
              'status_label': 'Added to next payout'
            }),
          ],
        },
        'meta': {'current_page': 1, 'last_page': 1, 'per_page': 24, 'total': 2}
      },
      'GET /outlets/r1/payouts/a': {'data': statement('a')},
    })..install();
    await openScreen(t, () => const PayoutsScreen(),
        arguments: 'r1', binding: OutletBinding(PayoutsController.new));
    expect(find.text('You owe Hungeri'), findsOneWidget);
    expect(find.text('- Rs 600.0'), findsOneWidget); // commission
    expect(find.text('Rs 600.0'), findsOneWidget); // the debt
    await shot(t, 'payouts');
    await t.scrollUntilVisible(find.text('Added to next payout').last, 200,
        scrollable: find.byType(Scrollable).first);
    expect(find.text('- Rs 120.0'), findsOneWidget);
    await t.tap(find.text('Rs 18349.5'));
    await settle(t);
    expect(api.sent.last.path, '/outlets/r1/payouts/a');
    expect(find.text('Adjustment: Refunded order'), findsOneWidget);
    expect(find.text('- Rs 250.5'), findsOneWidget);
    await shot(t, 'statement');
  });

  testWidgets('reports: period, bars and nothing accepted yet', (t) async {
    signIn();
    final api = FakeApi({
      'GET /outlets/r1/reports': {
        'data': {
          'days': 7,
          'from': '2026-12-26',
          'to': '2027-01-01',
          'currency': 'PKR',
          'totals': {
            'orders': 21,
            'delivered': 18,
            'gross': 31500,
            'commission': 4725,
            'you_earn': 24900,
            'average_basket': 1750,
            'average_prep_minutes': 22.4,
            'acceptance_rate': null
          },
          'trend': [
            for (var d = 0; d < 7; d++)
              {
                'date': DateTime(2026, 12, 26 + d).toIso8601String().split('T')[0],
                'orders': d + 1,
                'gross': d * 1500,
                'net': d * 1200
              }
          ],
          'top_items': [
            {'name': 'Chicken Tikka', 'units': 30, 'revenue': 15000}
          ],
          'lost_orders': [
            {'reason': 'no_response', 'label': 'Restaurant did not respond', 'count': 2}
          ],
        }
      },
    })..install();
    await openScreen(t, () => const ReportsScreen(),
        arguments: 'r1', binding: OutletBinding(ReportsController.new));
    expect(api.sent.last.query, {'days': '7'});
    expect(find.text('No orders yet'), findsOneWidget);
    await t.scrollUntilVisible(find.byType(SalesByDay), 200,
        scrollable: find.byType(Scrollable).last);
    await t.tapAt(t.getCenter(find.byType(SalesByDay)));
    await settle(t);
    expect(find.text('Tue 29 Dec: Rs 4500.0, 4 orders'), findsOneWidget);
    await shot(t, 'reports');
    await t.tap(find.text('30 days'));
    await settle(t);
    expect(api.sent.last.query, {'days': '30'});
  });

  testWidgets('reviews: filter and reply once', (t) async {
    signIn();
    final api = FakeApi({
      'GET /outlets/r1/reviews': {
        'data': [
          {
            'id': 'v1',
            'rating': 4,
            'comment': 'Hot and quick.',
            'photos': [],
            'items': [
              {'name': 'Naan', 'liked': true},
              {'name': 'Raita', 'liked': false}
            ],
            'customer': 'Ayesha K.',
            'order_code': 'HG-1',
            'reply': null,
            'created_at': '2026-12-30T10:00:00+00:00'
          }
        ],
        'meta': {'current_page': 1, 'last_page': 1},
        'summary': {
          'average': 4.3,
          'count': 10,
          'per_star': {'5': 6, '4': 2, '3': 1, '2': 0, '1': 1}
        }
      },
      'POST /outlets/r1/reviews/v1/reply': {
        'data': {'id': 'v1', 'reply': 'Thank you!'}
      },
    })..install();
    await openScreen(t, () => const ReviewsScreen(),
        arguments: 'r1', binding: OutletBinding(ReviewsController.new));
    await shot(t, 'reviews');
    await t.tap(find.text('Needs a reply'));
    await settle(t);
    expect(api.sent.last.query, {'answered': 'no', 'page': '1'});
    await t.tap(find.text('Reply'));
    await settle(t);
    await t.enterText(find.byType(TextFormField), 'Thank you!');
    await t.tap(find.text('Post reply'));
    await settle(t);
    expect(api.last('POST').body, {'reply': 'Thank you!'});
    expect(find.text('Post reply'), findsNothing); // the sheet closed
    expect(find.text('Thank you!'), findsOneWidget);
    expect(find.text('Reply'), findsNothing); // one reply only
    await finish(t);
  });

  testWidgets('deals: switch one off, and make a percentage one BOGO',
      (t) async {
    signIn();
    final api = FakeApi({
      'GET /outlets/r1/promotions': {
        'data': [deal()]
      },
      'POST /outlets/r1/promotions/p1/toggle': {'data': deal({'is_active': false})},
      'PUT /outlets/r1/promotions/p1': {'data': deal()},
    })..install();
    await openScreen(t, () => const PromotionsScreen(),
        arguments: 'r1', binding: OutletBinding(PromotionsController.new));
    await shot(t, 'deals');
    await t.tap(find.byType(Switch));
    await settle(t);
    expect(api.last('POST').path, '/outlets/r1/promotions/p1/toggle');

    await t.tap(find.text('Weekend special'));
    await settle(t);
    await shot(t, 'deal_form');
    await t.tap(find.text('Buy one get one'));
    await settle(t);
    await t.scrollUntilVisible(find.text('Save'), 200,
        scrollable: find.byType(Scrollable).first);
    await t.ensureVisible(find.text('Save'));
    await settle(t);
    await t.tap(find.text('Save'));
    await settle(t);
    final body = api.last('PUT').body as Map;
    expect(body['type'], 'buy_one_get_one');
    expect(body['value'], isNull);
    expect(body['max_discount_amount'], isNull);
    expect(body['min_order_amount'], 500);
    expect(body['ends_at'], '2027-02-01T18:59:00.000Z');
    expect(find.text('Edit deal'), findsNothing);
    await finish(t);
  });

  testWidgets('a refusal is shown in the server’s words', (t) async {
    signIn();
    FakeApi({}).install();
    await openScreen(t, () => const PayoutsScreen(),
        arguments: 'r1', binding: OutletBinding(PayoutsController.new));
    expect(find.textContaining('No fake for GET'), findsOneWidget);
    expect(find.text('Try again'), findsOneWidget);
    Get.reset();
  });
}
