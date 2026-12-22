# Instrukcja — uruchomienie aplikacji Lullabay na emulatorze Android

## Wymagania wstępne (komputer lokalny)

1. **Flutter SDK 3.50 lub nowszy** (Dart 3.10+) — zainstalowany i dodany do `PATH`
2. **Android Studio** — zainstalowany (lub co najmniej Android SDK + emulator)
3. **Java 17** do kompilacji Androida
4. **Repozytorium sklonowane lokalnie:**
   ```bash
   git clone https://github.com/kilimandzaroeb-collab/lullabay.git
   cd lullabay
   ```

---

## Przygotowanie platformy Android

Repozytorium zawiera już katalog `android/`. **Nie uruchamiaj `flutter create .`** ani nie generuj ponownie całej platformy. Zainstaluj wymagane SDK, a potem z katalogu głównego wykonaj `flutter pub get` i sprawdź konfigurację opisaną w [`notifications_android_setup.md`](notifications_android_setup.md). Uwaga: w repozytorium jest tylko `gradle-wrapper.properties` — skrypty `gradlew` / `gradlew.bat` i `gradle-wrapper.jar` nie są obecnie dostępne. Przed buildem trzeba zapewnić zgodny wrapper albo potwierdzić dostępność systemowego Gradle.

## Krok 1 — Utworzenie emulatora (jeśli brak)

W Android Studio:
- Tools → Device Manager → Create Device
- Wybierz model (np. Pixel 7, Pixel 4)
- Wybierz system (rekomendowany: API 34 — Android 14)
- Zakończ i uruchom emulator (przycisk Play)

Lub z terminala (jeśli `avdmanager` jest w `PATH`):
```bash
avdmanager create avd -n lullabay_emulator -k "system-images;android-34;google_apis;x86_64" -d "pixel_7"
```

---

## Krok 2 — Sprawdzenie dostępnych urządzeń

```bash
flutter devices
```

Wynik powinien zawierać uruchomiony emulator lub podłączone urządzenie Android, np. `emulator-5554`. Projekt nie zawiera konfiguracji iOS; pozostałe platformy nie są tu objęte instrukcją.

---

## Krok 3 — Instalacja zależności

```bash
flutter pub get
```

---

## Krok 4 — Uruchomienie aplikacji na emulatorze

```bash
flutter run -d <id-urzadzenia-android>
```

Lub z konkretnym ID emulatora:
```bash
flutter run -d emulator-5554
```

---

## Krok 5 — Budowanie debug APK (testy lokalne)

```bash
flutter build apk --debug
```
Plik APK: `build/app/outputs/flutter-apk/app-debug.apk`

Można zainstalować wariant debug na emulatorze:
```bash
flutter install -d emulator-5554
```

**Release nie jest wariantem do tych prób:** wymaga docelowego `applicationId` i własnego klucza podpisującego. Instrukcje znajdują się w [`README.md`](../README.md); build release pozostaje zablokowany bez tych danych.

---

## Rozwiązywanie problemów

| Problem | Rozwiązanie |
|---|---|
| `No connected devices found` | Uruchom emulator ręcznie (Android Studio → Device Manager → Play) |
| `flutter: command not found` | Dodaj Flutter SDK do `PATH` (`export PATH="$PATH:$HOME/flutter/bin"`) |
| `Gradle build failed` | Sprawdź Android SDK, Java 17 oraz dostępność zgodnego Gradle wrappera/systemowego Gradle; po naprawie konfiguracji uruchom `flutter clean`, następnie `flutter pub get` |
| `No emulator launched` | Sprawdź listę: `flutter emulators`, uruchom: `flutter emulators --launch <id>` |

---

## Testy dostępności na emulatorze

Aplikacja zawiera wbudowane testy (`test/widget/accessibility_test.dart`). Można je uruchomić:

```bash
flutter test test/widget/accessibility_test.dart
```

---

## Dokumentacja

- POC: `docs/01_poc.md`
- Technologia: `docs/02_technologia.md`
- UI/UX: `docs/03_ui_ux.md`
- Plan: `docs/04_plan_dzialania.md`
- Użytkownik: `docs/user_guide.md`
- Treści modułów: pliki JSON w `assets/data/module_*.json`
