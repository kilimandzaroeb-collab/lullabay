# Konfiguracja lokalnych przypomnień Androida

Kalendarz planuje lokalne, jednorazowe przypomnienia przez `flutter_local_notifications` i strefę urządzenia (`flutter_timezone` + `timezone`). Powiadomienie ma neutralny tytuł i treść, nie zawiera nazwy, miejsca ani notatki wydarzenia, jest ciche (bez dźwięku i wibracji), a jego widoczność na ekranie blokady jest prywatna. Zgoda na powiadomienia jest proszona dopiero po włączeniu przypomnienia w formularzu wydarzenia.

## Stan platformy w repozytorium

W repozytorium nie ma jeszcze katalogu `android/`. Wygeneruj platformę z katalogu głównego projektu:

```bash
flutter create --platforms=android .
```

Następnie sprawdź, czy wygenerowane pliki odpowiadają poniższym wymaganiom. Nie nadpisuj istniejących plików aplikacji ani własnego `applicationId` bez potrzeby.

## Gradle

Używana wersja `flutter_local_notifications` to `22.3.3`; wymaga Dart `3.10.0+` i Fluttera `3.38.1+`. Jej dokumentacja wymaga Android Gradle Plugin co najmniej `8.11.1`, `compileSdk` co najmniej `35`, Javy/Kotlina `17` oraz desugaringu. W `android/app/build.gradle` (Groovy) potrzebne są ustawienia:

```gradle
android {
    compileSdk 35

    defaultConfig {
        multiDexEnabled true
    }

    compileOptions {
        coreLibraryDesugaringEnabled true
        sourceCompatibility JavaVersion.VERSION_17
        targetCompatibility JavaVersion.VERSION_17
    }

    kotlinOptions {
        jvmTarget = JavaVersion.VERSION_17.toString()
    }
}

dependencies {
    coreLibraryDesugaring 'com.android.tools:desugar_jdk_libs:2.1.4'
}
```

Jeżeli wygenerowany projekt używa `build.gradle.kts`, odpowiedniki to:

```kotlin
android {
    compileSdk = 35

    defaultConfig {
        multiDexEnabled = true
    }

    compileOptions {
        isCoreLibraryDesugaringEnabled = true
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    kotlinOptions {
        jvmTarget = JavaVersion.VERSION_17.toString()
    }
}

dependencies {
    coreLibraryDesugaring("com.android.tools:desugar_jdk_libs:2.1.4")
}
```

Wersja Android Gradle Plugin w `settings.gradle(.kts)` powinna wynosić co najmniej `8.11.1`; zachowaj zgodny wrapper Gradle wygenerowany przez Flutter.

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

> Dokładne alarmy, cisza nocna, wielokrotne ponawianie i cykliczne wydarzenia nie są w tym zakresie wdrożone.

## Źródła konfiguracji

- [`flutter_local_notifications` 22.3.3 — Android setup](https://pub.dev/packages/flutter_local_notifications/versions/22.3.3#-android-setup)
- [`flutter_timezone` 5.1.1](https://pub.dev/packages/flutter_timezone/versions/5.1.1)
- [`timezone` 0.11.2](https://pub.dev/packages/timezone)
