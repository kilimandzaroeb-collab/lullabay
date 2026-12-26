# C7 — „Twoja noc w liczbach”: pierwszy wycinek

**Data:** 2026-12-12

**Status:** lokalny, opcjonalny wycinek zaimplementowany; UI niepotwierdzone testem Fluttera ani runtime'em.

## Uzgodniony zakres

- Podsumowanie ma konfigurowalne lokalne okno czasu; ustawienie startowe to 20:00–08:00 i można je zmienić.
- Funkcja ma osobny wyłącznik. Kategorie **sen**, **karmienia** i **pieluchy** są niezależnymi opt-in i wszystkie domyślnie pozostają wyłączone.
- Podsumowanie pojawia się inline na Dashboardzie dopiero po zakończeniu okna. Nie wysyła powiadomień i nie pojawia się podczas trwającego okna ani w trybie wstrzymania treści profilu.

## Dane i zachowanie

- Ustawienia są wersjonowane i przechowywane lokalnie w `SharedPreferences`; żadne wyliczone podsumowanie nie jest zapisywane osobno.
- Liczone są wyłącznie jawnie zapisane pozycje w wybranych kategoriach. Karmienia i pieluchy są liczone po czasie rozpoczęcia. Sen jest liczony, jeśli zapisany przedział (albo dodatni, jawny czas trwania) przecina okno; znany czas jest przycinany do granic okna.
- Sen bez zapisanego końca/czasu jest oznaczany jako niepełny; nie wyliczamy brakującego czasu. Brak wpisu pokazujemy jako brak zapisu, nigdy jako dowód, że zdarzenie nie miało miejsca.
- Podsumowanie nie kopiuje tytułów, notatek, metod karmienia, ilości, kategorii pieluch ani innych szczegółów wpisów. Nie porównuje, nie ocenia i nie stosuje norm, diagnoz ani serii.
- Czas jest oparty o lokalny zegar urządzenia; używany strumień lokalnego zegara odświeża widoczność po zmianie czasu i wznowieniu aplikacji.

## Weryfikacja i ograniczenia

- `dart test --reporter expanded test/unit/night_summary_calculator_test.dart test/unit/night_summary_preference_test.dart` uruchomiono z `TZ=Europe/Warsaw`: **11/11 testów przeszło**, obejmując wyłączone ustawienia, opt-in kategorii, walidację i serializację okna, granice interwału, zmianę czasu oraz sumowanie/niepełne wpisy.
- `dart format` dla zmienionych plików C7 zakończył się bez błędu.
- Dodany widget test ustawień nie uzyskał wyniku: kompilator Fluttera przerwał się błędem `Dart compiler exited unexpectedly` / `Null check operator used on a null value` po przekroczeniu 180 s. Nie traktować go jako zaliczonego ani jako potwierdzonej usterki produktu.
- Ukierunkowane `dart analyze`, buildy platformowe i działanie na urządzeniu nie zostały potwierdzone. Następny krok: sprawdzić stabilność kompilatora Fluttera, zweryfikować Dashboard i ustawienia w widget teście oraz na urządzeniu, następnie przejść do C8 po osobnym zatwierdzeniu źródła i retencji klipów wideo.
