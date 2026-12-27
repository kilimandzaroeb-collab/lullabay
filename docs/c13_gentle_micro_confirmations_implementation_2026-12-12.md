# C13 — delikatne, lokalne potwierdzenia

**Data:** 2026-12-12
**Zakres:** kontynuacja pierwszego lokalnego wycinka C13; bez punktów, serii, rankingu, porównywania i synchronizacji.

## Zmiana

- Istniejący przełącznik potwierdzeń w Profilu nadal jest domyślnie wyłączony i zapisuje wybór lokalnie.
- Udane, jawne zapisy w Dzienniku korzystają z tej samej funkcji potwierdzenia. Teraz obejmuje to także wpis karmienia zapisany po przejrzeniu i potwierdzeniu szkicu głosowego.
- Przy włączonej preferencji pojawia się krótki komunikat: „Wpis zapisano. Dziękujemy za ten mały krok.” Przy wyłączonej preferencji zachowane są neutralne teksty, w tym dotychczasowy tekst dla wpisu głosowego.
- Potwierdzenie pojawia się wyłącznie po udanym zapisie; brak działania i nieudany zapis nie wyzwalają komunikatu celebracyjnego. Cofnięcie wpisu ma osobny komunikat i pozostaje dostępne.
- Nie dodano śledzenia zachowań, przypomnień, historii, punktów, serii, porównań ani danych synchronizowanych.

## Zmodyfikowane pliki

- `lib/core/settings/gentle_feedback_preference.dart` — dodano metodę `confirmationForCareLog`, zachowując dotychczasowy getter `careLogConfirmation`.
- `lib/presentation/screens/care_log_screen.dart` — używa metody dla zapisów ręcznych i głosowych; akcja „Cofnij” pozostaje bez zmian.
- `test/unit/gentle_feedback_preference_test.dart` — dodano test zachowania dla wpisu głosowego przy wyłączonej i włączonej preferencji.
- `docs/roadmap_dodatkowe_wymagania_2026-12-12.md` oraz `docs/04_plan_dzialania.md` — uaktualniono stan i weryfikację.

## Weryfikacja

- `dart format` wykonano dla zmienionych plików Dart; ukierunkowana analiza `lib/core/settings/gentle_feedback_preference.dart` zakończyła się czysto.
- Bezpośredni, czysty test pure-Dart trzech wariantów komunikatu (domyślny, głosowy bez zgody, głosowy po opt-in) zakończył się sukcesem.
- Istniejące testy preferencji i providera wcześniejszego wycinka C13 były już oznaczone jako przechodzące w roadmapie.
- Bieżące `flutter test --no-pub test/unit/gentle_feedback_preference_test.dart` zatrzymało się na `loading` przez limit 180 s, bez wyniku i diagnostyki. Nowy przypadek głosowy pozostaje niezweryfikowany w runnerze Flutter.
- Nie wykonano testu widgetowego ścieżki głosowej ani build/runtime Android.
