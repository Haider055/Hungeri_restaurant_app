import 'package:devstine_merchant/controllers/load_controller.dart';
import 'package:devstine_merchant/models/menu_item_model.dart';
import 'package:devstine_merchant/models/notification_model.dart';
import 'package:devstine_merchant/models/order_model.dart';
import 'package:devstine_merchant/models/outlet_status_model.dart';
import 'package:devstine_merchant/services/push_service.dart';
import 'package:devstine_merchant/utils/formatters.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('the size ordered is shown once', () {
    OrderItemModel item(String name, String? variant) =>
        OrderItemModel.fromJson(
            {'name': name, 'variant': variant, 'quantity': 1, 'line_total': 5});
    expect(item('Fajita Pizza', 'Large').title, 'Fajita Pizza (Large)');
    expect(item('Fajita Pizza (Large)', 'Large').title, 'Fajita Pizza (Large)');
    expect(item('Naan', null).title, 'Naan');
  });

  test('an unanswered order Hungeri cancelled reads in words', () {
    final o = OrderModel.fromJson({
      'id': 'x',
      'status': 'cancelled',
      'cancelled_by': 'platform',
      'cancellation_reason': 'no_response',
      'cancellation_reason_label': 'Restaurant did not respond',
      'delivery_failed': false,
      'events': [
        {
          'from': 'pending',
          'to': 'cancelled',
          'description': 'Cancelled',
          'note': null,
          'at': '2026-12-31T10:00:00+00:00'
        }
      ],
    });
    expect(o.cancellationReason, 'Restaurant did not respond');
    expect(o.cancelledByLabel, 'Hungeri');
    expect(o.events.single.description, 'Cancelled');
  });

  test('a failed delivery is flagged', () {
    final o = OrderModel.fromJson({
      'id': 'x',
      'status': 'cancelled',
      'delivery_failed': true,
      'cancellation_reason': 'customer_refused',
    });
    expect(o.deliveryFailed, isTrue);
    expect(o.cancellationReason, 'Customer Refused'); // no label: still words
  });

  test('reminder pushes are told apart from the first alert', () {
    expect(PushService.isReminder({'type': 'new_order', 'reminder': '1'}),
        isTrue);
    expect(PushService.isReminder({'type': 'new_order'}), isFalse);
  });

  test('every way an order ends without the restaurant raises an alert', () {
    bool ended(String type) =>
        NotificationModel.fromJson({'id': '1', 'type': type}).isOrderEnded;
    expect(ended('OrderClosedByHungeri'), isTrue);
    expect(ended('OrderCancelledByCustomer'), isTrue);
    expect(ended('OutletUpdated'), isFalse);
  });

  test('dish availability labels', () {
    MenuItemModel dish(Map<String, dynamic> j) =>
        MenuItemModel.fromJson({'id': 'd', 'name': 'Pizza', 'price': 1, ...j});
    expect(dish({'is_available': true}).availabilityLabel, 'Available');
    expect(dish({'is_available': true, 'is_served_now': false})
        .availabilityLabel, 'Not served now');
    expect(
        dish({'is_available': false, 'availability_note': 'Sold out'})
            .availabilityLabel,
        'Sold out');
    // The note's clock is UTC, so it is not repeated to someone in Karachi.
    expect(
        dish({'is_available': false, 'availability_note': 'Back at 13:30'})
            .availabilityLabel,
        'Off for now');
    final sized = dish({
      'is_available': false,
      'price_is_from': true,
      'variants': [
        {'id': 'v', 'name': 'Large', 'price': 620.5, 'is_available': false}
      ],
    });
    expect(sized.availabilityLabel, 'All sizes off');
    expect(sized.variants.single.price, 620.5);
  });

  test('outlet status', () {
    final s = OutletStatusModel.fromJson({
      'status': 'live',
      'is_accepting_orders': false,
      'is_open_now': false,
      'closed_reason': 'Paused until 15:30.',
      'next_opening_at': '2026-09-28T15:30:00+05:00',
    });
    expect(s.canSwitch, isTrue);
    expect(s.nextOpeningAt!.toUtc(), DateTime.utc(2026, 9, 28, 10, 30));
  });

  test('paging and signed money', () {
    final p = Paged.fromJson({
      'data': [
        {'id': '1'}
      ],
      'meta': {'current_page': 2, 'last_page': 5}
    }, (j) => j['id']);
    expect(p.items, ['1']);
    expect(p.page, 2);
    expect(p.lastPage, 5);
    expect(signedMoney(-250), '- Rs 250.0');
    expect(signedMoney(1070), 'Rs 1070.0');
  });
}
