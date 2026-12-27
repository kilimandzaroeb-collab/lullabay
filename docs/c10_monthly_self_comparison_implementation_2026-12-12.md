# C10 — Porównanie własnych wpisów miesiąc do miesiąca

**Data:** 2026-12-12

**Status:** pierwszy, ręcznie otwierany lokalny wycinek; testy ukierunkowane przeszły.

## Zakres

- Ekran jest dostępny z Dziennika opieki pod trasą `/opieka/porownanie`; porównanie nie pojawia się automatycznie na Dashboardzie ani w powiadomieniach.
- Użytkownik wybiera jedną z trzech metryk: liczba zapisanych karmień, łączny znany czas snu albo liczba zapisanych pieluch.
- Bieżący okres to lokalny miesiąc kalendarzowy od pierwszego dnia do chwili otwarcia ekranu; poprzedni okres to pełny poprzedni miesiąc. Oba zakresy pokazują daty, a surowe sumy nie są normalizowane do liczby dni.
- Używane są tylko zgodne typy wpisów `feeding`, `sleep` i `diaper`. Objawy, pomiary, leki i inne pozycje osi zdrowotnej nie są porównywane.
- Dla snu sumowany jest wyłącznie jawnie zapisany odcinek z poprawnym czasem końca albo dodatnim `durationSeconds`; odcinki są przycinane do granic miesiąca. Brak końca/czasu jest pokazany jako pominięty wpis, bez szacowania.
- Brak zapisów wyświetla „Brak zapisów w dzienniku”, nie zero aktywności. Wpisów nie przesyła się ani nie udostępnia; wybór metryki jest tymczasowy dla widoku.
- Brak porównania z innymi osobami, rankingów, norm, procentowej strzałki trendu, oceny, diagnozy ani prognozy. UI wyjaśnia, że niepełny dziennik nie oznacza braku zdarzenia, a miesiące mają różną długość.

## Implementacja

- Czysta logika przedziałów lokalnych i zgodnych wpisów: `lib/domain/use_cases/c10_monthly_self_comparison.dart`.
- Ekran wyboru metryki i wartości bieżącego/poprzedniego miesiąca: `lib/presentation/screens/c10_monthly_comparison_screen.dart`.
- Trasa i wejście z Dziennika: `lib/presentation/routing/app_router.dart`, `lib/presentation/screens/care_log_screen.dart`.
- Nie dodano nowego magazynu danych ani zależności; odczytywany jest istniejący lokalny `CareEntry`.

## Weryfikacja

- Testy pure-Dart C10: **5/5** (granice miesiąca, rok/leap year, typ wpisu, przycięcie snu, niepełne wpisy i brak danych).
- Testy widgetowe ekranu C10: **2/2** (wybór metryki/okresów oraz brak danych bez interpretacji jako zero); istniejący zestaw `care_log_widget_test.dart` także przeszedł **6/6** po dodaniu wejścia.
- Po C10 testy pure-Dart C8+C9+C10 przeszły łącznie **26/26**; filtrowane testy ekranów C8+C9+C10 `--plain-name 'shows'` przeszły **6/6**.
- `dart analyze` logiki i testu pure-Dart C10 zgłosił „No issues found”. Ukierunkowany `flutter analyze` dla sześciu plików zależnych od Flutter przekroczył limit 180 s bez diagnostyki.
- Pełny routing end-to-end nie był osobno testowany. Nie zmieniono natywnej warstwy ani istniejącego magazynu; test Androida/iOS nie był potrzebny dla wycinka, ale build całej aplikacji nadal nie został zweryfikowany.
