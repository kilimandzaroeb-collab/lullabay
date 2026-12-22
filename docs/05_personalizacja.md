# Plan rozwoju — personalizacja i widgety adekwatne do użytkownika

*Stan opisu: 12.12.2026. Poniższe podsumowanie odróżnia funkcje obecne w repozytorium od dalszych założeń produktowych. Kod poprawiano statycznie; testy, analiza, build i weryfikacja na urządzeniu pozostają do wykonania.*

## Cel produktu

Aplikacja ma dopasowywać materiały do etapu, potrzeb i perspektywy użytkownika. Obecnie robi to przez profil, wybrane zainteresowania, lokalne rekomendacje oraz treści z `assets/data/module_*.json`. Nie pobieramy materiałów z internetu.

Zakładka **Wiedza** udostępnia katalog modułów do przeglądania. Nie jest to jeszcze konfigurowalny katalog widgetów: użytkownik nie może włączać/wyłączać elementów dashboardu ani zmieniać ich kolejności. Personalizacja układu pozostaje celem na przyszłość.

## Funkcje obecne w repozytorium

### 1. Profil i onboarding

- `UserProfile` (`lib/data/models/user_profile.dart`) przechowuje status, opcjonalną perspektywę, rolę, datę porodu lub urodzenia, zainteresowania i opcjonalne pomiary.
- Profil jest zapisywany lokalnie jako JSON przez `UserProfileRepository` i `shared_preferences`. Treści edukacyjne są dołączone jako JSON assets; aktywnej bazy Isar nie ma.
- Perspektywa i rola to oddzielne wybory. Sam status ciąży nie oznacza, że użytkownikiem jest osoba w ciąży; w profilu można wybrać m.in. rolę przyszłego taty, taty lub opiekuna.
- `PregnancyCalculator` (`lib/domain/use_cases/pregnancy_calculator.dart`) oblicza etap ciąży i wiek dziecka.
- `OnboardingScreen` (`/onboarding`) oraz `ProfileScreen` (`/profile`) pozwalają uzupełnić i później edytować profil. Formularz sprawdza poprawność opcjonalnych pomiarów.
- Istnieją testy kalkulatora, modelu, parsera pomiarów i formularza, m.in. `test/unit/pregnancy_calculator_test.dart`, `test/unit/user_profile_test.dart`, `test/unit/profile_measurement_parser_test.dart` i `test/widget/profile_form_test.dart`. **Nie zostały uruchomione w tej sesji.**

| Dane profilu | Zastosowanie w obecnym kodzie |
|---|---|
| Status: planowanie, ciąża, dziecko lub wiedza ogólna | wybór kontekstu i ścieżki aplikacji |
| Rola i opcjonalna perspektywa | kontekst rekomendacji; nie są tym samym ustawieniem |
| Termin porodu lub data urodzenia | obliczanie i prezentowanie etapu |
| Zainteresowania | wpływają na dobór rekomendacji; nie sterują układem widgetów |
| Opcjonalny wzrost i waga dziecka | pola profilu; nie stanowią tabel centylowych ani automatycznych pomiarów referencyjnych |

Profil działa lokalnie i można go edytować. Usunięcie profilu nie jest równoznaczne z usunięciem kalendarza, dziennika ani biblioteki.

### 2. Dashboard „Dla mnie” i rekomendacje

- Nawigacja ma pięć zakładek: **Dla mnie**, **Etap**, **Wiedza**, **Kalendarz** i **Profil**.
- Dashboard pokazuje kontekstowy etap, kartę etapu, rekomendacje, lokalne podpowiedzi i skróty. Rekomendacje korzystają z etapu oraz zainteresowań i z lokalnych treści.
- `RecommendationService` i `DailySuggestionService` wybierają materiały z JSON assets. Są testy jednostkowe, ale ich wykonania nie potwierdzono.
- Zakładka **Wiedza** udostępnia sześć modułów, wyszukiwanie, ulubione i historię. Katalog służy do przeglądania treści, a nie do konfigurowania widgetów.
- Szczegół modułu ma akcję eksportu całej treści do wielostronicowego PDF i systemowego udostępniania. Kod jest podłączony, ale eksportu nie sprawdzono na emulatorze/urządzeniu.

