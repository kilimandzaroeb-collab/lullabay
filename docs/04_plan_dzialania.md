# Plan działania — Roadmap i struktura projektu

> **Uwaga:** nadrzędnym dokumentem produktowym jest **`docs/PLAN.md`** (plan aplikacji dla przyszłych rodziców i rodziców małych dzieci — 22 sekcje: nawigacja, dashboard, katalog, kalendarz, prywatność, MVP i nowe wymagania produktowe). Ten plik zawiera roadmapę techniczną i strukturę repozytorium; `docs/05_personalizacja.md` — notatki implementacyjne personalizacji.

## Aktualny postęp implementacji (12.12.2026)

- Etap 1: profil użytkownika i onboarding; profil zapisuje też rolę dopasowaną do wybranego etapu (osoba w ciąży, mama, tata, opiekun, partner/partnerka i inne opcje).
- MVP #2: pięciozakładkowa nawigacja, dashboard i podstawowy katalog.
- Etap 3: oś czasu ciąży (tygodnie) i dziecka (miesiące), z jawnym oznaczeniem szerokich zakresów dostępnych treści. Ekran Etap i pełny materiał obsługują opcjonalne sekcje „Zmiany w ciele i samopoczuciu” oraz „Ciekawostki”, z odrębnymi źródłami etapu i zgodnością ze starszymi JSON-ami. Dane i komponent porównania wielkości do owocu/warzywa są w kodzie, ale obecne ekrany go nie włączają.
- Kalendarz: lokalne wydarzenia (dodawanie, edycja/przełożenie, zakończenie, anulowanie i usuwanie), filtry statusu i rodzaju, widok listy oraz miesiąca i zapis offline w `shared_preferences`. Generator sugestii terminów nie jest wdrożony; filtr „Sugestie” usunięto, a UI informuje o niedostępności tej funkcji.
- Przypomnienia: Androidowe, lokalne powiadomienie jednorazowe; zgoda jest proszona przy włączeniu, a domyślna treść nie ujawnia szczegółów wydarzenia. Powtarzanie wydarzeń odłożono.
- Wiedza: wyszukiwanie materiałów w treści JSON, filtry etapu i modułu, otwieranie szczegółu, lokalne ulubione oraz historia do 50 ostatnio otwieranych materiałów (`shared_preferences`; dostęp z katalogu i dashboardu).
- Retencja bez presji: karta „Dziś dla Was” dobierana do etapu, roli i zainteresowań; pominięcie ukrywa ją na dziś, tematy można wyciszać, a częstotliwość zmienić w Profilu. Opcjonalne powiadomienie Androida wymaga świadomego włączenia. B13 dodaje osobny, domyślnie wyłączony opt-in do dopasowania lokalnej pory wyłącznie na podstawie jawnych otwarć powiadomienia; zapisuje same znaczniki czasu do 30 dni, z wyłącznikiem i resetem. Dostarczenie, brak reakcji i przypomnienia kalendarza nie są używane. Dashboard zawiera też tygodniowe podsumowanie bez ocen i serii.
- **RQ-01 — pierwszy wycinek trybu pauzy:** użytkownik może ręcznie wstrzymać automatyczne treści etapowe bez podawania powodu. Tryb ukrywa zapisane daty, rolę, perspektywę i zainteresowania w widoku podsumowania oraz edycji profilu, nie używa ich do automatycznego dopasowania, wstrzymuje automatyczny feed dashboardu (rekomendacje, codzienną kartę, tygodniowe podsumowanie i „Dla Ciebie”) oraz sekcję automatycznych rekomendacji w katalogu „Wiedza”. Wyłącza/anuluje też powiadomienia o codziennej karcie. Data pozostaje lokalnie do jawnego wznowienia; własne przypomnienia kalendarza pozostają neutralne i niezależne. Nie ma osobnego harmonogramu powiadomień „tydzień ciąży”. Kod i testy dodano, ale testy, analiza, build i emulator nie są zweryfikowane.
- Roadmapa 10 głównych obszarów, 4 wcześniejszych pomysłów backlogowych i 28 wymagań A/B/C znajduje się w `docs/roadmap_dodatkowe_wymagania_2026-12-12.md`; funkcje wchodzą etapami, nie jako jeden release. B12 ma lokalny słownik wersji 2 i integrację katalogu/„Zapytaj”; 15 ukierunkowanych testów przeszło, a analiza usługi i testu jednostkowego była czysta. Ukierunkowane testy wcześniejszego wycinka C13, B17 i A10 przeszły; później B17 (pokaz dla bliskiej osoby) usunięto z aplikacji na prośbę użytkownika; najnowsze przypadki C13 dla wpisu głosowego są dodane, ale bieżące uruchomienie utknęło na kompilacji Fluttera. A2 ma teraz wyłącznie niekliniczny szkielet: wersjonowane metadane i bramkę osobnych akceptacji klinicznej/bezpieczeństwa oraz czysty scheduler z konfigurowalnymi odstępami; katalog pozostaje pusty, bez kart, UI, trwałego zapisu i powiadomień, więc funkcja jest nieaktywna. Dwa ukierunkowane pliki testów A2 (15 testów) i analiza nowych plików przeszły. Wytyczne i recenzje kliniczna/bezpieczeństwa nadal wymagane; częstotliwość produkcyjna nieustalona. A4 ma wyłącznie pusty lokalny katalog, metadane źródeł/wersji/przeglądu i wyszukiwanie in-memory bez sieci; brak haseł, UI i trwałego zapisu. Dziewięć ukierunkowanych testów A4 i analiza nowych plików przeszły. Treści pozostają wyłączone do uzupełnienia i merytorycznej weryfikacji. B14 ma pierwszy opcjonalny, lokalny szybki start z trzema presetami zainteresowań w trybie wiedzy ogólnej; nie zapisuje etapu ani danych osobowych i nie włącza powiadomień, synchronizacji ani udostępniania. Trzy testy jednostkowe B14 przeszły; widgetowy test i analiza ekranu nie zakończyły się w limicie. B10 ma pierwszy wycinek eksportu ICS z wyborem, podglądem, neutralnym tytułem, UTC, stabilnym UID i licznikiem rewizji; sześć testów pure-Dart formattera/modelu przeszło przez `dart test` (6/6), a ukierunkowana analiza tych plików była czysta. Użytkownik potwierdził lokalny test B10; użyte kalendarze i wynik ponownego importu nie zostały zapisane, więc zakresu nie przypisuję do konkretnej aplikacji. Widgetowy test Fluttera zawisł na `loading`, a pełna analiza i build web nie zakończyły się w limicie. B11 ma pierwszy wycinek opcjonalnego lokalnego harmonogramu trybu nocnego (domyślnie wyłączony, 23:00–06:00), ręcznego nadpisania w sesji, ciemnej palety, większych celów dotykowych i ograniczenia animacji; osiem testów pure-Dart w `TZ=Europe/Warsaw` przeszło, również przez obie zmiany DST. Ukierunkowany `dart analyze` dla B11 przekroczył 300 s; testy Fluttera, build i runtime na urządzeniu nie są potwierdzone. Pełny zestaw testów nie jest zweryfikowany i wcześniejsze uruchomienie zgłosiło też błędy poza B12. B13 ma pierwszy Androidowy wycinek: dobrowolne dopasowanie pory powiadomień kart wyłącznie po jawnym otwarciu, próg 3 otwarć/30 dni, lokalna mediana i domyślne 10:00 poniżej progu; historia przechowuje wyłącznie znaczniki czasu i ma wyłącznik/reset. Dostarczenie, brak reakcji i przypomnienia kalendarza są wykluczone. Cztery testy pure-Dart algorytmu przeszły; ukierunkowana analiza algorytmu, modelu ustawień, usługi i repozytorium była czysta. `flutter test` przerwał się błędem wewnętrznym kompilatora; testy Fluttera, analiza providera/UI, build i runtime na urządzeniu pozostają niepotwierdzone.

