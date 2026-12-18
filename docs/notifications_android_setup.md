# Konfiguracja lokalnych przypomnień Androida

Kalendarz planuje lokalne, jednorazowe przypomnienia przez `flutter_local_notifications` i strefę urządzenia (`flutter_timezone` + `timezone`). Powiadomienie o wydarzeniu ma neutralny tytuł i treść, nie zawiera nazwy, miejsca ani notatki, jest ciche i prywatne na ekranie blokady; pojedyncze wydarzenie nie wywołuje ponowień. Osobno, wyłącznie po świadomym włączeniu w Profilu, można otrzymywać cykliczny, neutralny komunikat o nowej karcie „Dziś dla Was” (codziennie albo w poniedziałki, środy i piątki). Te powiadomienia są także niedokładne, prywatne i ciche. Żadna zgoda nie jest proszona przy uruchomieniu aplikacji.

## Stan platformy w repozytorium

W repozytorium nie ma jeszcze katalogu `android/`. Wygeneruj platformę z katalogu głównego projektu:

```bash
flutter create --platforms=android .
```

Następnie sprawdź, czy wygenerowane pliki odpowiadają poniższym wymaganiom. Nie nadpisuj istniejących plików aplikacji ani własnego `applicationId` bez potrzeby.

## Gradle

Używana wersja `flutter_local_notifications` to `22.3.3`; wymaga Dart `3.10.0+` i Fluttera `3.38.1+`. Dla tej wersji wtyczki dokumentacja wymaga AGP co najmniej `8.11.1`, `compileSdk` co najmniej `35`, Javy/Kotlina `17` oraz core library desugaringu.

**Ważne:** konfigurację desugaringu dodaje się w pliku modułu aplikacji `android/app/build.gradle` lub `android/app/build.gradle.kts`, nie w głównym `android/build.gradle(.kts)`. Nie twórz powtórzonych bloków `android`/`dependencies`; dopasuj wpisy do pliku i wersji AGP używanej w projekcie.

Dla `build.gradle` (Groovy) wymagane wpisy w module aplikacji:

```gradle
android {
    compileOptions {
        coreLibraryDesugaringEnabled true
        sourceCompatibility JavaVersion.VERSION_17
        targetCompatibility JavaVersion.VERSION_17
    }
}

dependencies {
    coreLibraryDesugaring 'com.android.tools:desugar_jdk_libs:2.1.4'
}
```

### Flutter 3.50 + AGP 9 + Kotlin DSL

Flutter 3.50 wymaga co najmniej AGP `9.1.1`, Gradle `9.3.1`, Javy `17` oraz KGP `2.4.10`, gdy KGP jest używany. Zestaw domyślny Fluttera 3.50 to AGP `9.3.1`, Gradle `9.5.0` i KGP `2.4.20`. W takim projekcie `kotlinOptions {}` jest przestarzałe; ustawienie celu Kotlin należy zapisać przez `kotlin { compilerOptions { ... } }`.

W pliku `android/app/build.gradle.kts` (Kotlin DSL), zachowując pozostałe ustawienia projektu, użyj publicznego typu AGP zamiast starego accessor `android {}`:

```kotlin
import com.android.build.api.dsl.ApplicationExtension

// Odczytaj wartości z pluginu Flutter przed konfigurowaniem typed DSL.
val flutterCompileSdkVersion = flutter.compileSdkVersion
val flutterNdkVersion = flutter.ndkVersion
val flutterMinSdkVersion = flutter.minSdkVersion
val flutterTargetSdkVersion = flutter.targetSdkVersion
val flutterVersionCode = flutter.versionCode
val flutterVersionName = flutter.versionName

extensions.configure<ApplicationExtension> {
    // Zachowaj tutaj dotychczasowe namespace, defaultConfig, buildTypes itd.
    compileSdk = flutterCompileSdkVersion
    ndkVersion = flutterNdkVersion

    compileOptions {
        isCoreLibraryDesugaringEnabled = true
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        minSdk = flutterMinSdkVersion
        targetSdk = flutterTargetSdkVersion
        versionCode = flutterVersionCode
        versionName = flutterVersionName
    }
}

kotlin {
    compilerOptions {
        jvmTarget = org.jetbrains.kotlin.gradle.dsl.JvmTarget.JVM_17
    }
}

dependencies {
    coreLibraryDesugaring("com.android.tools:desugar_jdk_libs:2.1.4")
}
```

