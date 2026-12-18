import 'package:flutter_test/flutter_test.dart';
import 'package:lullabay/data/models/pregnancy_size_comparison.dart';

void main() {
  test('wybiera orientacyjne porównanie dla tygodnia ciąży', () {
    expect(PregnancySizeComparison.forWeek(3), isNull);
    expect(PregnancySizeComparison.forWeek(14)?.item, 'brzoskwinia');
    expect(PregnancySizeComparison.forWeek(40)?.item, 'arbuz');
  });

  test('po 40. tygodniu zachowuje ostatnie dostępne porównanie', () {
    expect(PregnancySizeComparison.forWeek(42)?.week, 40);
  });
}
