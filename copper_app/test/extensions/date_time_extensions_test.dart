import 'package:copper_app/extensions/date_time_extensions.dart';
import 'package:flutter_test/flutter_test.dart';

// Actual behavior: the hour is NOT converted to 12-hour time. It is printed as
// a zero-padded 24-hour value followed by an AM/PM suffix (hour >= 12 => PM).
// Output format: 'yyyy-MM-dd \n HH:mm PERIOD'.
void main() {
  group('DateTimeExtensions.formattedDateTime', () {
    test('formats midnight as 00:00 AM', () {
      expect(DateTime(2024, 5, 17).formattedDateTime, '2024-05-17 \n 00:00 AM');
    });

    test('formats noon as 12:00 PM', () {
      expect(DateTime(2024, 5, 17, 12).formattedDateTime, '2024-05-17 \n 12:00 PM');
    });

    test('formats 23:59 with 24-hour hour and PM suffix', () {
      expect(DateTime(2024, 12, 31, 23, 59).formattedDateTime, '2024-12-31 \n 23:59 PM');
    });

    test('zero-pads single-digit month, day, hour and minute', () {
      expect(DateTime(2024, 1, 2, 3, 4).formattedDateTime, '2024-01-02 \n 03:04 AM');
    });

    test('zero-pads a year below 1000 to four digits', () {
      expect(DateTime(999, 1, 1, 1, 1).formattedDateTime, '0999-01-01 \n 01:01 AM');
    });
  });
}
