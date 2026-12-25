import 'package:flutter_test/flutter_test.dart';
import 'package:lullabay/core/utils/support_share_card_export.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('buduje trzystronicowy PDF z edytowalnych slajdów i polskimi znakami',
      () async {
    const slides = [
      SupportShareCardSlide(
        title: 'Najpierw zapytaj',
        body: '„Co dziś odciążyłoby Cię najbardziej?”',
      ),
      SupportShareCardSlide(
        title: 'Wybierz konkretną rzecz',
        body: 'Ustalmy, kto zajmie się jednym zadaniem.',
      ),
      SupportShareCardSlide(
        title: 'Wróćmy do planu',
        body: 'Możemy zmienić plan, jeśli potrzeby się zmienią.',
      ),
    ];

    final bytes = await buildSupportShareCardPdfBytes(slides: slides);

    expect(String.fromCharCodes(bytes.take(5)), '%PDF-');
    expect(bytes.length, greaterThan(1000));
  });

  test('nie eksportuje karty o liczbie slajdów innej niż trzy', () async {
    await expectLater(
      buildSupportShareCardPdfBytes(
        slides: const [
          SupportShareCardSlide(title: 'Tytuł', body: 'Treść'),
        ],
      ),
      throwsArgumentError,
    );
  });
}
