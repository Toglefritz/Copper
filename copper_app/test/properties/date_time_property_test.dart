import 'package:copper_app/extensions/date_time_extensions.dart';
import 'package:flutter_test/flutter_test.dart' show equals, expect, matches;
import 'package:kiri_check/kiri_check.dart';

const int _iterations = 100;

/// Generates local [DateTime]s with years 1..9999 and valid months, days, hours, and minutes.
Arbitrary<DateTime> _dateTime() => combine6(
      integer(min: 1, max: 9999),
      integer(min: 1, max: 12),
      integer(min: 1, max: 31),
      integer(min: 0, max: 23),
      integer(min: 0, max: 59),
      integer(min: 0, max: 59),
    ).map(((int, int, int, int, int, int) t) {
      // Clamp the day to the number of days in the month so the date stays valid.
      final int daysInMonth = DateTime(t.$1, t.$2 + 1, 0).day;
      final int day = t.$3 > daysInMonth ? daysInMonth : t.$3;
      return DateTime(t.$1, t.$2, day, t.$4, t.$5, t.$6);
    });

String _pad(int value, int width) => value.toString().padLeft(width, '0');

void main() {
  property(
    'Feature: copper_app_tests, Property 6: formattedDateTime is well formed',
    () {
      forAll(
        _dateTime(),
        (DateTime dateTime) {
          final String formatted = dateTime.formattedDateTime;

          expect(formatted, matches(RegExp(r'^\d{4}-\d{2}-\d{2} \n \d{2}:\d{2} (AM|PM)$')));

          final String expectedPeriod = dateTime.hour >= 12 ? 'PM' : 'AM';
          final String expected = '${_pad(dateTime.year, 4)}-${_pad(dateTime.month, 2)}-${_pad(dateTime.day, 2)} \n '
              '${_pad(dateTime.hour, 2)}:${_pad(dateTime.minute, 2)} $expectedPeriod';
          expect(formatted, equals(expected));
        },
        maxExamples: _iterations,
      );
    },
  );
}
