# Plan działania — Roadmap i struktura projektu

> **Uwaga:** nadrzędnym dokumentem produktowym jest **`docs/PLAN.md`** (plan aplikacji dla przyszłych rodziców i rodziców małych dzieci — 20 sekcji: nawigacja, dashboard, katalog, kalendarz, prywatność, MVP). Ten plik zawiera roadmapę techniczną i strukturę repozytorium; `docs/05_personalizacja.md` — notatki implementacyjne personalizacji.

## Aktualny postęp implementacji (12.12.2026)

- Etap 1: profil użytkownika i onboarding; profil zapisuje też rolę dopasowaną do wybranego etapu (osoba w ciąży, mama, tata, opiekun, partner/partnerka i inne opcje).
- MVP #2: pięciozakładkowa nawigacja, dashboard i podstawowy katalog.
- Etap 3: oś czasu ciąży (tygodnie) i dziecka (miesiące), z jawnym oznaczeniem szerokich zakresów dostępnych treści; karta ciąży pokazuje orientacyjne porównanie wielkości do owocu lub warzywa. Ekran Etap i pełny materiał obsługują też opcjonalne sekcje „Zmiany w ciele i samopoczuciu” oraz „Ciekawostki”, z odrębnymi źródłami etapu i zgodnością ze starszymi JSON-ami.
- Kalendarz: lokalne wydarzenia (dodawanie, edycja/przełożenie, zakończenie, anulowanie i usuwanie), filtry statusu i rodzaju, widok listy oraz miesiąca i zapis offline w `shared_preferences`; typ sugestii jest przygotowany w modelu i filtrze, ale źródło wydarzeń sugerowanych nie jest jeszcze wdrożone.
- Przypomnienia: Androidowe, lokalne powiadomienie jednorazowe; zgoda jest proszona przy włączeniu, a domyślna treść nie ujawnia szczegółów wydarzenia. Powtarzanie wydarzeń odłożono.
- Wiedza: wyszukiwanie materiałów w treści JSON, filtry etapu i modułu, otwieranie szczegółu, lokalne ulubione oraz historia do 50 ostatnio otwieranych materiałów (`shared_preferences`; dostęp z katalogu i dashboardu).
- Retencja bez presji: karta „Dziś dla Was” dobierana do etapu, roli i zainteresowań; pominięcie ukrywa ją na dziś, tematy można wyciszać, a częstotliwość zmienić w Profilu. Opcjonalny neutralny komunikat Androida ma zgodę wyłącznie po włączeniu. Dashboard zawiera też tygodniowe podsumowanie bez ocen i serii.

**Zakres dalszych prac:** repozytorium nie zawiera jeszcze katalogu platformy `android/`, więc trzeba wygenerować Android scaffold i zastosować konfigurację opisaną w `docs/notifications_android_setup.md`; zależności powiadomień wymagają Dart `3.10.0+` i Fluttera `3.38.1+`. Kod powiadomień o wydarzeniach i opcjonalnej karcie jest przygotowany, ale nie został uruchomiony ani zweryfikowany, bo w środowisku nie ma Flutter SDK ani platformy Android. Testy nowych funkcji profilu, biblioteki i codziennej karty także pozostają do uruchomienia po udostępnieniu SDK. Przypomnienia wydarzeń są jednorazowe i niedokładne; nie wymagają uprawnienia do dokładnych alarmów. Powtarzanie wydarzeń kalendarza odłożono; cykliczność dotyczy wyłącznie osobno włączanego komunikatu o nowej karcie. W Wiedzy dostępne są filtry etapu oraz modułu, natomiast filtry typu i czasu czytania wymagają metadanych, których obecne JSON-y jeszcze nie zawierają. Nie są też zapisane daty weryfikacji treści. Obecne JSON-y zawierają szerokie przedziały, a nie osobną treść dla każdego tygodnia lub miesiąca.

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

### Faza 2 — Architektura i Baza danych (tydzień 5–6)
- [ ] Implementacja `data/models/` — modele treści (JSON z materiałów PDF)
- [ ] Konfiguracja `isar` (baza NoSQL) dla treści offline — `local_content.dart`
- [ ] Konfiguracja `riverpod` — state management — `providers.dart`
- [ ] Konfiguracja `riverpod` — state management
- [ ] Implementacja `domain/use_cases/` — logika: pobierz etap ciąży, wyszukaj temat
- [ ] Zatwierdzenie przez użytkownika: czy baza danych działa poprawnie offline?

### Faza 3 — Treść i Moduły (tydzień 7–10) — W TRAKCIE
- [x] Konwersja materiałów z folderu `books/` do formatu aplikacji (JSON / SQLite) — `assets/data/module_*.json`
- [x] Implementacja modułów MVP (6): Ciąża, Sen, Żywienie, Rozwój, Rodzicielstwo, Zabawy — `assets/data/`
- [x] Implementacja nawigacji (`go_router`) i przejść między ekranami — `routing/app_router.dart`
- [x] Implementacja notatek użytkownika i eksport PDF (`pdf` + `printing`) — `core/utils/pdf_export.dart`
- [ ] Zatwierdzenie przez użytkownika: czy treść jest poprawnie przedstawiona?

