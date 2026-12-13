# Lullabay — poradnik edukacyjny dla rodziców

Aplikacja mobilna (Flutter 4.x, Android z opcją iOS) oparta na materiałach literatury z folderu Google Drive (`books/`).

## Szybki start (po sklonowaniu repozytorium)

> **Uwaga:** Po sklonowaniu repozytorium (`git clone ...`) brakuje plików platformy (`android/`, `ios/`). Uruchom najpierw:
>
> ```bash
> flutter create .
> flutter pub get
> flutter run -d android
> ```
>
> `flutter create .` utworzy brakujące pliki (`android/AndroidManifest.xml`, itp.).

## Szybki start (emulator)

```bash
flutter pub get
flutter run -d android
```

Aplikacja zostanie uruchomiona na emulatorze Android. Jeśli nie masz emulatora:

```bash
flutter devices          # sprawdź dostępne urządzenia
flutter emulators --launch <id>  # uruchom emulator
```

## Budowanie APK (testy)

```bash
flutter build apk --release
# Plik: build/app/outputs/flutter-apk/app-release.apk
```

## Struktura projektu

```
lib/
├── main.dart
├── core/
│   ├── design/              # Kolory, fonty, typografia
│   ├── animations/          # Mikroanimacje (fadeSlideUp, gentlePulse)
│   ├── constants/
│   └── providers/           # Riverpod providers
├── data/
│   ├── models/              # Modele (ContentItem, Module)
│   ├── repositories/        # Dostęp do bazy (offline)
│   └── sources/             # JSON z materiałów literatury
├── domain/
│   └── use_cases/           # Logika biznesowa
└── presentation/
    ├── screens/             # Ekrany (Home, Module)
    ├── widgets/             # Własne komponenty UI
    └── routing/             # Go Router
assets/
├── images/                  # 6 ilustracji SVG (moduły)
├── data/                    # 6 plików JSON z treścią modułów
└── fonts/
docs/
├── 01_poc.md
├── 02_technologia.md
├── 03_ui_ux.md
├── 04_plan_dzialania.md
└── user_guide.md
books/
├── ksiazki_szczegoly.md     # 31 książek z folderu Google Drive
└── rekomendacje.md          # 12 dodatkowych rekomendacji
```

## Dokumentacja

- `docs/01_poc.md` — Proof of Concept
- `docs/02_technologia.md` — Flutter 4.x, argumentacja
- `docs/03_ui_ux.md` — Design System (Natural Warm, Playfair + Inter)
- `docs/04_plan_dzialania.md` — Roadmap (Fazy 0–5)
- `docs/user_guide.md` — Poradnik użytkownika aplikacji

## Materiały źródłowe

- `books/ksiazki_szczegoly.md` — 31 książek z folderu Google Drive
- `assets/data/module_*.json` — 6 modułów opartych na literaturze

## Status projektu

- [x] Faza 0 — Inicjalizacja repozytorium, struktura Flutter
- [x] Faza 1 — Design System i prototyp ekranów
- [x] Faza 2 — Architektura i baza danych offline (`Isar`, `Riverpod`)
- [x] Faza 3 — Treść i moduły (6 JSON z literatury, eksport PDF, nawigacja)
- [x] Faza 4 — Dostępność (`Semantics`), tryb nocny (`Midnight`), ilustracje SVG, testy
- [ ] Faza 5 — MVP i Wydanie (budowanie APK, testy na emulatorze, dokumentacja)

## Zasady współpracy
Użytkownik wskazuje kierunek i zatwierdza etapy. Programista (agent) implementuje i prezentuje wyniki. Każdy etap wymaga akceptacji przed przejściem dalej.

## Repozytorium
`https://github.com/kilimandzaroeb-collab/lullabay`
