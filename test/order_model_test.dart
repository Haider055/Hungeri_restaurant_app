import 'package:devstine_merchant/models/menu_item_model.dart';
import 'package:devstine_merchant/controllers/LoginController.dart';
import 'package:devstine_merchant/models/notification_model.dart';
import 'package:devstine_merchant/models/order_model.dart';
import 'package:devstine_merchant/utils/formatters.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  // The order.updated payload from "Hungeri live updates".
  const docPayload = {
    'id': '01M4VAMX7KMAFZNS8DVV5P3FG3',
    'code': 'HG-TKS3HK',
    'status': 'picked_up',
    'previous_status': 'ready',
    'type': 'delivery',
    'total': 1500,
    'currency_code': 'PKR',
    'restaurant': {'id': '01M2DKR644SP7V6158MG7BS88N', 'name': 'Pizza Club'},
    'placed_at': '2026-10-13T19:01:12+00:00',
    'promised_at': '2026-10-13T19:26:00+00:00',
    'rider_name': 'Imran',
  };

  test('parses the documented order payload', () {
    final o = OrderModel.fromJson(Map<String, dynamic>.from(docPayload));
    expect(o.status, OrderStatus.pickedUp);
    expect(o.previousStatus, OrderStatus.ready);
    expect(o.displayCode, 'HG-TKS3HK');
    expect(o.riderName, 'Imran');
    expect(o.restaurantName, 'Pizza Club');
    expect(money(o.total, o.currency), 'Rs 1500.0'); // rupees
    expect(o.placedAt.isUtc, isFalse);
    expect(o.nextStep, isNull); // the rider marks a delivery delivered
  });

  test('unknown status does not crash', () {
    final o = OrderModel.fromJson({'id': 1, 'status': 'something_new'});
    expect(o.status, OrderStatus.unknown);
    expect(o.nextStep, isNull);
  });

  test('fallback flow without allowed_next (Operations API §2)', () {
    OrderStep? next(String status, [String type = 'delivery']) =>
        OrderModel.fromJson({'id': 'x', 'status': status, 'type': type})
            .nextStep;
    expect(next('pending'), isNull); // accept / reject instead
    expect(next('accepted')?.to, OrderStatus.preparing);
    expect(next('preparing')?.to, OrderStatus.ready);
    // Delivery: the rider marks picked_up and delivered.
    expect(next('ready'), isNull);
    expect(next('picked_up'), isNull);
    // Pickup: the restaurant does every step.
    expect(next('ready', 'pickup')?.to, OrderStatus.pickedUp);
    expect(next('picked_up', 'pickup')?.to, OrderStatus.delivered);
    expect(next('delivered', 'pickup'), isNull);
  });

  test('allowed_next decides the button', () {
    final o = OrderModel.fromJson({
      'id': 'x',
      'status': 'preparing',
      'type': 'delivery',
      'allowed_next': ['ready', 'cancelled'],
    });
    expect(o.nextStep?.to, OrderStatus.ready);
    expect(o.nextStep?.waiting, isFalse);
    expect(o.canCancel, isTrue);

    final done = OrderModel.fromJson({
      'id': 'y',
      'status': 'ready',
      'type': 'delivery',
      'allowed_next': <String>[],
    });
    expect(done.nextStep, isNull);
    expect(done.canCancel, isFalse);
  });

  test('a delivery waits for a rider before cooking', () {
    final o = OrderModel.fromJson({
      'id': 'x',
      'status': 'accepted',
      'type': 'delivery',
      'waiting_for': 'rider',
      'allowed_next': ['cancelled'],
    });
    expect(o.isWaitingForRider, isTrue);
    expect(o.nextStep?.waiting, isTrue); // shown, not tappable
    expect(o.nextStep?.label, 'Waiting for a rider');
    expect(o.canCancel, isTrue);
  });

  test('prep_minutes is read from the order', () {
    expect(
        OrderModel.fromJson({'id': 'x', 'prep_minutes': 20}).preparationMinutes,
        20);
  });

  test('parses the documented notification payload', () {
    final n = NotificationModel.fromJson({
      'id': '9b1c2f3e-6a77-4c1d-9d0e-2f6b8a1c4e55',
      'type': 'OrderCancelledByCustomer',
      'order_id': '01M4VAMX7KMAFZNS8DVV5P3FG3',
      'outlet_id': '01M2DKR644SP7V6158MG7BS88N',
      'title': 'Order cancelled',
      'body': 'The customer cancelled HG-TKS3HK.',
    });
    expect(n.type, 'OrderCancelledByCustomer');
    expect(n.orderId, '01M4VAMX7KMAFZNS8DVV5P3FG3');
    expect(n.outletId, '01M2DKR644SP7V6158MG7BS88N');
  });

  test('parses a real order from GET /orders/{id} (customer app)', () {
    final o = OrderModel.fromJson({
      'id': '01M5TEKHXR9TKCXE2DX6ZH3X8Q',
      'code': 'HG-NMBC4N',
      'restaurant': {'id': '01M2K4JS6HNEV1JESTBY0MH0DZ', 'name': 'Pizza Club'},
      'type': 'delivery',
      'status': 'rejected',
      'status_label': 'Rejected',
      'is_final': true,
      'payment_method': 'cash',
      'payment_status': 'pending',
      'currency': 'PKR',
      'subtotal': 800,
      'discount_total': 0,
      'delivery_fee': 0,
      'packaging_fee': 0,
      'total': 800,
      'customer_name': 'Haider',
      'delivery_address': 'Street 6, Sargodha',
      'notes': null,
      'preparation_minutes': null,
      'placed_at': '2026-10-25T21:14:00+00:00',
      'promised_at': null,
      'scheduled_for': null,
      'is_scheduled': false,
      'cancelled_at': '2026-10-25T21:14:23+00:00',
      'cancelled_by': 'vendor',
      'cancellation_reason': 'Items out of stock',
      'rider': null,
      'items': [
        {
          'name': 'chiken tikka',
          'unit_price': 200,
          'quantity': 4,
          'line_total': 800,
          'notes': null,
          'options': [],
        }
      ],
    });
    expect(o.status, OrderStatus.rejected);
    expect(o.inPastTab, isTrue);
    expect(o.customerName, 'Haider');
    expect(o.address, 'Street 6, Sargodha');
    expect(o.isCashToCollect, isTrue);
    expect(o.cancelledBy, 'vendor');
    expect(o.cancellationReason, 'Items out of stock');
    expect(o.cancelledAt, isNotNull);
    expect(o.riderName, isNull);
    expect(o.totalItems, 4);
    expect(o.items.single.total, 800.0);
    expect(money(o.items.single.unitPrice, o.currency), 'Rs 200.0');
    expect(money(o.total, o.currency), 'Rs 800.0');
  });

  test('unknown status uses is_final for the tab', () {
    final o = OrderModel.fromJson(
        {'id': 'x', 'status': 'refunded', 'is_final': true});
    expect(o.inPastTab, isTrue);
    expect(o.inActiveTab, isFalse);
  });

  test('API money is rupees, shown as sent (1070.0)', () {
    expect(parseMoney(3224), 3224.0); // the doc's own example
    expect(parseMoney(1560), 1560.0); // JSON drops the trailing .0
    expect(parseMoney(143.94), 143.94); // a percentage discount
    expect(parseMoney('90.5'), 90.5);
    expect(parseMoney(null), isNull);
    expect(money(90), 'Rs 90.0');
    expect(money(1070), 'Rs 1070.0'); // the user's example
    expect(money(143.94), 'Rs 143.94');
    expect(money(1500.5), 'Rs 1500.5');
    final o = OrderModel.fromJson({'id': 'x', 'total': 90});
    expect(money(o.total, o.currency), 'Rs 90.0');
  });

  // GET /vendor/outlets/{outlet}/orders/{order}, from "One order, as all
  // three apps receive it" (21 Nov 2026).
  test('parses the documented vendor order detail', () {
    final o = OrderModel.fromJson({
      'id': '01M7ZQBRFHRDMT9633W3Z4A0CX',
      'code': 'HG-RX995U',
      'type': 'delivery',
      'status': 'pending',
      'status_label': 'New',
      'is_active': true,
      'is_final': false,
      'allowed_next': ['accepted', 'rejected'],
      'waiting_for': null,
      'payment_method': 'cash',
      'payment_status': 'pending',
      'currency': 'PKR',
      'subtotal': 2980,
      'discount_total': 0,
      'delivery_fee': 60,
      'packaging_fee': 20,
      'tax_total': 149,
      'total': 3224,
      'commission_rate': 15,
      'commission_amount': 447,
      'you_earn': 2553,
      'customer': {'name': 'Ayesha Khan', 'phone': '0300 1234567'},
      'delivery_address': 'House 14, Street 3, Satellite Town, Sargodha',
      'notes': 'Ring the bell twice.',
      'item_count': 2,
      'waiting_minutes': 0,
      'is_late': false,
      'preparation_minutes': null,
      'placed_at': '2026-11-21T18:54:38+00:00',
      'rider': null,
      'items': [
        {
          'name': 'Chicken Fajita Pizza (Large)',
          'unit_price': 1490,
          'quantity': 2,
          'line_total': 2980,
          'notes': null,
          'options': [],
        }
      ],
      'events': [],
      'review': null,
    });
    expect(o.status.isNew, isTrue);
    expect(o.statusLabel, 'New');
    expect(money(o.total, o.currency), 'Rs 3224.0');
    expect(money(o.subtotal!, o.currency), 'Rs 2980.0');
    expect(o.tax, 149);
    expect(o.commission, 447); // commission_amount
    expect(o.commissionRate, 15); // percentage points, not money
    expect(o.youEarn, 2553);
    expect(o.customerName, 'Ayesha Khan');
    expect(o.customerPhone, '0300 1234567');
    expect(o.isCashToCollect, isTrue);
    expect(o.totalItems, 2);
    expect(o.items.single.unitPrice, 1490);
    expect(o.waitingMinutes, 0);
    expect(o.isLate, isFalse);
    expect(o.canCancel, isFalse); // pending: accept / reject only
  });

  test('rider object and lateness from the server', () {
    final o = OrderModel.fromJson({
      'id': 'x',
      'status': 'preparing',
      'is_late': true,
      'tax_percent': 5,
      'platform_fee': 15,
      'rider': {
        'name': 'Bilal Ahmed',
        'phone': '+923012345678',
        'location': {'latitude': 32.081, 'longitude': 72.673, 'at': null},
      },
    });
    expect(o.riderName, 'Bilal Ahmed');
    expect(o.riderPhone, '+923012345678');
    expect(o.isLateAt(DateTime.now()), isTrue); // no promised_at needed
    expect(o.taxPercent, 5);
    expect(o.platformFee, 15);
  });

  test('login phone is normalised to +92', () {
    for (final raw in [
      '03001234567',
      '0300 1234567',
      '3001234567',
      '+923001234567',
      '923001234567',
      '0300-1234567',
    ]) {
      expect(LoginController.normalizePkPhone(raw), '+923001234567', reason: raw);
    }
    expect(LoginController.normalizePkPhone('12345'), isNull);
    expect(LoginController.normalizePkPhone('04235761234'), isNull); // landline
  });

  test('menu dish: rupees, compare_at_price, availability (API Reference §5)',
      () {
    final d = MenuItemModel.fromJson({
      'id': '01J',
      'name': 'Chicken Karahi',
      'price': 1200,
      'compare_at_price': 1500,
      'available': false,
      'available_again_at': '2026-11-15T10:30:00+00:00',
    });
    expect(money(d.price), 'Rs 1500.0'); // struck-through "was" price
    expect(money(d.discountPrice!), 'Rs 1200.0'); // what customers pay
    expect(d.hasDiscount, isTrue);
    expect(d.isAvailable, isFalse);
    expect(d.availableAgainAt, isNotNull);

    final plain =
        MenuItemModel.fromJson({'id': 2, 'name': 'Naan', 'price': 60});
    expect(money(plain.price), 'Rs 60.0');
    expect(plain.hasDiscount, isFalse);
    expect(plain.isAvailable, isTrue);
  });
}
