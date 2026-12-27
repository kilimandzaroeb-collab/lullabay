# C8 — „1 sekunda wideo dziennie” — pierwszy lokalny wycinek

Data: 2026-12-12
Status: implementacja w repozytorium; build Android i test na urządzeniu pozostają do wykonania.

## Zakres

- Pierwszy wycinek jest Android-only. Inne platformy pokazują komunikat o braku obsługi.
- Użytkownik sam otwiera ekran nagrania i dotyka przycisku uruchomienia aparatu/mikrofonu; system Android prosi o wymagane uprawnienia. Nie ma nagrywania w tle ani przypomnień.
- Nagranie zatrzymuje się automatycznie po maksymalnie 1 sekundzie; można zatrzymać je wcześniej. Plik jest sprawdzany i przycinany lokalnie; klip bez ścieżki audio albo przekraczający 1000 ms nie jest zapisywany.
- Repozytorium ponownie egzekwuje limit jednego klipu na lokalną datę. Ręczne usunięcie klipu zwalnia ten dzień do ponownego nagrania. Nazwy plików są odporne na kolizje; odczyt poprawnego manifestu naprawia brakujące/zdublowane odwołania i czyści osierocone pliki wideo należące do C8.
- Klipy i scalony szkic są przechowywane w prywatnym katalogu aplikacji. Nie ma lokalizacji w uprawnieniach, synchronizacji C8, automatycznego wysyłania ani usług zewnętrznych. `allowBackup=false` pozostaje ustawione dla Androida.
- Użytkownik może obejrzeć sekwencję źródłowych klipów, scalić je ręcznie, obejrzeć wygenerowany szkic i usunąć pojedynczy klip, szkic albo cały projekt. Ręczne usunięcie szkicu wstrzymuje jego automatyczne odtworzenie dla tego samego zestawu klipów; dodanie/zmiana źródeł przywraca możliwość utworzenia nowego szkicu.
- Przejście aplikacji w tło zatrzymuje/porzuca aktywne nagranie; jeśli zmiana stanu nastąpi w trakcie startu zapisu, ekran czeka na wynik operacji i sprząta plik, zamiast równolegle zwalniać kontroler. Podgląd pauzuje odtwarzanie w tle, a błędy UI nie ujawniają tekstu wyjątków.
- Film można jawnie przekazać dalej wyłącznie z ekranu podglądu, po odtworzeniu niemal całej długości, przez arkusz systemowy. Sama aplikacja nie wybiera odbiorcy ani nie wysyła pliku.
- Po osiągnięciu pierwszych urodzin szkic jest tworzony lokalnie przy otwarciu/wznowieniu aplikacji, jeśli profil ma status dziecka i zawiera datę urodzenia oraz są zapisane klipy. Brak daty nie jest uzupełniany ani zgadywany; wstrzymany profil nie uruchamia automatycznego generowania. Zmiana zestawu źródłowych klipów unieważnia poprzedni szkic.

## Zależności i kompatybilność

- `camera 0.12.2`: Android SDK 24+; obsługuje podgląd, nagrywanie i zgody na aparat/mikrofon.
- `video_player 2.14.1`: odtwarzanie lokalnego wideo na Androidzie, SDK 24+.
- `pro_video_editor 2.56.0`: lokalne przycinanie/scalanie; pakiet jest przypięty do tej wersji i korzysta z Androidowego Media3. Jego konfiguracja Gradle wymaga `minSdk 24`.
- Aplikacja używa `flutter.minSdkVersion`; z bieżącego Fluttera jest to 24, zgodne z powyższymi wtyczkami. `camera` i `RECORD_AUDIO` zadeklarowano w manifeście; brak uprawnienia lokalizacji.
- `camera` oraz `pro_video_editor` są na licencji BSD-3-Clause według metadanych/źródła pakietu. Żaden pakiet FFmpeg nie został dodany.

## Pliki implementacji

- Modele/polityka: `lib/data/models/c8_video_project.dart`, `lib/domain/use_cases/c8_video_project_policy.dart`.
- Lokalny zapis: `lib/data/repositories/c8_video_project_repository.dart`.
- Scalanie i obsługa szkicu: `lib/data/services/c8_video_project_service.dart`, `lib/data/services/c8_video_film_renderer.dart`, `lib/data/services/c8_pro_video_editor_film_renderer.dart`.
- Walidacja/przycięcie audio-wideo: `lib/data/services/c8_pro_video_capture_processor.dart`.
- Udostępnianie po podglądzie: `lib/data/services/c8_video_film_share_service.dart`.
- UI: `lib/presentation/screens/c8_video_year_screen.dart`, `lib/presentation/screens/c8_video_capture_screen.dart`, `lib/presentation/screens/c8_video_preview_screen.dart`; wejście w Profilu i trasy w routerze.
- Start/wznowienie aplikacji sprawdza lokalną regułę pierwszych urodzin w `lib/main.dart`.

## Testy i ograniczenia weryfikacji

- Testy pure-Dart polityki, repozytorium i obsługi szkicu przeszły 14/14 (`TZ=Europe/Warsaw`): limit 1 sekundy i dnia lokalnego, ponowne nagranie po usunięciu, trwały zapis, usuwanie projektu, ręczne wstrzymanie auto-szkicu oraz reguła pierwszych urodzin.
- Oba widget testy w `test/widget/c8_video_year_screen_test.dart` przeszły 2/2 przy filtrowanym uruchomieniu `flutter test ... --plain-name 'shows'` (platforma nieobsługiwana i pusty projekt Android). Bieg bez filtra wcześniej timeoutował podczas kompilacji; próba izolowana ujawniła błędne sprzątanie `debugDefaultTargetPlatformOverride` po teście, które przeniosłem do `addTearDown`.
- Ukierunkowane `flutter analyze` (300 s), wcześniejsze `dart analyze` (120 s) oraz kolejne próby `dart analyze` (180 s, w tym dla routera/widget testu) nie zakończyły się diagnostyką; analiza statyczna pozostaje niepotwierdzona. Build Androida nie został wykonany (w środowisku brak skonfigurowanego Android SDK); runtime/native pluginów, uprawnień, realnego przycięcia, jakości scalania, odtwarzania i share sheet nie są potwierdzone.
- Przed wydaniem wymagane: build Android, instalacja na urządzeniu z i bez zgody na mikrofon, sprawdzenie 1000 ms i audio, limit daty lokalnej, usuwania, auto-szkicu, obejrzenia podglądu i odrębnego share sheet.