**Stan po poprawkach statycznych (12.12.2026):** repozytorium zawiera Android scaffold; manifest i `android/app/build.gradle.kts` mają konfigurację odbiorników powiadomień oraz desugaringu. Nie generuj ponownie platformy. `gradle-wrapper.properties` wskazuje Gradle 9.5.0, ale skrypty wrappera i `gradle-wrapper.jar` nie są obecnie dostępne; przed buildem trzeba zapewnić zgodny wrapper albo potwierdzić systemowy Gradle. Projekt używa AGP 9.3.1 i dlatego wymaga Fluttera 3.50+ oraz Darta 3.10+. Flutter SDK jest dostępny; po dodaniu zależności B10 wykonano `flutter pub get` i zaktualizowano `pubspec.lock`. Sześć ukierunkowanych testów pure-Dart formattera/modelu B10 przeszło przez `dart test` (6/6), a analiza tych plików była czysta. Użytkownik potwierdził lokalny test B10; szczegóły kalendarza i reimportu nie są zapisane. Osiem testów pure-Dart B11 (harmonogram, nadpisania, serializacja oraz DST w `TZ=Europe/Warsaw`) przeszło. Ukierunkowana analiza B11 przekroczyła 300 s, a powtórzona analiza samych plików modelu/testu przekroczyła 120 s. Widgetowy test Fluttera B10 zawisł na `loading`; pełna analiza zmienionego zakresu i build web nie zakończyły się w limicie. Pełny zestaw, build Gradle i testy na urządzeniu nadal są niezweryfikowane; po usunięciu problemu narzędzia ponów analyze/test/build oraz testy zgód, dostarczenia powiadomień i restartu. Release jest blokowany do czasu podania docelowego `applicationId` i klucza podpisującego. Bez ustawionego identyfikatora debug używa `com.example.lullabay`; ustawiony `LULLABAY_APPLICATION_ID` / `-Plullabay.applicationId` trafia do `defaultConfig`, więc działa także dla debug. Release nie używa klucza debugowego. Przypomnienia wydarzeń są jednorazowe i niedokładne; nie wymagają uprawnienia do dokładnych alarmów. Powtarzanie wydarzeń kalendarza odłożono; cykliczność dotyczy wyłącznie osobno włączanego komunikatu o nowej karcie. W kalendarzu nie ma generatora sugestii, a UI informuje teraz o niedostępności tej funkcji. W Wiedzy dostępne są filtry etapu oraz modułu, natomiast filtry czasu czytania wymagają metadanych, których obecne JSON-y jeszcze nie zawierają. Nie są też zapisane daty weryfikacji treści. Obecne JSON-y zawierają szerokie przedziały, a nie osobną treść dla każdego tygodnia lub miesiąca; ekran Etap nie oznacza już ostatniego zakresu jako bieżącego dla wieku ponad 12 miesięcy.

