# Lullabay — poradnik edukacyjny dla rodziców

Aplikacja mobilna (Flutter 4.x, Android z opcją iOS) oparta na materiałach literatury z folderu Google Drive (`books/`).

## Szybki start (po sklonowaniu repozytorium — WAŻNE!)

> **Uwaga:** Repozytorium GitHub (`https://github.com/kilimandzaroeb-collab/lullabay`) zawiera pliki `.dart` z poprawkami (`c6aebde` i późniejsze), ale **nie zawiera plików platformy** (`android/`, `ios/`). Po sklonowaniu lokalnie musisz wykonać `flutter create .`, aby Flutter wygenerował brakujące pliki (`android/AndroidManifest.xml`, itp.).
>
> **Ważne:** Upewnij się, że masz najnowszą wersję repozytorium (`git pull origin main`). Poprzednie wersje (`HEAD~1`) zawierały błędy składni (`);` zamiast poprawnego zamknięcia `Semantics`), które zostały naprawione w commit `c6aebde` (dodano brakujące `)` w `home_screen.dart` i `module_screen.dart`).

```bash
# Po sklonowaniu (lub w istniejącym katalogu projektu):
git pull origin main        # pobierz najnowszą wersję z poprawkami
flutter create .            # utwórz pliki platformy (android/, ios/)
flutter pub get              # zainstaluj zależności
flutter run -d android       # uruchom aplikację na emulatorze
```

## Sprawdzenie poprawności plików przed uruchomieniem

Jeśli widzisz błąd `Can't find ')' to match '('` przy `return Semantics(` — oznacza to, że lokalnie masz starą wersję plików (`HEAD~1`, przed poprawką `c6aebde`). Wykonaj:

```powershell
# Sprawdź ostatni commit:
git log --oneline -1

# Jeśli pokazuje coś innego niż "c6aebde Poprawka składni...":
git pull origin main

# Sprawdź zawartość pliku (powinien mieć '));' w ostatnich liniach):
tail -n 5 lib/presentation/screens/home_screen.dart
tail -n 5 lib/presentation/screens/module_screen.dart
```

Oczekiwany wynik (`tail -n 5`):
```
          ],
        ),
      ),
    ));
  }
}
```

Jeśli widzisz `    );` (bez drugiego `)`) — masz starą wersję (`HEAD~1`). Wykonaj `git pull origin main`.

## Budowanie APK (testy zewnętrzne)

```bash
flutter build apk --release
# Plik: build/app/outputs/flutter-apk/app-release.apk
```

Można zainstalować na emulatorze:
```bash
flutter install --release
```

## Instrukcja uruchomienia emulatora

Zobacz: `docs/emulator.md`

W skrócie:
```bash
flutter devices              # sprawdź dostępne urządzenia
flutter emulators             # lista emulatorów
flutter emulators --launch <id>  # uruchom emulator
flutter run -d android        # uruchom aplikację
```

## Testy dostępności

Aplikacja zawiera wbudowane testy (`test/widget/accessibility_test.dart`). Można je uruchomić:

```bash
flutter test test/widget/accessibility_test.dart
```

## Dokumentacja projektu

- POC: `docs/01_poc.md`
- Technologia: `docs/02_technologia.md`
- UI/UX: `docs/03_ui_ux.md`
- Plan: `docs/04_plan_dzialania.md`
- Użytkownik: `docs/user_guide.md`
- Instrukcja emulatora: `docs/emulator.md`
- Książki: `books/ksiazki_szczegoly.md`
- Rekomendacje: `books/rekomendacje.md`

## Status faz

- Faza 0 — Inicjalizacja repozytorium ✅ (`613027f`)
- Faza 1 — Design System + prototyp ekranów ✅ (`b0ec705`)
- Faza 2 — Architektura + baza danych offline ✅ (`34b9380`)
- Faza 3 — Treść i moduły ✅ (`a749729`)
- Faza 4 — Dostępność + UI/UX ✅ (`52706e5`)
- Faza 5 — MVP i Wydanie ✅ (`db77cee` → `c6aebde`)

Repozytorium online: `https://github.com/kilimandzaroeb-collab/lullabay`