### 3. Widok „Etap” i zakres dostępnych materiałów

- W ciąży można przeglądać tygodnie 1–40. Karta informuje o zakresie danych źródłowych, ponieważ materiały obejmują szerokie przedziały, a nie osobny opis każdego tygodnia.
- Dla dziecka selektor pokazuje miesiące życia 1–12. Dostępne moduły to m.in. Rozwój, Sen, Żywienie, Rodzicielstwo i Zabawy, zależnie od dostępnych danych.
- Po 12. miesiącu ekran wyświetla informację o braku dopasowanych treści. Można przeglądać wcześniejsze zakresy, ale aplikacja nie oznacza ostatniego jako bieżącego etapu starszego dziecka.
- Sekcje „Zmiany w ciele i samopoczuciu”, „Ciekawostki” i „Wskazówki” są prezentowane tylko wtedy, gdy zawierają je dane modułu. Model `ModuleStageContent` obsługuje m.in. opcjonalne `bodyChanges`, `curiosities` i metadane `references`; starsze JSON-y bez tych pól nadal są obsługiwane.
- `StageSummaryCard` w widokach Profil i Etap pokazuje tydzień/dzień, termin porodu i pasek postępu; kompaktowa karta dashboardu pokazuje kontekst etapu, ale nie termin i pasek postępu. W kodzie istnieją dane i komponent orientacyjnego porównania wielkości do obiektu, lecz żaden z obecnych ekranów go nie włącza. Wiek dziecka i data urodzenia są prezentowane osobno.
- Nazwy źródeł pozostają w metadanych redakcyjnych i nie są pokazywane jako weryfikacja medyczna. Obecne zakresy treści nie są indywidualnym opisem każdego tygodnia lub miesiąca.

### 4. Dane i treści — ograniczenia

- Moduły mają szerokie przedziały wieku/etapu, np. trymestry lub kilka miesięcy. Uzupełnienie treści per tydzień lub miesiąc jest zadaniem redakcyjnym, a nie funkcją już dostarczoną przez selektor.
- W repozytorium nie ma pełnych plików książek `books/` ani wskazanych dawniej plików `ksiazki_szczegoly.md` / `rekomendacje.md`; dostępne są bibliografia i krótkie lokalne podsumowania JSON.
- Nie ma obecnie tabel centylowych, automatycznych średnich wzrostu/wagi ani kompletnych materiałów dla wieku powyżej 12 miesięcy.
- Treści zdrowotne wymagają odrębnej redakcyjnej i merytorycznej weryfikacji. Sam wpis źródła w JSON nie oznacza, że cała treść została zweryfikowana medycznie.

## Funkcje planowane

### Rozszerzenie widgetów etapowych

Docelowy zestaw może obejmować; poniższe punkty opisują wymagania produktu, a nie komplet funkcji dostępnych dziś:

