# Konfiguracja lokalnych przypomnień Androida

Kalendarz planuje lokalne, jednorazowe przypomnienia przez `flutter_local_notifications` i strefę urządzenia (`flutter_timezone` + `timezone`). Powiadomienie o wydarzeniu ma neutralny tytuł i treść, nie zawiera nazwy, miejsca ani notatki, jest ciche i prywatne na ekranie blokady; pojedyncze wydarzenie nie wywołuje ponowień. Osobno, wyłącznie po świadomym włączeniu w Profilu, można otrzymywać cykliczny, neutralny komunikat o nowej karcie „Dziś dla Was” (codziennie albo w poniedziałki, środy i piątki). Żadna zgoda nie jest proszona przy uruchomieniu aplikacji.

## Stan platformy w repozytorium

Katalog `android/` **już istnieje i jest śledzony w Git**. Nie uruchamiaj `flutter create .` ani nie generuj ponownie platformy — zmodyfikowałoby to istniejącą konfigurację aplikacji.

W aktualnych plikach:

- `android/app/build.gradle.kts` włącza core-library desugaring i `desugar_jdk_libs:2.1.4`;
- manifest deklaruje `RECEIVE_BOOT_COMPLETED` i odbiorniki przypomnień oraz odtwarzania alarmów po restarcie/aktualizacji;
- `android/settings.gradle.kts` ustawia AGP `9.3.1`, KGP `2.4.20`, a `android/gradle/wrapper/gradle-wrapper.properties` wskazuje Gradle `9.5.0`. W repozytorium brakuje jednak skryptów `gradlew` / `gradlew.bat` i `gradle-wrapper.jar` (są wykluczone przez `android/.gitignore`); przed buildem trzeba udostępnić zgodny wrapper albo sprawdzić dostępność systemowego Gradle;
- projekt używa Javy i Kotlin JVM 17 oraz typed DSL AGP (`ApplicationExtension`).

Konfiguracja jest zastosowana statycznie, ale nadal wymaga `flutter pub get`, kompilacji i sprawdzenia na urządzeniu. `pubspec.lock` nie zawiera jeszcze wszystkich zadeklarowanych zależności powiadomień; po udostępnieniu Flutter SDK wygeneruj i zapisz lockfile.

Cykliczne podpowiedzi są planowane na 10:00 w lokalnej strefie urządzenia. Kolejną datę wyznaczamy kalendarzowo, a nie przez dodanie stałych 24 godzin, aby zachować tę godzinę przy zmianie czasu letniego/zimowego. Dodano testy regresyjne dla strefy `Europe/Warsaw`; wymagają uruchomienia w Flutterze.

## Wymagania i Gradle

Projekt wymaga Fluttera **3.50+** z powodu używanej konfiguracji AGP 9.3.1 (sama wtyczka `flutter_local_notifications` 22.3.3 wymaga niższej wersji). Wtyczka wymaga core-library desugaringu, Javy/Kotlina 17 i odpowiedniego Android SDK. Zmiany powinny pozostać w module aplikacji `android/app/build.gradle.kts`; nie dodawaj drugiego bloku `android` ani nie przenoś desugaringu do głównego `android/build.gradle.kts`.

Jeśli aktualizujesz konfigurację, zachowaj publiczny typ AGP zamiast niezgodnego starego accessor `android {}` i sprawdź zgodność wersji Flutter/AGP/Gradle/KGP. Flagi zgodności `android.newDsl=false` oraz `android.builtInKotlin=false` pozostają w `android/gradle.properties`.

## Manifest

Manifest zawiera:

- `android.permission.RECEIVE_BOOT_COMPLETED` poza `<application>`;
- `ScheduledNotificationReceiver`;
- `ScheduledNotificationBootReceiver` z akcjami `BOOT_COMPLETED`, `MY_PACKAGE_REPLACED` oraz akcjami szybkiego restartu obsługiwanymi przez część urządzeń.

Wtyczka scala własne wymagane wpisy, w tym `POST_NOTIFICATIONS` i `VIBRATE`. Kod używa `AndroidScheduleMode.inexactAllowWhileIdle`, dlatego **nie** prosi o `SCHEDULE_EXACT_ALARM` ani `USE_EXACT_ALARM`. Android może dostarczyć przypomnienie z opóźnieniem zależnym od systemu i ustawień baterii.

## Weryfikacja

Po udostępnieniu Flutter SDK zgodnego z projektem:

```bash
flutter pub get
flutter analyze
flutter test
flutter run -d <id-emulatora-lub-telefonu>
```

Na Androidzie 13+ sprawdź zgodę i odmowę powiadomień, przyszłe przypomnienie kalendarza, neutralny komunikat „Dziś dla Was”, restart telefonu oraz zmianę strefy czasu. Przy odmowie kalendarz i zapis wydarzenia nadal działają offline, ale system nie pokaże powiadomienia. Nie zakładaj, że konfiguracja jest zweryfikowana samym parsowaniem manifestu.

## Podpis release

Wariant debug pozostaje uruchamialny bez klucza. Jeśli `LULLABAY_APPLICATION_ID` i `-Plullabay.applicationId` są nieustawione, używa tymczasowego `com.example.lullabay`; ustawiony identyfikator trafia do `defaultConfig`, więc obowiązuje też dla debug. Release nie używa podpisu debugowego. Przed `flutter build appbundle --release` ustaw poza repozytorium trwały `LULLABAY_APPLICATION_ID` oraz:

- `LULLABAY_RELEASE_STORE_FILE`;
- `LULLABAY_RELEASE_STORE_PASSWORD`;
- `LULLABAY_RELEASE_KEY_ALIAS`;
- `LULLABAY_RELEASE_KEY_PASSWORD`.

Gradle przerwie build release czytelnym błędem, jeśli identyfikator nadal jest przykładowy albo brakuje podpisu. Nie commituj keystore ani haseł.

## Zakres niewdrożony

Dokładne alarmy, cisza nocna, ponawianie przypomnienia o jednym wydarzeniu i cykliczne wydarzenia kalendarza nie są wdrożone. Powtarzalność dotyczy wyłącznie osobno włączanego, neutralnego komunikatu o karcie „Dziś dla Was” i wynika z wybranej przez użytkownika częstotliwości.

## Źródła konfiguracji

- [`flutter_local_notifications` 22.3.3 — Android setup](https://pub.dev/packages/flutter_local_notifications/versions/22.3.3#-android-setup)
- [`flutter_timezone` 5.1.1](https://pub.dev/packages/flutter_timezone/versions/5.1.1)
- [`timezone` 0.11.2](https://pub.dev/packages/timezone)
