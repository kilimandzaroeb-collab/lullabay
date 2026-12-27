# C12 — localny tryb dyżuru (pierwszy wycinek)

**Data:** 2026-12-12
**Status:** kod i dokumentacja wdrożone w lokalnym zakresie; provider/UI, build i runtime wymagają dalszej weryfikacji.
**Zakres wspólny:** nadal zablokowany do realizacji B5 (konta, synchronizacja i kontrola dostępu).

## Uzgodniony zakres

- Tryb jest ręczny, odwracalny i zapisuje się wyłącznie na tym urządzeniu.
- Wstrzymuje najwyżej opcjonalne, cykliczne powiadomienia o kartach „Dziś dla Was”. Samych kart w aplikacji nie ukrywa.
- Zachowuje bazową zgodę na powiadomienia oraz preferencję dopasowania pory; po wyłączeniu trybu provider odtwarza harmonogram z zachowanych ustawień.
- Nie zmienia, nie anuluje i nie synchronizuje przypomnień kalendarza ani Skrzynki czasu.
- Nie synchronizuje statusu dyżuru i nie steruje telefonem innej osoby.

## Implementacja

- `lib/data/models/daily_suggestion_settings.dart` dodaje domyślnie wyłączone `localDutyModeActive`, serializowane w istniejącym lokalnym JSON. `withLocalDutyModeActive` zmienia tylko flagę trybu; pozostałe metody kopiujące przenoszą flagę dalej.
- `lib/core/providers/daily_suggestion_provider.dart` dodaje `setLocalDutyModeActive`. Włączenie najpierw anuluje harmonogram kart, a dopiero potem zapisuje tryb. Wyłączenie usuwa flagę i odtwarza harmonogram na podstawie zachowanych preferencji. W razie błędu wznowienia provider próbuje cofnąć zmianę, żeby UI nie przedstawiało niedostarczanych kart jako wznowionych.
- Synchronizacja wylicza efektywne włączenie kart jako `notificationsEnabled && !localDutyModeActive` i wywołuje wyłącznie `synchronizeDailySuggestionNotifications`. Nie wywołuje synchronizacji wydarzeń ani Skrzynki czasu. Istniejąca usługa kart anuluje tylko własne identyfikatory przypomnień kart.
- Obsługa jawnego otwarcia powiadomienia nie zapisuje nowego sygnału adaptacji, gdy tryb dyżuru jest aktywny. Aktywnego trybu nie można obejść przez metodę włączania powiadomień.
- `lib/presentation/widgets/suggestion_preferences_section.dart` udostępnia przełącznik „Tryb dyżuru — tylko na tym urządzeniu” w ustawieniach kart; `ProfileTabScreen` go osadza. Wskazuje zakres lokalny, brak synchronizacji i niezależność przypomnień kalendarza/Skrzynki czasu. Podczas aktywnego trybu przełączniki bazowej zgody i adaptacji pory są zablokowane, aby nie nadpisywać zapisanych preferencji. Sam przełącznik dyżuru można wyłączyć.
- `docs/roadmap_dodatkowe_wymagania_2026-12-12.md` opisuje lokalny wycinek C12 oraz jawnie uzależnia część współdzieloną od B5.

## Testy i weryfikacja

- `test/unit/daily_suggestion_settings_test.dart`: **7/7 przeszło** po uruchomieniu izolowanym. Test obejmuje lokalny zapis, odtworzenie ustawień, zachowanie bazowej zgody/adaptacji przy zmianie trybu oraz domyślne `false` dla starszych ustawień.
- `test/unit/daily_suggestion_provider_test.dart`: dodano testy przełączania i odtworzenia trybu po starcie, zachowania preferencji oraz liczników, które potwierdzają brak wywołań synchronizacji kalendarza i Skrzynki czasu. **Wynik nieuzyskany:** Flutter zatrzymał się na `loading` podczas kompilacji testu; nie zgłosił błędu testu ani diagnostyki kompilacji.
- `test/widget/daily_suggestion_preferences_section_test.dart`: dodano test zakresu lokalnego UI, przełączenia trybu i zachowania zgody. **Wynik nieuzyskany:** Flutter zatrzymał się na `loading`/kompilacji przed startem testu.
- `dart format` wykonano na wszystkich zmienionych plikach Dart.
- Ukierunkowane `dart analyze` przekroczyło 300 s bez diagnostyki; proces analysis server osiągnął ok. 1,1 GB RAM i został zakończony.
- Build Androida, test na emulatorze/telefonie i runtime nie są potwierdzone.

## Pozostałe bramki

- Uruchomić ponownie test providera, test widgetowy i analizę w środowisku, w którym Flutter analyzer/test compiler może się zakończyć.
- Potwierdzić zachowanie powiadomień na Androidzie. Testy automatyczne nie zastępują weryfikacji platformowej.
- Nie dodawać współdzielenia, kont, zdalnego wyciszania ani sterowania urządzeniem drugiej osoby do C12 przed spełnieniem i przeglądem bramek B5.