1. **Status ciąży/dziecka** — docelowo tydzień i dzień, EDD z odliczaniem, orientacyjny wzrost/waga (dane referencyjne lub wartości wpisane przez rodzica) oraz obrazowe porównanie do owocu/warzywa albo łatwego do wyobrażenia przedmiotu/zwierzęcia. `StageSummaryCard` pokazuje termin porodu i pasek postępu w widokach Profil i Etap, a dashboard ma odrębną, skróconą kartę. Pola pomiarów są w profilu, lecz nie ma tabel referencyjnych/centylowych; dane i komponent porównania wielkości istnieją, ale obecne ekrany go nie włączają.
2. **Zmiany w ciele i samopoczuciu** — docelowo informacje o możliwych zmianach, samopoczuciu oraz bezpiecznych, ogólnych sposobach uzyskania ulgi. Obecna sekcja jest wyświetlana tylko, gdy odpowiednie dane są w JSON; kompletne, osobne opisy dla każdego tygodnia nie są dostępne.
3. **Ciekawostki** — krótkie fakty adekwatne do etapu, np. o rozwoju zmysłów lub odruchach; obecnie zależą od dostępności danych dla szerokiego zakresu.
4. **Wskazówki i lista przygotowań** — część modułów zawiera wskazówki, ale pełna, zweryfikowana lista działań per tydzień/wiek (np. wizyty, badania, przygotowanie domu lub torby) pozostaje do opracowania.
5. **Rozwój po porodzie** — docelowo wiek w tygodniach/miesiącach/dniach, kamienie milowe, sen, żywienie i — jeśli zostaną uzgodnione wiarygodne dane — wzrost/waga/centyle. Treści po 12. miesiącu, tabele centylowe i automatyczne średnie nie są wdrożone. Wcześniejsze notatki wymieniały Baby 411, Precious Little Sleep i Mayo Clinic jako możliwe materiały do oceny; nie oznacza to, że ich pełne treści znajdują się w repozytorium ani że źródła zostały zatwierdzone do nowej redakcji.

### Konfigurowalny katalog widgetów

To odrębna funkcja od obecnego katalogu modułów w zakładce Wiedza. Planowana funkcjonalność:

- ekran opisujący dostępne widgety i moduły;
- włączanie/wyłączanie wybranych elementów dashboardu;
- zmiana kolejności elementów;
- lokalny zapis preferencji, działający offline.

## Mapowanie na architekturę i status

| Obszar | Aktualny stan |
|---|---|
| Profil | `UserProfile`, `UserProfileRepository` (`shared_preferences`), onboarding i edycja — zaimplementowane; wykonanie testów niepotwierdzone |
| Obliczanie etapu i wieku | `PregnancyCalculator` — zaimplementowany; testy istnieją, nieuruchomione |
| Rekomendacje | `RecommendationService` / `DailySuggestionService` korzystają z profilu i JSON assets; testy nieuruchomione |
| Dane etapowe | `assets/data/module_*.json`; szerokie zakresy i sekcje opcjonalne, nie osobny materiał per tydzień/miesiąc |
| Porównanie wielkości w ciąży | dane i komponent UI istnieją, ale obecne wywołania nie włączają tej sekcji; nie jest obecnie widoczna |
| Wzrost/waga i centyle | opcjonalne pola profilu istnieją; tabele referencyjne i centylowe nie są wdrożone |
| Treści po 12. miesiącu | brak dopasowanych danych; UI jawnie komunikuje ograniczenie |
| Katalog modułów | istnieje w zakładce Wiedza; służy do przeglądania i wyszukiwania |
| Wybór i kolejność widgetów | brak implementacji; wymaga osobnego ekranu, modelu preferencji i zapisu lokalnego |

## Proponowana kolejność dalszych prac

Kolejność dotyczy **pozostałych** prac; pozycje już obecne w kodzie nie są przedstawiane jako przyszłe zadania. Priorytety produktowe wymagają potwierdzenia.

1. Uruchomić `flutter pub get`, `flutter analyze`, `flutter test` i build debug; poprawić znalezione problemy przed dalszym rozszerzaniem funkcji.
2. Ustalić źródła, zakres i sposób weryfikacji treści etapowych, jeśli mają powstać materiały per tydzień/miesiąc.
3. Uzupełnić treści dla dzieci po 12. miesiącu oraz zdecydować, czy i z jakiego źródła wprowadzać pomiary/centyle.
4. Zaprojektować i wdrożyć konfigurowalny katalog widgetów, jeśli pozostaje wymaganiem produktu.
5. Sprawdzić funkcje na emulatorze/urządzeniu, w tym PDF, przypomnienia, dostępność i układ przy większym tekście.

*Status końcowy: dokumentacja rozróżnia funkcje zaimplementowane od planowanych. Nie potwierdza poprawności runtime ani gotowości aplikacji do publikacji.*
