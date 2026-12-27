import 'package:lullabay/domain/use_cases/c8_video_project_policy.dart';
import 'package:test/test.dart';

void main() {
  group('C8VideoProjectPolicy', () {
    test('uses the local calendar date for the daily limit key', () {
      expect(
        C8VideoProjectPolicy.localDateKey(DateTime(2026, 12, 12, 23, 59)),
        '2026-12-12',
      );
    });

    test('allows only positive clips up to exactly one second', () {
      expect(
        C8VideoProjectPolicy.isValidClipDuration(
          const Duration(milliseconds: 1),
        ),
        isTrue,
      );
      expect(
        C8VideoProjectPolicy.isValidClipDuration(const Duration(seconds: 1)),
        isTrue,
      );
      expect(C8VideoProjectPolicy.isValidClipDuration(Duration.zero), isFalse);
      expect(
        C8VideoProjectPolicy.isValidClipDuration(
          const Duration(milliseconds: 1001),
        ),
        isFalse,
      );
    });

    test('uses the first birthday calendar boundary, not 365 elapsed days', () {
      final birthDate = DateTime(2025, 3, 1, 18);
      expect(
        C8VideoProjectPolicy.hasReachedFirstBirthday(
          birthDate: birthDate,
          now: DateTime(2026, 2, 28, 23, 59),
        ),
        isFalse,
      );
      expect(
        C8VideoProjectPolicy.hasReachedFirstBirthday(
          birthDate: birthDate,
          now: DateTime(2026, 3, 1),
        ),
        isTrue,
      );
      expect(
        C8VideoProjectPolicy.hasReachedFirstBirthday(
          birthDate: null,
          now: DateTime(2027, 1, 1),
        ),
        isFalse,
      );
    });

    test('normalizes February 29 to March 1 in a non-leap year', () {
      expect(
        C8VideoProjectPolicy.firstBirthdayDate(DateTime(2024, 2, 29)),
        DateTime(2025, 3, 1),
      );
    });
  });
}