**Pozycje poprawione po przeglądzie:** rzeczywiste testy par kontrastu i hit targetu zastąpiły puste asercje; tekst pomocniczy i CTA mają ciemniejsze kolory; zapis/usuwanie profilu propaguje błędy; EDD obsługuje przeszłą datę i bezpieczny zakres date pickera; pomiary są walidowane; kalendarz zachowuje poprawne rekordy i blokuje zapis do jawnej naprawy; błędy biblioteki/treści mają retry; eksport PDF modułu jest podłączony do udostępniania. Szczegóły i ograniczenia opisuje `docs/audyt_ux_ui_funkcjonalny_2026-12-12.md`.

## Najbliższe kroki — wymagania dodatkowe produktu

Szczegółowa roadmapa RQ-01–RQ-10 i BQ-01–BQ-04 jest w `docs/roadmap_dodatkowe_wymagania_2026-12-12.md`. Następna iteracja aplikacji powinna:

1. Po zmianach uruchomić pełne `flutter analyze` i `flutter test` (SDK dostępny w `/home/user/.cache/flutter`, `HOME=/home/user/.cache/flutter-home`); ukierunkowane testy nie zastępują pełnej weryfikacji.
2. Dla B11 wykonać widget/runtime test: ustawienie domyślne wyłączone, zakres lokalny i zmienny po DST/strefie, ręczne włącz/wyłącz oraz powrót do Auto po ponownym uruchomieniu; sprawdzić czytelność, duże cele dotykowe, ograniczenie animacji i działanie timera.
3. Dla B13 zweryfikować na Androidzie jawne otwarcie powiadomienia w działającej aplikacji i uruchomienie z powiadomienia, próg 3/30 dni, wygaśnięcie historii, wyłączenie/reset oraz niezmienność własnych przypomnień kalendarza; testować dostarczenie i brak reakcji jako sygnały wykluczone.
4. Po uzyskaniu SDK sprawdzić na emulatorze, że po ręcznej pauzie nie wracają daty/tydzień w profilu ani automatyczne treści ciążowe, a codzienne powiadomienia są anulowane także po restarcie.
5. Udokumentować, że przypomnienia utworzone przez użytkownika w kalendarzu pozostają neutralne i niezależne od pauzy.
6. Rozpisać kolejność wdrażania 28 wymagań A/B/C według wartości, kosztu, platformy i ryzyka; przed wdrożeniem wskazać właściciela, kryterium sukcesu i wymagane zgody.
7. Uzupełniać dalsze obszary tylko według bramek klinicznych/regulacyjnych z roadmapy; MDR pozostaje otwarty.

