# B8 — lokalna oś czasu zdrowotna

Data decyzji i dokumentu: 2026-12-12.

## Zakres zaakceptowany przez użytkownika

- Rozbudować istniejący Dziennik opieki, bez tworzenia osobnego repozytorium ani magazynu.
- Zdarzenia osi: badanie, wizyta, objaw i lek.
- Własny tytuł jest wymagany; data/godzina są edytowalne. Źródło oraz krótka notatka mogą być wpisane lub pominięte.
- Nazwa leku i pozostałe szczegóły są tekstem wpisanym przez użytkownika. Aplikacja nie dobiera dawek, nie sprawdza interakcji i nie ustawia przypomnień.
- Bez zdjęć/załączników i bez liczbowych wyników badań.
- Eksport obejmuje wyłącznie jawnie zaznaczone pozycje; użytkownik ogląda wszystkie strony PDF i zaznacza potwierdzenie przed otwarciem systemowego udostępniania.
- Brak diagnozy, interpretacji, oceny pilności i triage.

## Magazyn i prywatność

Oś czyta i zapisuje istniejące `careEntriesProvider` oraz `CareEntryRepository` (`SharedPreferences`, JSON). Nie dodaje synchronizacji, chmury ani nowej warstwy szyfrowania. To świadomy wybór użytkownika dla tego wycinka; istniejący magazyn nie szyfruje dodatkowo tych treści w spoczynku. Formularz B8 i ekran osi pokazują to ostrzeżenie przy zapisie i przed eksportem. PDF pozostaje lokalnym wynikiem generowanym dopiero po wyborze użytkownika, a następnie może opuścić urządzenie przez systemowe udostępnianie.

## Przepływ

1. Z Dziennika otworzyć „Oś czasu dla lekarza”.
2. Dodać lub poprawić wpis w tym samym lokalnym repozytorium. Oś filtruje tylko cztery kategorie B8; reszta wpisów Dziennika pozostaje w Dzienniku.
3. Zaznaczyć pozycje do eksportu. Początkowo nic nie jest zaznaczone.
4. Utworzyć PDF z datą/godziną, kategorią, własnym tytułem, źródłem i notatką wybranych rekordów.
5. Aplikacja rasteruje wszystkie strony wygenerowanego PDF, pokazuje pełny podgląd i wymaga jawnego potwierdzenia jego przejrzenia.
6. Dopiero po tym potwierdzeniu przekazuje te same bajty PDF do systemowego `Printing.sharePdf`.

## Pliki i testy

- Model kategorii: `lib/data/models/care_entry.dart`.
- Formularz i link z Dziennika: `lib/presentation/screens/care_log_screen.dart`.
- Oś, selekcja i podgląd: `lib/presentation/screens/health_timeline_screen.dart`.
- Reguły filtracji/chronologii eksportu: `lib/domain/use_cases/health_timeline.dart`.
- Budowanie PDF i przekazanie bajtów do share sheet: `lib/core/utils/health_timeline_pdf_export.dart`.
- Trasa: `lib/presentation/routing/app_router.dart`.
- Dodane testy: `test/unit/health_timeline_test.dart`, `test/unit/care_entry_test.dart`, `test/unit/care_entry_repository_test.dart`, `test/unit/pdf_export_test.dart`, `test/widget/care_log_widget_test.dart`.

Środowisko zawiera Flutter 3.50.4 i Dart 3.14.4. Ukierunkowane testy modelu, lokalnego repozytorium, selekcji, formularzy, PDF i widgetu osi przeszły łącznie 22/22; po ostatniej korekcie nagłówka B8 PDF ponowny zestaw PDF przeszedł 4/4. `dart format` zakończył się bez zmian po formatowaniu; `dart analyze` dla modelu, use case'u i testów pure-Dart nie zgłosił problemów. Analiza zakresu UI zakończyła się awarią/timeoutem analysis server, więc nie deklarujemy pełnego clean analyze. Późniejsze ponowne uruchomienie pojedynczego widget testu utknęło na etapie kompilacji; wcześniejsze uruchomienie tego testu przeszło, a tymczasowa zmiana test-only została cofnięta. Nie wykonano buildu Android ani testu na urządzeniu/emulatorze.

## Poza zakresem / ryzyka

- Nie ma chmury, kopii zapasowej ani współdzielenia wpisów.
- Brak osobnej szyfrowanej bazy w aplikacji; bezpieczeństwo plików urządzenia zależy od systemu i konfiguracji urządzenia.
- Nie dodano załączników, wyników liczbowych, przypomnień o lekach ani zaleceń medycznych.
- Nie wykonano recenzji klinicznej/MDR ani pełnego przeglądu prywatności. Ta implementacja nie jest oceną gotowości regulacyjnej ani klinicznej.
- Ogólny eksport istniejącego Dziennika nie jest już bezpośrednią ścieżką z ekranu Dziennika; ikona eksportu prowadzi do selekcji B8. Pozostałe pozycje Dziennika nie są automatycznie włączane do PDF B8.