### Faza 4 — Dostępność i UI/UX (tydzień 11–12) — W TRAKCIE
- [x] Pełna implementacja `Semantics` (screen reader) — `home_screen.dart`, `module_screen.dart`
- [x] Testy kontrastu i rozmiaru przycisków — `test/widget/accessibility_test.dart`
- [x] Tryb nocny (`Midnight` paleta) — `ThemeData.dark()` w `main.dart`
- [x] Animacje i ilustracje (SVG, CustomPainter) — `assets/images/module_*.svg`
- [ ] Testy użytkowników (min. 3 osoby z grupy docelowej)
- [ ] Zatwierdzenie przez użytkownika: czy aplikacja jest czytelna i dostępna?

### Faza 5 — MVP i Wydanie (tydzień 13–14)
- [ ] Budowanie APK (Android) — `flutter build apk --release`
- [ ] Testy na emulatorze Android (Android Emulator / Firebase Test Lab)
- [ ] Dokumentacja użytkownika (krótki poradnik w aplikacji)
- [ ] Przygotowanie repozytorium GitHub (README z opisem projektu)
- [ ] Zatwierdzenie przez użytkownika: czy aplikacja jest gotowa do testów zewnętrznych?

---

## Struktura repozytorium GitHub

```
lullabay/
├── README.md                 # Opis projektu, technologie, jak uruchomić
├── .gitignore
├── pubspec.yaml              # Flutter 4.x, zależności
├── lib/
│   ├── main.dart
│   ├── core/
│   │   ├── design/           # Kolory, fonty, komponenty
│   │   ├── animations/       # Mikroanimacje
│   │   └── constants/        # Stałe aplikacji
│   ├── data/
│   │   ├── models/           # Klasy modeli (Dart)
│   │   ├── repositories/     # Dostęp do bazy i plików
│   │   └── sources/          # JSON / SQLite init z materiałów
│   ├── domain/
│   │   └── use_cases/        # Logika biznesowa
│   └── presentation/
│       ├── screens/          # Ekrany (Ciąża, Moduły, Notatki)
│       ├── widgets/          # Własne komponenty UI
│       └── routing/          # Go Router
├── assets/
│   ├── fonts/                # Inter, Playfair Display
│   ├── images/               # Ilustracje SVG
│   └── data/                 # Pliki treści (JSON z materiałów PDF)
├── docs/
│   ├── 01_poc.md
│   ├── 02_technologia.md
│   ├── 03_ui_ux.md
│   └── 04_plan_dzialania.md  (ten plik)
├── books/                    # Lista książek i rekomendacje
│   ├── ksiazki_szczegoly.md
│   └── rekomendacje.md
└── test/
    ├── unit/
    ├── widget/
    └── integration/
```

---

## Zasady współpracy (użytkownik → programista)

1. **Użytkownik wskazuje kierunek** — określa tematykę, zatwierdza design, decyduje o priorytetach.
2. **Programista (ja) proponuje i implementuje** — przedstawiam rozwiązania techniczne, implementuję kod, prezentuję wyniki.
3. **Zatwierdzenie etapowe** — każdy etap (POC, Design, Treść, Dostępność, MVP) wymaga akceptacji użytkownika przed przejściem dalej.
4. **Iteracja** — po każdej fazie użytkownik może wprowadzić zmiany (np. zmiana kolorów, dodanie modułu, zmiana kolejności treści).
5. **Dokumentacja** — wszystko zapisywane w `docs/` i `README.md`, żeby projekt był czytelny i możliwy do kontynuacji przez innych.

---

## Decyzje do podjęcia przez użytkownika (przed rozpoczęciem implementacji)

- [ ] **Nazwa aplikacji**: `Lullabay` — zatwierdzona
- [ ] **Kolory**: `Natural Warm` (Clay, Sand, Leaf, Cream) — zatwierdzone
- [ ] **Fonty**: Playfair Display + Inter — zatwierdzone
- [ ] **Ilustracje**: własne, wektorowe, brak zdjęć — zatwierdzone
- [ ] **Backend**: **czysto lokalny (offline-first, Isar + JSON)** z opcjonalną synchronizacją w przyszłości (Firebase / Supabase) — zatwierdzone
- [ ] **Moduły MVP**: Ciąża, Sen, Żywienie, Rozwój, Rodzicielstwo, Zabawy — zatwierdzone (6 modułów)
- [ ] **Język**: polski na start — zatwierdzone

---

## Status
*Oczekuje na zatwierdzenie przez użytkownika. Po akceptacji — rozpoczęcie Fazy 0 (przygotowanie repozytorium i środowiska).*