Nie wklejaj tego przykładu jako drugiego, kompletnego pliku — przenieś istniejącą konfigurację Androida do `extensions.configure<ApplicationExtension> { ... }`, usuń z niej `kotlinOptions {}`, a pozostałe ustawienia zachowaj. W projektach tworzonych/migrowanych przez Flutter 3.50 pozostaw flagi zgodności `android.newDsl=false` i `android.builtInKotlin=false`, dopóki aplikacja i używane wtyczki nie zostaną osobno zmigrowane.

Wersje AGP/KGP sprawdza się w `android/settings.gradle(.kts)`, a wrapper Gradle w `android/gradle/wrapper/gradle-wrapper.properties`. W razie aktualizacji zachowaj wersje kompatybilne z używaną wersją Fluttera.

## Manifest

W `android/app/src/main/AndroidManifest.xml`, wewnątrz `<manifest>` i poza `<application>`, dodaj:

```xml
<uses-permission android:name="android.permission.RECEIVE_BOOT_COMPLETED" />
```

Wewnątrz `<application>` dodaj odbiorniki, aby zaplanowane powiadomienia przetrwały restart telefonu i aktualizację aplikacji:

```xml
<receiver
    android:name="com.dexterous.flutterlocalnotifications.ScheduledNotificationReceiver"
    android:exported="false" />
<receiver
    android:name="com.dexterous.flutterlocalnotifications.ScheduledNotificationBootReceiver"
    android:exported="false">
    <intent-filter>
        <action android:name="android.intent.action.BOOT_COMPLETED" />
        <action android:name="android.intent.action.MY_PACKAGE_REPLACED" />
        <action android:name="android.intent.action.QUICKBOOT_POWERON" />
        <action android:name="com.htc.intent.action.QUICKBOOT_POWERON" />
    </intent-filter>
</receiver>
```

Wtyczka deklaruje `POST_NOTIFICATIONS` i `VIBRATE`. Kod używa `AndroidScheduleMode.inexactAllowWhileIdle`, dlatego **nie** prosi o `SCHEDULE_EXACT_ALARM` ani `USE_EXACT_ALARM`. W zamian Android może dostarczyć przypomnienie z opóźnieniem zależnym od systemu i ustawień baterii.

## Weryfikacja na emulatorze

Po wygenerowaniu i skonfigurowaniu platformy:

```bash
flutter pub get
flutter analyze
flutter test
flutter run -d emulator-5554
```

W aplikacji dodaj wydarzenie z przypomnieniem, zaakceptuj (lub odrzuć) prośbę Androida, zamknij aplikację i sprawdź dostarczenie powiadomienia. Przy odmowie kalendarz i zapis wydarzenia nadal działają offline, ale system nie pokaże powiadomienia. Odmowa nie powoduje ponawiania próśb poza kolejnym świadomym włączeniem przypomnienia.

> Dokładne alarmy, cisza nocna, ponawianie przypomnienia o jednym wydarzeniu i cykliczne wydarzenia kalendarza nie są wdrożone. Powtarzalność dotyczy wyłącznie opcjonalnego, neutralnego komunikatu o karcie „Dziś dla Was” i wynika z wybranej przez użytkownika częstotliwości.

## Źródła konfiguracji

- [`flutter_local_notifications` 22.3.3 — Android setup](https://pub.dev/packages/flutter_local_notifications/versions/22.3.3#-android-setup)
- [`flutter_timezone` 5.1.1](https://pub.dev/packages/flutter_timezone/versions/5.1.1)
- [`timezone` 0.11.2](https://pub.dev/packages/timezone)
