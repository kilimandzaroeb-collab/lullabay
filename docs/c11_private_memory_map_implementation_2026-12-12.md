# C11 — prywatna mapa wspomnień

**Zakres:** pierwszy wycinek Androida zgodny z pozycją C11 w `docs/roadmap_dodatkowe_wymagania_2026-12-12.md`.

## Decyzje użytkownika

- Podkład: internetowe kafelki OpenStreetMap (OSM). Przed ich pobraniem aplikacja informuje, że usługa kafelków widzi żądania, adres IP, oglądany obszar i poziom zbliżenia.
- Bieżąca lokalizacja: tylko po osobnym dotknięciu przycisku; wtedy, jeśli to konieczne, system prosi o uprawnienie. Brak śledzenia w tle.
- Domyślne dodawanie: ręczne wskazanie punktu na mapie; lokalizacja urządzenia jest opcjonalna.

## Zachowanie

- Dziennik opieki prowadzi do `/opieka/mapa-wspomnien`.
- Mapa nie pobiera kafelków przy samym otwarciu ekranu. Użytkownik najpierw widzi informację o prywatności i sam włącza mapę online. Nowe punkty są robocze i nie trafiają do zapisu, dopóki użytkownik nie poda nazwy, rodzaju oraz daty i nie potwierdzi formularza.
- Obsługiwane rodzaje: pierwsze miejsce, pierwszy krok, wizyta oraz inne wspomnienie. Użytkownik może ustawić punkt ręcznie, przesunąć roboczy punkt po jednorazowym odczycie lokalizacji, a następnie zapisać go lokalnie. Brak geokodowania i własnego serwera.
- Wspomnienia można przejrzeć na mapie/liście i usuwać pojedynczo po potwierdzeniu.
- Udostępnianie wymaga wyboru wpisów, jawnego podglądu i osobnego zatwierdzenia. Domyślnie treść eksportu pomija tytuły i dokładne współrzędne; zawiera rodzaj oraz datę. Opcjonalne współrzędne są zaokrąglane do 0,01° (przybliżony obszar rzędu kilometra, nie anonimizacja). Podgląd wyświetla dokładną treść, która trafi do systemowego arkusza udostępniania.

## Prywatność i OSM

- Dokładne punkty, tytuły i daty są zapisywane w pliku JSON w prywatnym katalogu aplikacji (`getApplicationSupportDirectory`). Nie ma szyfrowania aplikacyjnego, konta, synchronizacji ani kopii w chmurze. Obecny manifest Androida ma `allowBackup="false"`.
- Manifest deklaruje Internet oraz lokalizację zgrubną/precyzyjną. Sama deklaracja nie uruchamia okna zgody; `Geolocator.requestPermission()` jest osiągany wyłącznie po przycisku „Użyj bieżącej lokalizacji raz”. Nie dodano uprawnienia lokalizacji w tle.
- Kafelki są pobierane bezpośrednio z `https://tile.openstreetmap.org/{z}/{x}/{y}.png`, z widoczną atrybucją „© OpenStreetMap contributors”. `User-Agent` zawiera nazwę aplikacji, wersję i faktyczny identyfikator pakietu odczytany z metadanych instalacji (z wartością awaryjną dla środowiska testowego); nie ustawiamy `Referer`.
- Włączony jest wbudowany cache kafelków z docelowym limitem 32 MiB; redukcja rozmiaru działa w tle, więc limit może być chwilowo przekroczony podczas działania aplikacji. Nie nadpisujemy wieku świeżości, więc respektowane są nagłówki HTTP serwera. Nie ma pobierania z wyprzedzeniem ani funkcji map offline; buforowanie kafelków już oglądanych nie jest eksportem ani śledzeniem lokalizacji.
- Sam wybór lokalizacji nie jest wysyłany do geokodera ani serwera aplikacji. Żądania OSM mogą jednak ujawnić dostawcy przybliżony obszar mapy oraz adres IP.

## Weryfikacja i ograniczenia

- Ukierunkowane testy modelu, repozytorium i formatera eksportu: **10/10 zaliczonych**.
- Widget test ekranu (brak automatycznego odczytu lokalizacji, ręczne włączenie mapy, pojedynczy odczyt po dotknięciu): przygotowany, ale nie uzyskał wyniku — uruchomienia Fluttera zakończyły się limitem czasu bez diagnostyki testu. Nie jest to zaliczony widget test.
- `dart analyze` dla C11/ekranu i routingu przekroczył limit narzędzia bez diagnostyki. `dart format` zakończył się powodzeniem; podczas pierwszej próby testu wykryto i poprawiono zduplikowany argument `userAgentPackageName` przed kolejnymi próbami.
- Nie potwierdzono builda Androida, działania na emulatorze/telefonie, rzeczywistego okna uprawnień, pobierania kafelków ani zachowania systemowego arkusza udostępniania. To pierwszy wycinek Androida; nie deklaruje się gotowości iOS ani desktop.
