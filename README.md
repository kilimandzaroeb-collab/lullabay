# Lullabay

Lullabay to lokalny, edukacyjny poradnik dla osób planujących ciążę, w ciąży oraz rodziców i opiekunów małych dzieci. Profile, kalendarz, dziennik opieki, ulubione materiały i ustawienia działają lokalnie na urządzeniu. Treści modułów są dołączone w `assets/data/`.

## Wymagania

- Flutter **3.50 lub nowszy** (wymagany przez obecną konfigurację AGP 9)
- Dart **3.10 lub nowszy**
- Android SDK i Java 17 do uruchamiania/buildów Androida

Repozytorium zawiera katalog `android/`. **Nie uruchamiaj `flutter create .`** — mogłoby to nadpisać istniejącą konfigurację. Katalogu `ios/` obecnie nie ma. W repozytorium znajduje się `gradle-wrapper.properties`, ale brakuje skryptów wrappera i `gradle-wrapper.jar`; przed buildem trzeba zapewnić zgodny wrapper albo systemowy Gradle. Szczegóły: [`docs/notifications_android_setup.md`](docs/notifications_android_setup.md).

## Uruchomienie

```bash
flutter doctor
flutter pub get
flutter devices
flutter run -d <id-urzadzenia>
```

Po dodaniu zależności uruchom `flutter pub get` i zapisz wynikowy `pubspec.lock` razem ze zmianą `pubspec.yaml`.

## Testy i analiza

```bash
flutter analyze
flutter test
```

`flutter analyze` i `flutter test` wymagają Flutter SDK; build Androida wymaga też Android SDK, Java 17 oraz dostępnego Gradle wrappera/systemowego Gradle. Emulator lub telefon jest potrzebny do weryfikacji zachowania platformowego. Sama obecność testów nie oznacza, że zostały uruchomione.

## Android — przypomnienia

Androidowy manifest i Gradle zawierają konfigurację odbiorników po restarcie oraz core-library desugaringu dla `flutter_local_notifications`. Przypomnienia używają alarmów niedokładnych. Przed wydaniem nadal trzeba wykonać `flutter pub get`, build i test powiadomień na urządzeniu. Instrukcja: [`docs/notifications_android_setup.md`](docs/notifications_android_setup.md).

## Wydanie Androida

Gdy `LULLABAY_APPLICATION_ID` nie jest ustawione, wariant debug używa tymczasowego identyfikatora `com.example.lullabay`. Jeśli ustawisz tę zmienną lub `-Plullabay.applicationId`, wskazany identyfikator trafia do `defaultConfig` i będzie użyty także przez debug. **Build release celowo zakończy się komunikatem o błędzie, dopóki nie zostanie podany trwały identyfikator pakietu i klucz podpisujący.** Release nie korzysta z klucza debugowego.

Przed `flutter build appbundle --release` ustaw poza repozytorium:

- `LULLABAY_APPLICATION_ID` — docelowy, nieprzykładowy identyfikator aplikacji;
- `LULLABAY_RELEASE_STORE_FILE` — ścieżka do keystore;
- `LULLABAY_RELEASE_STORE_PASSWORD`;
- `LULLABAY_RELEASE_KEY_ALIAS`;
- `LULLABAY_RELEASE_KEY_PASSWORD`.

Nie commituj keystore ani haseł. Ustalony `applicationId` powinien pozostać niezmienny po publikacji.

## Dokumentacja

- [Plan działania](docs/04_plan_dzialania.md)
- [Plan produktu](docs/PLAN.md)
- [Instrukcja użytkownika](docs/user_guide.md)
- [Emulator](docs/emulator.md)
- [Konfiguracja przypomnień Androida](docs/notifications_android_setup.md)
- [Statyczny audyt UX/UI i lista poprawek](docs/audyt_ux_ui_funkcjonalny_2026-12-12.md)

## Bieżący zakres i funkcje odłożone

Priorytetem bieżącego etapu jest doprowadzenie obecnej, lokalnej/offline aplikacji do działającego i weryfikowalnego stanu. Do czasu osobnej decyzji nie dodajemy nowych usług zewnętrznych integrujących się z aplikacją.

- **B6 — link do współdzielonych zadań:** odłożone na przyszłość. Kod backendu w `functions/` i dokumentacja pozostają jako materiał do ewentualnego powrotu, ale aplikacja Flutter nie jest zintegrowana z Firebase. W bieżącym etapie nie konfigurujemy Firebase, nie łączymy UI z Cloud Functions i nie wdrażamy tej funkcji. Wrócić do tematu po uruchomieniu i sprawdzeniu obecnej aplikacji oraz po osobnym potwierdzeniu zakresu.

## Status

Kod i dokumentacja są rozwijane. Testy backendu Node (10/10) i kontrola składni przeszły; część testów Fluttera również przeszła, ale pełne `flutter analyze` i `flutter test` nie są potwierdzone. W środowisku audytu kompilator Dart był zabijany z powodu braku pamięci, więc pełna suite wymaga ponowienia na odpowiednim runnerze. Build Androida i próba na urządzeniu nie zostały wykonane — środowisko nie ma Android SDK ani kompletnego wrappera/systemowego Gradle. Podpis produkcyjny wymaga osobnej konfiguracji; aplikacji nie należy traktować jako gotowej do publikacji.
