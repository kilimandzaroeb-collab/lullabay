# B5 — konfiguracja Firebase dla Androida

**Cel:** przygotować własny projekt Firebase do pierwszego, Androidowego etapu B5.

**Stan:** instrukcja; w repozytorium nie ma projektu Firebase ani plików konfiguracji. Nie dodawaj jeszcze lokalnych danych do chmury.

## Wybrane decyzje

- Platforma pierwszego etapu: Android.
- Backend: Firebase Authentication + Cloud Firestore.
- Logowanie: Google Sign-In, osobne konto na opiekuna.
- Zaproszenie do wspólnej przestrzeni będzie oddzielnym, jednorazowym i wygasającym tokenem; nie użyje linku logowania Firebase i nie będzie zawierać klucza E2EE.
- Google Sign-In ma służyć wyłącznie do uwierzytelnienia konta. Nie włącza dostępu do Google Drive ani Google Calendar i nie powinien żądać ich zakresów OAuth.

## Identyfikator Androida w obecnym repo

- `namespace`: `com.example.lullabay`.
- Domyślny `applicationId` dla builda developerskiego: `com.example.lullabay`.
- Build release wymaga osobnego, stałego ID przez `LULLABAY_APPLICATION_ID` lub `-Plullabay.applicationId`; nie publikować release z `com.example.lullabay`.
- Można zarejestrować aplikację developerską teraz, a po ustaleniu stałego ID dodać osobną aplikację Android w Firebase. SHA fingerprinty debug i release są odrębne.

## Kroki w Firebase Console

1. Utwórz osobny projekt developerski Firebase w koncie organizacji/właściciela projektu. Zdecyduj, kto ma dostęp administracyjny i kto odpowiada za billing/retencję.
2. Przed utworzeniem Firestore wybierz region po przeglądzie opóźnień, wymogów lokalizacji danych i kosztów. Nie zostawiaj produkcyjnej bazy w trybie publicznego testowania.
3. Dodaj aplikację Android z package ID `com.example.lullabay` dla bieżącego builda developerskiego. Po ustaleniu produkcyjnego ID zarejestruj je oddzielnie.
4. Włącz Firebase Authentication → Google jako provider. Skonfiguruj tylko podstawowe uwierzytelnienie; nie dodawaj zakresów Drive/Calendar.
5. W Firebase Console dodaj SHA-1 fingerprint debugowego certyfikatu. Dla release dodaj fingerprinty certyfikatu, którym faktycznie podpisywana będzie aplikacja. Nie wysyłaj ani nie zapisuj w repozytorium prywatnego klucza podpisującego, pliku keystore ani jego haseł.
6. Utwórz Cloud Firestore z zamkniętymi regułami dostępu. Nie wybieraj publicznego „test mode” dla danych rodzinnych. Reguły docelowe będą ograniczać odczyt/zapis do aktywnych członków przestrzeni.
7. App Check skonfigurujemy osobno po uruchomieniu Auth/Firestore w buildzie developerskim; App Check nie zastępuje reguł dostępu ani E2EE.

## Konfiguracja FlutterFire lokalnie

Na komputerze z Firebase CLI, Flutter SDK i projektem Firebase:

```bash
firebase login
dart pub global activate flutterfire_cli
flutterfire configure --project <FIREBASE_PROJECT_ID> --platforms android
```

Wybierz istniejący projekt i aplikację Android o ID `com.example.lullabay`. FlutterFire CLI generuje `lib/firebase_options.dart` i Androidową konfigurację projektu (`android/app/google-services.json`). Następnie, dopiero w ramach implementacji, doda się kompatybilne zależności:

```bash
flutter pub add firebase_core firebase_auth cloud_firestore google_sign_in
```

Nie dodawaj ręcznie Gradle pluginów Firebase przed wygenerowaniem konfiguracji przez FlutterFire. Przy dodawaniu później iOS lub innego targetu ponownie uruchom `flutterfire configure` z jawnym wyborem platform.

### Konfiguracja a sekrety

- `google-services.json` i wygenerowany `firebase_options.dart` zawierają identyfikatory konfiguracji projektu, nie klucz prywatny konta serwisowego. Dodaj je do workspace/repo dopiero dla właściwego projektu i po sprawdzeniu polityki repo.
- **Nigdy** nie umieszczaj w aplikacji ani repozytorium pliku service-account JSON, prywatnego klucza OAuth, klucza podpisującego aplikację, haseł ani tokenów CI. Nie wklejaj ich do czatu.
- Firebase Auth będzie widzieć UID oraz podstawowe dane konta Google (np. e-mail). Treści profilu rodzinnego, Dziennika i kalendarza nie wolno wysłać jako plaintext — E2EE jest osobną warstwą aplikacji.

## SHA fingerprint — debug

Na maszynie z Android SDK uruchom w katalogu projektu:

```bash
cd android
./gradlew signingReport
```

Skopiuj **SHA-1** wariantu debug do ustawień aplikacji Android w Firebase. Zachowaj lokalny klucz debugowy i nie udostępniaj jego hasła. Dla release powtórz proces dla rzeczywistego certyfikatu podpisującego. W tym środowisku Agenta nie ma Android SDK, więc fingerprintu/builda nie mogę wygenerować ani zweryfikować.

## Minimalny plan testu po konfiguracji

1. Uruchomić aplikację developerską i potwierdzić zalogowanie Google na dwóch osobnych kontach testowych.
2. Sprawdzić, że użytkownik niezalogowany i członek spoza przestrzeni nie może czytać/zapisywać jej dokumentów (testy Firebase Emulator + reguły Firestore).
3. Sprawdzić zaproszenie osobno od logowania: jednorazowość, wygaśnięcie, anulowanie i brak klucza rodzinnego w linku.
4. Potwierdzić na warstwie Firestore cache/emulatora, że widoczny payload treści rodzinnych jest wyłącznie szyfrogramem; metadane członkostwa i operacji pozostają minimalne.
5. Zasymulować równoległe edycje offline, tombstone, cofnięcie dostępu i utratę klucza odzyskiwania przed importem prawdziwych danych.
6. Dopiero po podglądzie i zgodzie użytkownika migrować wybrane dane lokalne; wpisów sprzed synchronizacji nie przypisywać retrospektywnie konkretnemu autorowi.

## Oficjalne instrukcje

- [Firebase setup dla Fluttera](https://firebase.google.com/docs/flutter/setup)
- [Firebase Authentication: federated identity / Google Sign-In](https://firebase.google.com/docs/auth/flutter/federated-auth)
- [Firebase Security Rules i Authentication](https://firebase.google.com/docs/rules/rules-and-auth)
- [Firestore offline data](https://firebase.google.com/docs/firestore/manage-data/enable-offline)
- [Firebase App Check dla Fluttera](https://firebase.google.com/docs/app-check/flutter/default-providers)
