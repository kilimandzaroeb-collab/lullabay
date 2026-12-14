# Instrukcja — uruchomienie aplikacji Lullabay na emulatorze Android

## Wymagania wstępne (komputer lokalny)

1. **Flutter SDK 3.38.1 lub nowszy** (Dart 3.10+) — zainstalowany i dodany do `PATH`
2. **Android Studio** — zainstalowany (lub co najmniej Android SDK + emulator)
3. **Repozytorium sklonowane lokalnie:**
   ```bash
   git clone https://github.com/kilimandzaroeb-collab/lullabay.git
   cd lullabay
   ```

---

## Przygotowanie platformy Android

W aktualnym repozytorium nie ma katalogu `android/`. Z katalogu głównego wygeneruj pliki platformy:

```bash
flutter create --platforms=android .
```

Następnie zastosuj wymagania Gradle i manifestu opisane w [`notifications_android_setup.md`](notifications_android_setup.md). Zachowaj istniejący kod aplikacji i własny `applicationId`.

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

Oczekiwany wynik (przykład):
```
3 connected devices:

Android SDK built for x86_64 (mobile) • emulator-5554 • android-x64 • Android 14 (API 34) (emulator)
Web Server (web) • web-server • web-javascript • Flutter Tools
Chrome (web) • chrome • web-javascript • Google Chrome 126.0.6478.182
```

---

## Krok 3 — Instalacja zależności

```bash
flutter pub get
```

---

## Krok 4 — Uruchomienie aplikacji na emulatorze

```bash
flutter run -d android
```

Lub z konkretnym ID emulatora:
```bash
flutter run -d emulator-5554
```

---

## Krok 5 — Budowanie APK (testy zewnętrzne)

```bash
flutter build apk --release
```
Plik APK: `build/app/outputs/flutter-apk/app-release.apk`

Można zainstalować na emulatorze:
```bash
flutter install --release
```

---

## Rozwiązywanie problemów

| Problem | Rozwiązanie |
|---|---|
| `No connected devices found` | Uruchom emulator ręcznie (Android Studio → Device Manager → Play) |
| `flutter: command not found` | Dodaj Flutter SDK do `PATH` (`export PATH="$PATH:$HOME/flutter/bin"`) |
| `Gradle build failed` | Uruchom `flutter clean`, następnie `flutter pub get` |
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
- Książki: `books/ksiazki_szczegoly.md`
