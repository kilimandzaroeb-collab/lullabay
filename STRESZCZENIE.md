# Lullabay — streszczenie projektu dla recenzenta

**Stan dokumentu:** 12.12.2026

**Cel:** przekazać kontekst produktu i repozytorium osobie, która będzie weryfikować kod, poprawiać błędy, uruchamiać testy i rozwijać aplikację.

## 1. Krótki opis

**Lullabay** to polskojęzyczna, lokalna aplikacja edukacyjna i organizer dla osób planujących ciążę, osób w ciąży, rodziców i innych opiekunów małych dzieci. Łączy materiały informacyjne dopasowane do wybranego etapu z kalendarzem i dziennikiem codziennej opieki. Główne założenie techniczne to **offline-first**: treści są dołączone do aplikacji, a profil, wydarzenia, wpisy i preferencje są przechowywane na urządzeniu.

Aplikacja ma charakter edukacyjny. Nie zastępuje konsultacji medycznej, nie diagnozuje, nie interpretuje indywidualnych wyników ani objawów i nie prowadzi triage’u. Treści wymagające aktualnej wiedzy klinicznej powinny przejść osobną weryfikację merytoryczną.

**Najważniejsza decyzja zakresowa:** priorytetem jest doprowadzenie obecnej aplikacji do uruchamialnego i zweryfikowanego stanu. Nie dodawać teraz integracji Firebase ani nowych usług zewnętrznych bez osobnej decyzji. Funkcja B6 — współdzielenie trzech zadań przez link — jest odłożona na przyszłość.

## 2. Dla kogo i po co

Docelowi użytkownicy:

- osoby planujące ciążę lub będące w ciąży;
- rodzice i opiekunowie małych dzieci;
- partnerzy i inne osoby wspierające rodzinę;
- osoby szukające przystępnie podanej, edukacyjnej wiedzy o ciąży i pierwszych latach życia dziecka.

Produkt kładzie nacisk na spokojny, niewartościujący język, możliwość korzystania bez konta, lokalne przechowywanie danych i dostęp do pełnego katalogu niezależnie od personalizacji. Wybrana rola, perspektywa treści, etap i zainteresowania mają dopasowywać widok — nie służą do wnioskowania o stanie zdrowia.

## 3. Główna nawigacja i funkcje aplikacji

Główna powłoka ma pięć zakładek: **Dla mnie**, **Etap**, **Wiedza**, **Kalendarz** i **Profil**. Nowa osoba przechodzi onboarding; istniejący profil kieruje do aplikacji. Profil można edytować, a aplikacja obsługuje m.in. wybór wyglądu Jasny/Ciemny/System.

### Treści i personalizacja

- Sześć podstawowych obszarów treści: **Ciąża, Sen, Żywienie, Rozwój, Rodzicielstwo, Zabawy**. Moduły są zapisane jako JSON-y w `assets/data/` i mogą być czytane offline.
- Widok Etap dobiera dostępne treści do wybranego kontekstu, tygodnia ciąży lub wieku dziecka. Dane treści są szerokimi zakresami, nie osobnym opisem każdego tygodnia; obecny katalog rozwoju dziecka kończy się na zakresie 6–12 miesięcy.
- Katalog Wiedza ma lokalne wyszukiwanie, filtry, ulubione i historię otwieranych materiałów. Ekran „Zapytaj” wyszukuje w dostępnej bibliotece; nie jest generatywnym chatbotem ani poradą medyczną.
- Dashboard pokazuje m.in. rekomendacje lokalne, kartę „Dziś dla Was”, tygodniowe podsumowanie i najbliższe wydarzenie. Ustawienia podpowiedzi i powiadomień są lokalne i opcjonalne.
- Dostępne są m.in. szybkie presety onboardingu, lokalny słownik synonimów, tryb pauzy treści oraz ręczny tryb nocny/dyżuru. B13 ma też pierwszy lokalny, opt-in wycinek dopasowujący porę wyłącznie opcjonalnych powiadomień o karcie „Dziś dla Was”, na podstawie jawnie otwartych powiadomień i z ograniczoną historią. C13 to domyślnie wyłączone, neutralne potwierdzenia po udanym zapisie wpisu Dziennika. Nie należy zakładać, że wszystkie elementy roadmapy są aktywne tylko dlatego, że opisano je w dokumentacji.

### Kalendarz i dziennik

- Kalendarz obsługuje lokalne wydarzenia, ich edycję, statusy, filtrowanie i widok listy/miesiąca.
- Android może planować lokalne, jednorazowe, **niedokładne** przypomnienia. Nie jest to push z serwera. Generator sugerowanych terminów nie jest wdrożony.
- Dziennik zapisuje zdarzenia opieki, m.in. karmienia, sen i pieluchy; obejmuje formularze, timer i eksporty.
- Oś czasu zdrowotna B8 używa tego samego lokalnego dziennika i obejmuje ręcznie dodane badania, wizyty, objawy i leki. Użytkownik wybiera pozycje do PDF; aplikacja nie interpretuje ich medycznie.
- C10 porównuje wybrane własne wpisy miesiąc do miesiąca. Nie porównuje użytkownika z innymi osobami ani z normami.

