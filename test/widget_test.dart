import 'package:flutter_test/flutter_test.dart';
import 'package:lullabay/main.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    // AppRouter i provider profilu korzystają z lokalnego SharedPreferences.
    // W teście używamy pamięciowego zamiennika zamiast platformowego pluginu.
    SharedPreferences.setMockInitialValues({});
  });

  testWidgets('nowy użytkownik trafia do onboardingu Lullabay', (tester) async {
    await tester.pumpWidget(const LullabayApp());
    await tester.pumpAndSettle();

    expect(find.text('Witaj w Lullabay'), findsOneWidget);
  });

  testWidgets('systemowy Wstecz cofa krok onboardingu', (tester) async {
    await tester.pumpWidget(const LullabayApp());
    await tester.pumpAndSettle();
    expect(find.text('Krok 1 z 5'), findsOneWidget);

    await tester.tap(find.text('Dopasuj aplikację do siebie'));
    await tester.pumpAndSettle();
    expect(find.text('Krok 2 z 5'), findsOneWidget);

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text('Krok 1 z 5'), findsOneWidget);
  });
}
