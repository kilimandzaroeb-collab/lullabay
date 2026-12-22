# Stos technologiczny i stan architektury

## Wymagania środowiska

Wersje wymagane przez aktualny `pubspec.yaml` i Android Gradle Plugin:

- Flutter **3.50+**;
- Dart **3.10+**;
- Android Gradle Plugin 9.3.1, Gradle 9.5.0, Kotlin Gradle Plugin 2.4.20;
- Java/Kotlin JVM 17.

Aplikacja jest obecnie przygotowana dla Androida. Repozytorium nie zawiera katalogu `ios/`, dlatego wsparcie iOS nie zostało skonfigurowane ani zweryfikowane.

## Aktywna architektura danych

- **Treści edukacyjne:** lokalne pliki JSON w `assets/data/module_*.json`, ładowane przez `ModuleJsonLoader`; aplikacja może je wyświetlać offline.
- **Profil, kalendarz, dziennik, biblioteka i ustawienia:** lokalne dane JSON w `shared_preferences`.
- **Stan/UI:** Riverpod 3 (`flutter_riverpod`).
- **Routing:** `go_router`.
- **Przypomnienia:** `flutter_local_notifications`, `flutter_timezone` i `timezone`; Android używa alarmów niedokładnych.
- **PDF:** `pdf` i `printing`; eksport dziennika oraz pełnego modułu udostępnia systemowy panel.
- **Backend/synchronizacja:** brak aktywnego backendu. Dane nie są synchronizowane pomiędzy urządzeniami.

Isar, SQLite/Drift i stary szkielet repozytorium Isar nie należą już do aktywnej architektury MVP. Zbędny kod i deklarację Isar usunięto; po udostępnieniu Fluttera należy odświeżyć `pubspec.lock` przez `flutter pub get`.

## Weryfikacja

W repozytorium są testy jednostkowe i widgetowe. Nie ma obecnie workflow CI ani testów integracyjnych. W `android/` jest `gradle-wrapper.properties`, lecz brakuje skryptów wrappera i `gradle-wrapper.jar`; przed buildem trzeba zapewnić zgodny wrapper albo systemowy Gradle. Testy/analyze/build oraz zachowanie powiadomień, PDF i dostępności na urządzeniu muszą zostać uruchomione przed zamknięciem audytu.

```bash
flutter pub get
flutter analyze
flutter test
```

Wariant release Androida wymaga docelowego `applicationId` i klucza podpisującego przekazanych przez zmienne środowiskowe opisane w [`README.md`](../README.md). Build release nie korzysta z klucza debugowego.
