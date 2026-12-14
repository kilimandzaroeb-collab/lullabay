import 'package:flutter_test/flutter_test.dart';
import 'package:lullabay/data/services/calendar_notification_service.dart';

void main() {
  test('identyfikator powiadomienia jest stabilny i dodatni', () {
    final first =
        CalendarNotificationService.notificationIdForEventId('event-123');
    final second =
        CalendarNotificationService.notificationIdForEventId('event-123');
    final other =
        CalendarNotificationService.notificationIdForEventId('event-124');

    expect(first, second);
    expect(first, inInclusiveRange(0, 0x7fffffff));
    expect(other, isNot(first));
  });
}