### Eksporty i lokalne narzędzia

W kodzie znajdują się m.in. eksporty PDF modułów, dziennika/osi zdrowotnej, karty wsparcia i ręcznie składanego albumu; eksport wybranych wydarzeń do ICS; oraz jawne udostępnianie tekstu listu lub nagrania przez systemowy panel. Samo wygenerowanie eksportu nie wysyła go automatycznie — dalszą aplikację lub odbiorcę wybiera użytkownik.

Dodatkowe pierwsze wycinki funkcji lokalnych:

- **B1:** widget Androida pokazujący czas od ostatniego zapisanego karmienia; to widget ekranu głównego, nie gwarantowany widget ekranu blokady.
- **B4:** głosowe rozpoczęcie szkicu wpisu na Androidzie. Rozpoznawanie uruchamia użytkownik; wpis wymaga sprawdzenia i ręcznego potwierdzenia — brak stałego nasłuchiwania i automatycznego zapisu.
- **C4:** ręczne nagranie bajki głosem rodzica, lokalny zapis i odsłuch; bez TTS, klonowania głosu i wysyłania nagrania do usługi sieciowej.
- **C5–C6:** lokalne listy do Skrzynki czasu oraz ręcznie składany album PDF z wybranych zdjęć i jawnie wybranych wpisów.
- **C7:** opcjonalne, lokalne podsumowanie wybranych wpisów z własnego okna czasu; brak ocen, diagnoz i przypomnień.
- **C8:** Androidowy projekt „1 sekunda wideo dziennie”: ręczne nagrania, lokalny montaż/podgląd i jawne udostępnienie po obejrzeniu. Brak nagrywania w tle i automatycznego wysyłania.
- **C9:** generowane lokalnie dźwięki z ograniczonym timerem i Androidowym odtwarzaniem w tle. Funkcja wymaga dodatkowej recenzji bezpieczeństwa pediatryczno-audiologicznego; nie należy przedstawiać jej jako terapii ani gwarancji snu.
- **C11:** prywatna mapa wspomnień z lokalnymi pinezkami; pobieranie kafelków mapy OSM jest jawnie uruchamiane przez użytkownika.
- **B17:** statyczny pokaz gościnny z danymi demonstracyjnymi, bez dostępu do profilu.

Opis powyżej odzwierciedla obecność logiki i ekranów w kodzie; nie oznacza, że każdy przepływ został zweryfikowany na urządzeniu.

## 4. Stack technologiczny

### Aplikacja

- **Flutter 3.50+ / Dart 3.10+**; środowisko użyte w audycie: Flutter 3.50.4, Dart 3.14.4.
- **Riverpod 3 / `flutter_riverpod`** — providery i zarządzanie stanem.
- **`go_router`** — routing i pięć gałęzi głównej nawigacji.
- **`shared_preferences` + JSON** — profil, kalendarz, dziennik i preferencje lokalne; lokalne treści edukacyjne pochodzą z assets JSON.
- **`flutter_local_notifications`, `flutter_timezone`, `timezone`** — lokalne przypomnienia i obsługa lokalnego czasu.
- **`pdf`, `printing`, `share_plus`** — generowanie PDF i jawne przekazanie pliku/tekstu do systemowego panelu udostępniania.
- Dodatkowe wtyczki: `camera`, `video_player`, `pro_video_editor`, `record`, `just_audio`, `image_picker`, `image`, `path_provider`, `flutter_map`, `geolocator`, `latlong2` i `package_info_plus`.
- Własny design system: paleta Natural Warm, Playfair Display i Inter oraz ilustracje dołączone w assets.

### Android i backend

- Android: Kotlin dla mostków platformowych, Gradle Kotlin DSL, AGP 9.3.1, Gradle 9.5.0, Kotlin Gradle Plugin 2.4.20; projekt wymaga JDK 17 i Android SDK.
- Oddzielny pakiet `functions/` to Node.js 22, `firebase-functions` 7.4.1 i `firebase-admin` 13.10.0. Zawiera serwerowy szkic callable Cloud Functions i model domenowy B6, a nie aktywnego klienta Firebase w Flutterze.
- Repozytorium zawiera też scaffolding `linux/`, `macos/`, `web/` i `windows/`, ale obecny produkt jest przygotowywany przede wszystkim na Androida. Katalogu `ios/` nie ma; nie deklarować gotowości iOS ani pełnej obsługi innych platform bez osobnego builda i testu.

## 5. Architektura i układ repozytorium

