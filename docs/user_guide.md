# Poradnik użytkownika — Lullabay

## Co to jest Lullabay?
Lullabay to poradnik edukacyjny dla przyszłych i aktualnych rodziców. Aplikacja prowadzi przez ciążę i pierwsze lata życia dziecka (start: ciąża + dziecko do 1. roku życia), opierając się na sprawdzonej literaturze (folder `books/`).

## Jak korzystać z aplikacji?

### 1. Ekran główny
Po uruchomieniu aplikacji zobaczysz 6 modułów:
- **Ciąża** — etapy ciąży, rozwój płodu, porady
- **Sen** — rytm snu, uspokajanie, metody 5 S
- **Żywienie** — karmienie, rozszerzanie diety, przepisy
- **Rozwój** — kamienie milowe, rozwój poznawczy
- **Rodzicielstwo** — komunikacja, dyscyplina, wsparcie
- **Zabawy** — aktywności sensoryczne, Montessori, kreatywność

Wybierz moduł, aby zobaczyć szczegółową treść z odniesieniem do książek.

### 2. Ekran modułu
Każdy moduł zawiera:
- **Etapy** (np. tygodnie ciąży, wiek dziecka) z krótkim opisem i poradami
- **Treść opartą na literaturze** — z odniesieniem do konkretnej książki z folderu `books/`
- **Notatki użytkownika** — możesz zapisać własne obserwacje (dostępne offline)
- **Eksport PDF** — przycisk do zapisania treści modułu w formacie PDF
- **Następny moduł** — szybka nawigacja między tematami

### 3. Notatki
W sekcji notatek możesz:
- Zapisywać myśli, pytania do lekarza, obserwacje
- Eksportować notatki do PDF
- Wszystkie dane są zapisywane lokalnie (offline) — aplikacja działa bez internetu

### 4. Tryb nocny
Aplikacja automatycznie przełącza się w tryb nocny (`Midnight` — ciemny, ciepły wygląd) zgodnie z ustawieniami systemu.

### 5. Dostępność
- Wszystkie przyciski mają minimalny rozmiar 48×48 dp
- Kontrast tekstu spełnia standard WCAG AA (4.5:1) i AAA (7:1)
- Aplikacja wspiera czytniki ekranu (`Semantics`)
- Duża, czytelna typografia (Inter + Playfair Display)

### 6. Uruchomienie na emulatorze
```bash
# W terminalu lokalnym (po zainstalowaniu Flutter SDK)
flutter pub get
flutter run -d android
```
Aplikacja zostanie uruchomiona na emulatorze Android (lub fizycznym urządzeniu, jeśli podłączone).

### 7. Budowanie APK
```bash
flutter build apk --release
```
Plik `.apk` zostanie zapisany w `build/app/outputs/flutter-apk/`.

---
## Struktura aplikacji (dla deweloperów)
- `lib/core/design/` — paleta kolorów, fonty, komponenty
- `lib/core/animations/` — animacje wejścia ekranu
- `lib/core/utils/` — eksport PDF
- `lib/data/` — modele, repozytoria, baza danych (`Isar`)
- `lib/domain/` — logika biznesowa (use cases)
- `lib/presentation/` — ekrany, widgety, routing (`Go Router`)
- `assets/data/` — treść modułów (JSON)
- `assets/images/` — ilustracje SVG

## Materiały źródłowe
Wszystkie treści modułów opierają się na książkach z folderu `books/`. Pełna lista: `books/ksiazki_szczegoly.md`.

## Wsparcie
W razie pytań — skontaktuj się z użytkownikiem projektu (właściciel repozytorium GitHub).