## Etapy (do zatwierdzenia przez użytkownika)

### Faza 0 — Przygotowanie (tydzień 1–2)
- [ ] Zatwierdzenie POC (`01_poc.md`)
- [ ] Zatwierdzenie technologii (`02_technologia.md`)
- [ ] Zatwierdzenie UI/UX (`03_ui_ux.md`)
- [ ] Utworzenie repozytorium Git (GitHub) z strukturą folderów
- [ ] Konfiguracja środowiska (Flutter SDK, VS Code / Android Studio, Emulator)

### Faza 1 — Design System i Prototyp (tydzień 3–4)
- [ ] Implementacja `core/design/` — paleta kolorów, typografia, komponenty bazowe
- [ ] Implementacja `core/animations/` — płynne przejścia, mikroanimacje
- [ ] Utworzenie 2 ekranów referencyjnych: Ekran główny + Ekran modułu (Ciąża)
- [ ] Prezentacja użytkownikowi — zatwierdzenie wyglądu

### Faza 2 — Architektura i dane lokalne
- [x] Modele treści i loader JSON — `data/sources/module_json_loader.dart`
- [x] Treści modułów offline w `assets/data/`; profil, kalendarz i biblioteki ustawień przez `shared_preferences`
- [x] Zarządzanie stanem przez aktywne providery Riverpod w `lib/core/providers/`
- [x] Logika wyszukiwania i dopasowania treści w `domain/use_cases/`
- [x] Usunięto nieużywany Isar i starszy szkielet repozytorium; aktualizacja lockfile wymaga `flutter pub get`

### Faza 3 — Treść i Moduły (tydzień 7–10) — W TRAKCIE
- [x] Lokalne treści modułów w formacie JSON — `assets/data/module_*.json` (katalog `books/` nie jest częścią obecnego repozytorium)
- [x] Implementacja modułów MVP (6): Ciąża, Sen, Żywienie, Rozwój, Rodzicielstwo, Zabawy — `assets/data/`
- [x] Implementacja nawigacji (`go_router`) i przejść między ekranami — `routing/app_router.dart`
- [x] Eksport PDF pełnego modułu z zakresem, treścią i źródłami (`pdf` + `printing`) — `core/utils/pdf_export.dart`, przycisk w szczególe modułu; wymagane sprawdzenie na urządzeniu
- [ ] Zatwierdzenie przez użytkownika: czy treść jest poprawnie przedstawiona?