Warstwy Dart są rozdzielone według odpowiedzialności:

- `lib/core/` — design system, providery, ustawienia, usługi platformowe i narzędzia wspólne;
- `lib/data/` — modele, lokalne repozytoria, źródła JSON i usługi eksportu/media;
- `lib/domain/` — obliczenia i czyste przypadki użycia (np. rekomendacje, wyszukiwanie, porównanie miesięcy);
- `lib/presentation/` — routing, ekrany i widgety;
- `assets/data/`, `assets/fonts/`, `assets/images/` — treści i zasoby aplikacji;
- `android/` — manifest, Gradle i kod natywny Androida;
- `functions/` — oddzielny backendowy szkic B6;
- `test/unit/`, `test/widget/` i `test/widget_test.dart` — testy Dart/Flutter;
- `docs/` — plan produktu, wymagania, decyzje i notatki implementacyjne.

W repo jest 52 pliki testów jednostkowych oraz 22 widgetowe i główny `test/widget_test.dart`. Nie znaleziono osobnego katalogu testów integracyjnych ani workflow CI. Roadmapa (`docs/PLAN.md`, `docs/roadmap_dodatkowe_wymagania_2026-12-12.md`) opisuje też przyszłe, nieaktywne prace — nie jest listą funkcji dostępnych użytkownikowi.

## 6. Dane, prywatność i granice integracji

- Aplikacja nie ma w tej chwili aktywnego logowania, synchronizacji danych, chmurowej kopii zapasowej ani backendu klienta. Profil, kalendarz i dziennik działają lokalnie.
- Dane w `shared_preferences` i lokalne pliki nie są dodatkowo szyfrowane przez aplikacyjną warstwę MVP. Dokładne współrzędne C11 zapisuje się w lokalnym pliku JSON bez szyfrowania aplikacyjnego.
- Kafelki mapy C11 pobierane są z `tile.openstreetmap.org`. Dostawca kafelków otrzymuje żądania, adres IP, oglądany obszar i poziom zbliżenia. Odczyt lokalizacji urządzenia jest osobną, jednorazową akcją po dotknięciu przycisku; brak śledzenia w tle.
- Eksport przez systemowy share sheet może przenieść wybrane dane poza aplikację dopiero po akcji użytkownika. C4/C5/C6/B8 mają w dokumentacji dodatkowe ostrzeżenia i ograniczenia zakresu.
- **Firebase/B6 jest odłożone.** Backend w `functions/` i pliki-szkielety pozostają do ewentualnego wykorzystania w przyszłości, ale funkcje nie są wdrożone, a Flutter nie wywołuje API. Nie tworzyć projektu/konfiguracji Firebase, nie łączyć klienta ani nie wdrażać funkcji w obecnym etapie.
- W wycinku B8 nie ma diagnozy, interpretacji wyników, obliczania dawek leków, triage ani przypomnień o lekach. Treści o ciąży i zdrowiu wymagają redakcyjnej/klinicznej oceny przed deklarowaniem ich jako zweryfikowanych porad.

## 7. Funkcje nieaktywne lub ograniczone

- **B5:** współdzielona baza/konta i synchronizacja opiekunów nie są zaimplementowane.
- **B6:** link gościa do trzech zadań jest świadomie odłożony; ekran przygotowania ma wyłączone tworzenie linku, ekran gościa nie realizuje przepływu, a backend pozostaje niepodłączony i niewdrożony.
- Kalendarz nie ma generatora sugerowanych terminów.
- Materiały dla dziecka kończą się obecnie na zakresie 6–12 miesięcy; aplikacja nie powinna sugerować, że ma treści dla starszych etapów.
- A2 ma jedynie szkielet harmonogramu powtórek; brak zatwierdzonego katalogu treści i aktywnego UI. A4 ma model/wyszukiwanie, ale brak uzupełnionego słowniczka i pełnego przepływu UI.
- Roadmapa zawiera inne propozycje, które nie są implementacją: nie dodawać ich do oceny „gotowe” bez przeglądu kodu i testów.

## 8. Stan weryfikacji i znane problemy

### Wyniki cząstkowe

- W `functions/`: `npm test` — **10/10** oraz `npm run check` — sprawdzenie składni `index.js` i `src/b6_domain.js` zakończone powodzeniem.
- Flutter: przeszły wybrane, osobno uruchomione testy jednostkowe. Przykłady z audytu: `night_feeding_preference_test.dart` — 8/8 z `TZ=Europe/Warsaw`; 70 testów z dalszej części zestawu przeszło osobno. Oddzielny tymczasowy harness dla 11 plików `package:test` uzyskał 58/58. Wyniki te mogą się pokrywać i **nie oznaczają przejścia pełnej suite**.
- Niektóre ukierunkowane widgety również przeszły w filtrowanych przebiegach, ale nie jest to pełna weryfikacja aplikacji.