### Faza 4 — Dostępność i UI/UX (tydzień 11–12) — W TRAKCIE
- [ ] Pełny przegląd `Semantics`, czytnika ekranu i skalowania tekstu — część widgetów ma etykiety semantyczne; wymaga testu na urządzeniu
- [x] Statyczne testy WCAG AA dla kolorów tekstu i rzeczywistego przycisku formularza — `test/widget/accessibility_test.dart`; testów jeszcze nie uruchomiono
- [x] Tryb jasny/ciemny z wyborem w zakładce Profil, lokalnym zapisem i osobną semantyczną paletą dla ciemnego motywu — walidacja Fluttera i urządzenia pozostaje do wykonania
- [x] Animacje i ilustracje — używane w aplikacji; sprawdzenie układu i animacji wymaga urządzenia
- [ ] Testy użytkowników (min. 3 osoby z grupy docelowej)
- [ ] Zatwierdzenie przez użytkownika: czy aplikacja jest czytelna i dostępna?

### Faza 5 — MVP i Wydanie (blokuje weryfikacja środowiskowa)
- [ ] `flutter pub get`, zapis pełnego `pubspec.lock`, `flutter analyze` i `flutter test`
- [ ] Build debug/release i testy na emulatorze/telefonie; release wymaga stałego `applicationId` i klucza podpisującego
- [ ] Zweryfikować powiadomienia, eksport PDF, błędne zapisy i dostępność na Androidzie
- [x] Zaktualizowano README i dokumentację konfiguracji Androida
- [ ] Zatwierdzenie przez użytkownika: czy aplikacja jest gotowa do testów zewnętrznych?

---

## Główne katalogi repozytorium

Poniższy spis odzwierciedla aktualne repozytorium. Android jest śledzony w Git; katalogów `ios/`, `books/` ani `test/integration/` obecnie nie ma.

```
lullabay/
├── README.md
├── pubspec.yaml
├── android/                  # Manifest, Gradle i zasoby Androida
├── lib/
│   ├── core/                 # Design system, animacje, providery i narzędzia
│   ├── data/                 # Modele, repozytoria i loader lokalnych treści
│   ├── domain/               # Logika rekomendacji, etapów i wyszukiwania
│   └── presentation/         # Ekrany, widgety i routing
├── assets/
│   ├── data/                 # Moduły JSON
│   ├── fonts/
│   └── images/
├── docs/
└── test/
    ├── unit/
    └── widget/
```

---

## Zasady współpracy (użytkownik → programista)

1. **Użytkownik wskazuje kierunek** — określa tematykę, zatwierdza design, decyduje o priorytetach.
2. **Programista (ja) proponuje i implementuje** — przedstawiam rozwiązania techniczne, implementuję kod, prezentuję wyniki.
3. **Zatwierdzenie etapowe** — każdy etap (POC, Design, Treść, Dostępność, MVP) wymaga akceptacji użytkownika przed przejściem dalej.
4. **Iteracja** — po każdej fazie użytkownik może wprowadzić zmiany (np. zmiana kolorów, dodanie modułu, zmiana kolejności treści).
5. **Dokumentacja** — wszystko zapisywane w `docs/` i `README.md`, żeby projekt był czytelny i możliwy do kontynuacji przez innych.

---

## Ustalone założenia produktu

- [x] **Nazwa aplikacji:** `Lullabay`
- [x] **Paleta:** Natural Warm (Clay, Sand, Leaf, Cream)
- [x] **Fonty:** Playfair Display + Inter
- [x] **Ilustracje:** własne, wektorowe; bez zdjęć
- [x] **Dane:** lokalnie, offline-first; treści w JSON assets, dane użytkownika w `shared_preferences`; brak aktywnej synchronizacji/backendu
- [x] **Moduły MVP:** Ciąża, Sen, Żywienie, Rozwój, Rodzicielstwo, Zabawy
- [x] **Język:** polski na start

---

## Status
Repozytorium i główne przepływy MVP są zaimplementowane. Raport i poprawki UX/UI zostały wykonane statycznie; faza weryfikacji pozostaje otwarta do czasu `flutter pub get`, analyze/test/build oraz sprawdzenia na emulatorze/urządzeniu. Aplikacja nie jest gotowa do publikacji release bez docelowego `applicationId`, klucza podpisującego i testów platformowych.