### Nierozstrzygnięte

- Pełne `flutter test` nie uzyskało końcowego wyniku; pełne `flutter analyze` również nie zostało potwierdzone.
- Podczas uruchomień w kontenerze z ok. 2 GiB RAM system OOM killer zabijał `dart:frontend_server` przy ok. 1,0–1,16 GiB RSS. Związane z tym komunikaty kompilatora i zawieszenie na `loading` nie dowodzą błędu asercji w aplikacji. Pełną suite należy ponowić na runnerze z większą pamięcią.
- Build Androida i weryfikacja na emulatorze/telefonie nie zostały wykonane. W środowisku audytu brakowało Android SDK i systemowego Gradle; repo zawiera `gradle-wrapper.properties`, ale brakuje skryptów wrappera i `gradle-wrapper.jar`.
- Release nie jest gotowy: trzeba ustawić trwały `applicationId` i zewnętrzny klucz podpisujący. Nie commitować keystore ani haseł.
- Nie ma CI, który automatycznie uruchamiałby analizę, testy i build.
- Backend `functions/package.json` wymaga Node 22; lokalny Node podczas części audytu był 20.20.2. `npm audit --omit=dev` zgłaszał umiarkowane alerty; przed ewentualnym użyciem backendu należy sprawdzić je ponownie na Node 22. Firebase/B6 pozostaje poza bieżącym zakresem.

## 9. Proponowana lista startowa dla recenzenta

1. Przeczytać [`README.md`](README.md), [`docs/user_guide.md`](docs/user_guide.md), [`docs/PLAN.md`](docs/PLAN.md), [`docs/04_plan_dzialania.md`](docs/04_plan_dzialania.md) i [`docs/roadmap_dodatkowe_wymagania_2026-12-12.md`](docs/roadmap_dodatkowe_wymagania_2026-12-12.md). Dokumenty specyficzne dla modułów są w `docs/`.
2. Zainstalować Flutter 3.50+, Dart 3.10+, JDK 17 i Android SDK; zapewnić zgodny Gradle wrapper albo systemowy Gradle. Nie uruchamiać `flutter create .`, bo Android scaffold już istnieje.
3. Uruchomić podstawowe kontrole:
   ```bash
   flutter doctor
   flutter pub get
   flutter analyze
   flutter test
   flutter run -d <id-urzadzenia>
   ```
   Do testów pełnej suite wybrać runner z większą pamięcią niż bieżący kontener.
4. Sprawdzić Androidowe ścieżki platformowe: zgody i przypomnienia, eksport PDF/ICS, systemowe udostępnianie, mikrofon, aparat/wideo, dźwięk w tle, lokalną lokalizację i mapę.
5. Przed wydaniem sprawdzić prywatność lokalnych wpisów i C11, dostępność na urządzeniu, treści edukacyjne oraz release signing.
6. Nie implementować Firebase/B6 w ramach bieżącego zakresu. Jeśli ten rozwój zostanie kiedyś wznowiony, osobno zatwierdzić projekt Firebase, koszty, region, App Check, sekrety, klient Flutter, secure storage, domenę/linki Androida i testy emulatora.

## 10. Najważniejsze dokumenty

- [`README.md`](README.md) — wymagania, uruchomienie i bieżący zakres.
- [`docs/user_guide.md`](docs/user_guide.md) — przepływy widoczne dla użytkownika i ograniczenia.
- [`docs/02_technologia.md`](docs/02_technologia.md) — stack i architektura danych.
- [`docs/PLAN.md`](docs/PLAN.md) — plan produktu.
- [`docs/roadmap_dodatkowe_wymagania_2026-12-12.md`](docs/roadmap_dodatkowe_wymagania_2026-12-12.md) — funkcje, kryteria i statusy.
- [`docs/notifications_android_setup.md`](docs/notifications_android_setup.md) — konfiguracja powiadomień Androida.
- [`docs/b6_guest_tasks_design_2026-12-12.md`](docs/b6_guest_tasks_design_2026-12-12.md) — B6 jako projekt odłożony; nie jest zgodą na bieżącą integrację.
- [`docs/b8_health_timeline_design_2026-12-12.md`](docs/b8_health_timeline_design_2026-12-12.md), [`docs/c11_private_memory_map_implementation_2026-12-12.md`](docs/c11_private_memory_map_implementation_2026-12-12.md) — ograniczenia zdrowotne/prywatnościowe i architektura C11.

---

**Ważna zasada przekazania:** roadmapę traktować jako plan, nie jako dowód ukończenia. Każdą funkcję przed uznaniem jej za gotową sprawdzić w kodzie, uruchomić jej testy, przeprowadzić build dla platformy docelowej i — dla funkcji platformowych — wykonać test na emulatorze lub urządzeniu.
