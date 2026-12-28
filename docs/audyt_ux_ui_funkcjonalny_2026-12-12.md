# Lullabay — przegląd UX/UI i funkcjonalności

- **Data:** 12.12.2026
- **Repozytorium bazowe:** `main`, commit `6c1707b`
- **Status:** przegląd statyczny; po raporcie zastosowano poprawki opisane w sekcji „Status poprawek”. **Audyt nie jest zamknięty** — testów, analizatora Dart i kompilacji Androida nadal nie uruchomiono.

> Ustalenia poniżej opisują stan repozytorium w chwili bazowego przeglądu. Nie wszystkie pozostają aktualnymi defektami kodu; status wdrożenia znajduje się w sekcji poniżej.

## Status poprawek

**Zastosowano statycznie (bez potwierdzenia wykonaniem na Flutterze/urządzeniu):**

- Android: dodano desugaring i odbiorniki powiadomień; release nie używa klucza debugowego i jest blokowany bez stałego `applicationId` oraz podpisu.
- Dostępność: przyciemniono teal CTA i tekst pomocniczy, zastąpiono puste asercje pomiarami WCAG AA oraz rozmiarem rzeczywistego przycisku formularza.
- Profil: błędy save/clear są propagowane i pozostawiają poprzedni stan; błędy są pokazywane bez nawigacji. EDD może być przeterminowany, a początkowa data date pickera jest ograniczana do prawidłowego zakresu.
- Pomiary: pola wzrostu/wagi akceptują pustą wartość, ale odrzucają tekst niepoprawny, wartości ujemne i nieskończone.
- Etap dziecka: dobór treści/rekomendacji nie spada już na ostatni zakres po końcu danych; widok wyjaśnia brak treści po 12. miesiącu.
- Kalendarz: usunięto niedziałający filtr „Sugestie” i dodano komunikat o niedostępności; błędne rekordy są izolowane, czytelne wpisy pozostają widoczne, normalny zapis jest blokowany, a jawna naprawa archiwizuje poprzedni zapis.
- Błędy ładowania: dodano retry dla profilu, modułu, biblioteki treści i ustawień podpowiedzi; błędy ulubionych/historii nie są już przedstawiane jako pusty katalog.
- Eksport PDF modułu został podłączony do wielostronicowego udostępniania. README, instrukcja Androida i roadmapa zostały skorygowane; usunięto nieużywany provider z `UnimplementedError`.
- Nawigacja: szczegół modułu, „Zapytaj”, dziennik opieki i edycja profilu mają jawny przycisk powrotu oraz obsługę systemowego Wstecz. Powrót używa stosu GoRoutera, a bez historii prowadzi do bezpiecznej zakładki; z pozostałych zakładek systemowy Wstecz wraca do strony głównej, a onboarding cofa krok. Edycja profilu zachowuje ten sam fallback po zapisie.
- Powiadomienia: wyznaczanie następnej godziny 10:00 używa lokalnej daty kalendarzowej zamiast dodawania stałych dób, co zapobiega przesunięciu godziny przy zmianie czasu. Dodano testy regresyjne dla obu zmian czasu w Warszawie; wynik testów pozostaje nieznany.
- Dostępność: zwiększono do minimum 48×48 dp małe cele dotykowe w katalogu, onboardingu i formularzu karmienia; dodano testy geometrii przycisków ulubionych i formularza.
- PDF: generowanie odseparowano od systemowego udostępniania, dodano stopki z numeracją stron i większy limit wielostronicowych eksportów; dodano testy poprawności nagłówka PDF i pustego dziennika.
- Motyw: Profil udostępnia wybór Jasny/Ciemny z lokalnym zapisem przez `shared_preferences` i osobnymi paletami. Opcję System usunięto; starsza zapisana wartość `system` jest odczytywana jako motyw Jasny.

**Nadal otwarte / wymagające decyzji lub środowiska:**

- `pubspec.lock` nadal nie zawiera wpisów dla zadeklarowanych zależności powiadomień i zachowuje nieaktualny wpis Isar po usunięciu tej zależności z `pubspec.yaml`; trzeba wygenerować go od nowa przez Flutter SDK / `flutter pub get`.
- W katalogu Android jest `gradle-wrapper.properties`, ale brak skryptów `gradlew` / `gradlew.bat` i `gradle-wrapper.jar` (wyklucza je `android/.gitignore`). Przed buildem trzeba zapewnić zgodny wrapper albo potwierdzić systemowy Gradle.
- Nie uruchomiono testów, `flutter analyze`, formatowania ani builda w tym środowisku. Dodano testy parsera pomiarów i profilu, kalendarza, nawigacji, celów dotykowych, DST powiadomień, generowania PDF i lokalnego zapisu preferencji motywu; wyniki nowych testów nadal wymagają potwierdzenia w lokalnym Flutterze.
- Nie sprawdzono powiadomień, PDF, układu, czytnika ekranu, touch targets ani trybów odmowy zgody na emulatorze/urządzeniu.
- Docelowy identyfikator Androida i klucz podpisujący pozostają niepodane; release jest celowo niedostępny do czasu ich konfiguracji.
- Kalendarz i reszta modułów rozwoju nadal nie mają nowych treści dla dziecka po 12. miesiącu; UI nie przypisuje mu błędnie ostatniego zakresu.

## Wnioski w skrócie

Kod obejmuje pięć zakładek nawigacji, onboarding i edycję profilu, katalog oraz wyszukiwanie lokalnych treści, kalendarz, dziennik opieki i lokalne przechowywanie preferencji. Przegląd wykazał kilka dobrych, świadomych decyzji (działanie offline, puste stany, potwierdzenia usuwania, prywatna treść przypomnień), ale również blokery i ryzyka wymagające sprawdzenia na SDK/urządzeniu.

Najważniejsze pozycje:

- **P1:** konfiguracja Androida nie zawiera odbiorników harmonogramu powiadomień ani desugaringu wymaganego w instrukcji projektu; dostarczanie przypomnień nie zostało zweryfikowane.
- **P1:** test dostępności zawiera asercję sprzeczną z aktualną paletą i powinien zakończyć się niepowodzeniem.
- **P1 przed publikacją:** Android nadal używa identyfikatora `com.example.lullabay` i podpisu debugowego dla wariantu release.
- **P2:** przy błędzie zapisu profilu ekran edycji zamyka się tak, jakby zapis się udał; edycja przeterminowanego EDD może wywołać asercję date pickera.
- **P2:** filtr „Sugestie” w kalendarzu nie ma źródła danych; eksport PDF modułu jest pustym szkieletem.
- **P2:** są brakujące ścieżki retry, błędy mapowane na puste dane, przypadek utraty widoczności kalendarza przy pojedynczym uszkodzonym rekordzie oraz kontrast części CTA poniżej WCAG AA.

## Zakres przeglądu

Przejrzano routing i dolną nawigację, ekran główny i jego sekcje, Etap, moduł, katalog Wiedza i wyszukiwanie, onboarding i formularz profilu, kalendarz z formularzem wydarzeń, dziennik opieki z formularzami i timerami, providerzy/repozytoria lokalne, usługę powiadomień, eksporty, testy, manifest i konfigurację Gradle.

To **przegląd kodu**, nie test akceptacyjny. Nie symulowano dotyku, klawiatury, skalowania tekstu, czytnika ekranu, trybu offline na urządzeniu ani dostarczenia powiadomienia.

## Ustalenia bazowe według ważności (stan przed poprawkami)

### P1 — przed uznaniem funkcji / wydania za gotowe

#### 1. Harmonogram powiadomień Androida nie ma wymaganej konfiguracji projektu

`lib/data/services/calendar_notification_service.dart:175–212` planuje powiadomienia przez `zonedSchedule`. W `android/app/src/main/AndroidManifest.xml` nie ma deklaracji `ScheduledNotificationReceiver`, `ScheduledNotificationBootReceiver` ani `RECEIVE_BOOT_COMPLETED`. W `android/app/build.gradle.kts:12–15` ustawiono Javę 17, ale nie ma włączenia core-library desugaringu ani zależności `desugar_jdk_libs`. Tymczasem `docs/notifications_android_setup.md:17–34, 59–63, 88–114` opisuje desugaring jako wymagany oraz podaje odbiorniki i uprawnienie do przywracania alarmów po restarcie.

**Wpływ:** zaplanowane przypomnienia mogą nie zostać dostarczone, a po restarcie telefonu nie zostać odtworzone; konfiguracja może też nie przejść kompilacji z faktycznie rozwiązaną wersją zależności. To silny kandydat na błąd funkcji, ale **nie jest potwierdzony buildem ani urządzeniem**. `pubspec.lock` nie zawiera wpisu wtyczki, więc nawet dokładnie rozwiązana wersja nie jest obecnie przypięta.

**Dalszy krok:** uzupełnić konfigurację zgodnie z wersją faktycznie zablokowaną w `pubspec.lock`, sprawdzić scalony manifest, zbudować aplikację i przetestować zgodę, dostarczenie oraz restart urządzenia. Tryb alarmów jest inexact — brak uprawnienia do exact alarm nie został uznany za problem.

#### 2. Test dostępności ma niezgodną asercję i testy zastępcze

`test/widget/accessibility_test.dart:20–21` oczekuje `LullabayColors.midnight == #3A3A4A`, podczas gdy `lib/core/design/colors.dart:16` definiuje `#DDEBF0`. Asercja jest sprzeczna z kodem i statycznie wskazuje na test, który powinien być czerwony po uruchomieniu.

Ponadto test nazwany kontrastem WCAG sprawdza jedynie `bg != fg` (`accessibility_test.dart:7–13`), a test rozmiaru przycisków sprawdza, że stały `Size(48,48)` nie jest `null` (`:15–18`). Nie mierzą kontrastu ani wymiarów rzeczywistych kontrolek.

**Dalszy krok:** poprawić oczekiwanie albo paletę zgodnie z zatwierdzonym projektem, a testy zastąpić pomiarem kontrastu i geometrii prawdziwych widgetów.

#### 3. Wariant release jest skonfigurowany wyłącznie do testów

`android/app/build.gradle.kts:19, 32–37` ma `applicationId = "com.example.lullabay"` i podpisuje release kluczem debugowym.

**Wpływ:** build APK może służyć do lokalnych prób, ale identyfikator nie jest produkcyjny, a podpis debugowy blokuje publikację sklepową / bezpieczny proces aktualizacji. To bloker **jeżeli celem jest dystrybucja**, nie błąd ekranów w debug.

### P2 — istotne problemy UX/funkcjonalne

#### 4. Edycja profilu może wyglądać na udaną mimo błędu zapisu lub usunięcia

`lib/core/providers/profile_providers.dart:20–34` używa `AsyncValue.guard`, więc błąd repozytorium jest zapisany jako `AsyncError`, a nie ponownie rzucony. `lib/presentation/screens/profile_screen.dart:56–59` po `await save(updated)` zawsze wywołuje `context.pop()`. Analogicznie usuwanie profilu (`:152–154`) przechodzi do onboardingu po `clear()` bez sprawdzenia wyniku.

**Wpływ:** przy błędzie lokalnego zapisu/odczytu użytkownik nie dostaje komunikatu o nieudanym zapisie i opuszcza formularz. Onboarding sprawdza stan profilu po `save` (`lib/presentation/screens/onboarding_screen.dart:115–127`), więc przepływy zachowują się różnie.

**Dalszy krok:** zwracać wynik/propagować błąd z notyfikatora albo jawnie sprawdzać `AsyncError`; nie zamykać formularza ani nie przekierowywać po błędzie, pokazać komunikat i retry.

#### 5. Termin porodu po dacie może być niemożliwy do edycji

W `lib/presentation/widgets/profile_form.dart:85–98` i analogicznie w onboardingu (`lib/presentation/screens/onboarding_screen.dart:168–179`) date picker dla EDD zaczyna się od dzisiaj. W profilu edytowanym po terminie `initialDate` nadal jest przeszłą, zapisaną datą, a `firstDate` jest dzisiaj — zakres date pickera jest niespójny i może wywołać asercję. Równocześnie nowy użytkownik nie może podać przeszłego terminu, mimo że `PregnancyCalculator` i test jednostkowy obsługują `overdue` (`lib/domain/use_cases/pregnancy_calculator.dart:68–81`, `test/unit/pregnancy_calculator_test.dart:28–36`).

**Dalszy krok:** dopuścić sensowny zakres przeszłych terminów dla osoby nadal w ciąży i ograniczyć `initialDate` do zakresu date pickera.

#### 6. Dla profilu dziecka 13–24 miesięcy ekran nadal pokazuje treści do 12. miesiąca jako bieżący etap

Formularze przyjmują datę urodzenia do 730 dni wstecz (`profile_form.dart:85–97`, `onboarding_screen.dart:168–179`). Tymczasem `lib/presentation/screens/stage_screen.dart:169–174` ogranicza bieżący miesiąc do `0–11`, a dostępne JSON-y kończą się na `6–12 miesięcy` (np. `assets/data/module_development.json`). Dla dziecka starszego niż rok rzeczywisty wiek może pokazać np. „15. miesiąc życia”, ale selektor i materiał pozostają na „12. miesiącu” / zakresie do 12 miesięcy; interfejs nadal oznacza go jako obecny etap.

**Dalszy krok:** albo ograniczyć wybór daty do obsługiwanego zakresu, albo jawnie oznaczyć brak treści po 12. miesiącu i nie przedstawiać ostatniego zakresu jako dopasowanego do aktualnego wieku.

#### 7. Filtr „Sugestie” w kalendarzu nie ma implementacji źródła wydarzeń

`lib/presentation/screens/calendar_screen.dart:173–178` pokazuje filtr typu „Sugestie”, a model `CalendarEvent` ma taki typ. Edytor zapisuje jednak nowe wydarzenia jako `personal` (`calendar_screen.dart`, tworzenie `CalendarEvent` w `_EventEditorDialog._save`), a repozytorium nie ma generatora sugerowanych terminów. `docs/04_plan_dzialania.md:10` potwierdza, że źródło sugestii nie jest wdrożone.

**Wpływ:** filtr prowadzi do pustej listy („W tej kategorii nie ma jeszcze wydarzeń”), bez wyjaśnienia, że funkcja nie jest dostępna.

**Dalszy krok:** ukryć filtr do czasu wdrożenia sugestii albo opisać tę kategorię jako niedostępną / przygotowywaną.

#### 8. Pojedynczy uszkodzony rekord może ukryć i przy następnym zapisie nadpisać cały kalendarz

`lib/data/repositories/calendar_event_repository.dart:16–28` dekoduje całą listę w jednym przebiegu i przy jednym `FormatException`/`TypeError` zwraca `[]`. Provider traktuje to jak prawidłowy pusty kalendarz; następne dodanie wydarzenia może zapisać tę pustą listę plus nowy wpis, zastępując wcześniejszą zawartość. Dla kontrastu `lib/data/repositories/care_entry_repository.dart:19–29` pomija pojedynczy błędny wpis i zachowuje pozostałe.

**Dalszy krok:** dekodować wydarzenia pojedynczo, zachowywać poprawne rekordy i odróżniać uszkodzone dane od pustego kalendarza; nie nadpisywać oryginalnego zapisu bez sygnału użytkownikowi.

#### 9. Błędy ładowania są nierówno obsługiwane; część z nich wygląda jak brak danych

- `lib/presentation/screens/module_screen.dart:58–62` pokazuje błąd bez przycisku retry.
- `lib/presentation/widgets/daily_suggestion_section.dart:50–51` zwraca pusty widget zarówno podczas ładowania, jak i błędu — karta po prostu znika.
- `lib/presentation/screens/profile_tab_screen.dart:265–267, 295–296` mapuje ustawienia podpowiedzi do nullable `asData`; błąd ładowania pozostawia spinner bez końca. Ekrany profilu/dashboardu również pokazują błąd profilu bez retry.
- `lib/presentation/screens/knowledge_screen.dart:69–72` zamienia błąd biblioteki ulubionych/historii na `ContentLibraryState.empty`, co może wyglądać jak brak zapisanych materiałów.

**Dalszy krok:** rozdzielić stany loading/error/empty dla każdego providera, dodać retry tam, gdzie użytkownik może ponowić lokalny odczyt, i nie przedstawiać błędu jako braku danych.

#### 10. Kontrast części elementów tekstowych nie osiąga WCAG AA

Motyw w `lib/main.dart:82–90` ustawia mały tekst przycisków na kremowym `#FFFEFB` na tle `primary #43898B`. Obliczony kontrast to około **4,01:1**, poniżej **4,5:1** dla zwykłego tekstu. Przykładowy tekst pomocniczy `charcoal.withOpacity(0.62)` na tle `sand` ma około **3,93:1**. To konkretne próbki, nie pełny pomiar każdego ekranu; istniejący test dostępności nie wykrywa takich przypadków.

Dodatkowo `main.dart:114` wymusza `ThemeMode.light` i nie definiuje aktywnego `darkTheme`, mimo że `docs/04_plan_dzialania.md:48–50` oznacza tryb nocny jako gotowy. `midnight` jest jasnym kolorem (`#DDEBF0`), nie ciemną paletą.

**Status po poprawkach:** wprowadzono palety dla jasnego i ciemnego motywu oraz wybór Jasny/Ciemny w Profilu z lokalnym zapisem. Wartości palety są stosowane w ekranach przez `BuildContext.lullabayColors`. Dawna wartość `system` z pamięci jest mapowana na motyw jasny. Nadal należy wykonać testy rzeczywistych par kolor/tło i sprawdzić wygląd na urządzeniu; wcześniejsze stwierdzenie wyżej opisuje stan bazowy przed poprawką.

#### 11. PDF modułu jest szkieletem, nie eksportem

`lib/core/utils/pdf_export.dart:4–24` tworzy `pw.Document`, ale nie wywołuje `pdf.save()` ani `Printing.sharePdf`; komentarz mówi o przyszłym zapisie. Nie znaleziono wywołania tej funkcji w aplikacji. To nie działa jako funkcja eksportu, w przeciwieństwie do `lib/core/utils/care_entry_pdf_export.dart`, wywoływanego z `care_log_screen.dart`. Roadmapa opisuje eksport PDF treści jako zaimplementowany (`docs/04_plan_dzialania.md`, faza 3).

**Dalszy krok:** podłączyć zapis/udostępnienie i akcję UI albo skorygować opis zakresu; długą treść modułu generować jako wielostronicową.

#### 12. Wartości pomiarów w profilu nie są walidowane

`lib/presentation/widgets/profile_form.dart:110–113, 138–153` i analogiczne pola w onboardingu zapisują wynik `double.tryParse` bez sprawdzenia `isFinite` ani zakresu nieujemnego. Błędny tekst staje się `null` bez informacji, a wartości ujemne mogą zostać zapisane. Formularz dziennika opieki sprawdza takie wartości (`care_log_screen.dart`), więc zachowanie jest niespójne.

**Dalszy krok:** dodać walidację nieujemnych, skończonych wartości i widoczny błąd przy polu; nie kasować wpisu użytkownika po cichu.

#### 13. Zależności powiadomień nie są przypięte w lockfile

`pubspec.yaml:22–25` deklaruje `flutter_local_notifications`, `flutter_timezone` i `timezone`; `pubspec.lock` nie zawiera wpisów dla żadnego z nich. Pozostałe zależności bezpośrednie są w lockfile. To oznacza, że deklarowane ograniczenia wersji nie mają odpowiadającego im rozstrzygnięcia w repozytorium i instalacja musi ponownie rozwiązać wersje.

**Dalszy krok:** na środowisku Flutter wykonać `flutter pub get`, przejrzeć i zapisać zaktualizowany lockfile, a następnie używać go w testach/buildzie.

### P3 — dokumentacja i utrzymanie

#### 14. Instrukcje projektu są niezgodne z aktualnym repozytorium

`README.md:7–16` oraz `docs/notifications_android_setup.md:5–13` twierdzą, że katalogu `android/` nie ma i zalecają `flutter create .`. Tymczasem repozytorium zawiera już śledzone pliki Androida, w tym manifest i Gradle; problemem jest brak konfiguracji powiadomień, a nie brak scaffoldu. `docs/04_plan_dzialania.md:15` powtarza nieaktualny stan. README odwołuje się również do nieistniejących `books/ksiazki_szczegoly.md` i `books/rekomendacje.md`, a opisuje stare commity/pliki ekranu.

**Dalszy krok:** zaktualizować README i instrukcję powiadomień do stanu repo, usunąć zachętę do ponownego generowania istniejącej platformy i poprawić nieaktualne odnośniki.

#### 15. Pozostał nieużywany provider rzucający `UnimplementedError`

`lib/core/providers/providers.dart:6–14` definiuje stary `contentRepositoryProvider`, który rzuca `UnimplementedError`. Nie znaleziono importu ani aktywnego konsumenta tego pliku; bieżące treści przechodzą przez `content_providers.dart` i lokalne JSON-y. **Nie zgłaszam tego jako potwierdzonego błędu runtime**, ale warto usunąć martwy kod lub zaimplementować go przed ponownym użyciem.

## Testy i dostępne narzędzia

- Znaleziono **21 plików testowych** i **74 deklaracje `test` / `testWidgets`**. Są testy modeli i logiki, kilku repozytoriów oraz wybranych widgetów.
- Zakres testów jest nierówny: nie znaleziono widget/integration testów kalendarza, nawigacji powiadomień ani pełnych przepływów edycji i usuwania profilu; test powiadomień sprawdza jedynie stabilność identyfikatora.
- **Nie uruchomiono** `flutter test`, `flutter analyze`, formatowania Dart ani builda: `flutter`, `dart`, `dcm`, `flutterw`, `fvm` i `gradle` nie są dostępne w `PATH` ani w sprawdzonych lokalizacjach SDK. W `android/` znajduje się `gradle-wrapper.properties`, ale nie ma skryptów wrappera ani `gradle-wrapper.jar`. Nie ma `.dart_tool/package_config.json`, workflow CI ani repozytoryjnych skryptów build/test.
- Dostępne są Java i Python. Pythonem sprawdzono składnię YAML trzech plików projektu oraz poprawność parsowania wszystkich sześciu `assets/data/module_*.json`; każdy zawiera trzy etapy. Stałe ścieżki ilustracji/fontów sprawdzono względem plików; jedyne niedopasowanie skanera to szablon ścieżki `assets/data/module_$moduleId.json`, z którego loader buduje ścieżki dynamicznie.
- **Wynik wykonania testów/builda pozostaje nieznany.** Powyższe rozbieżności to przegląd statyczny, nie raport z wykonania.

## Dobra baza / zachowane zachowania

- Pięć gałęzi dolnej nawigacji ma nazwane etykiety; onboarding jest rozdzielony od ekranów aplikacji.
- Kalendarz ma listę i widok miesiąca, filtry, CRUD, potwierdzenie usuwania, wyjaśnienie prywatności przypomnień oraz retry przy błędzie odczytu.
- Dziennik opieki ma filtry, CRUD, potwierdzenie czyszczenia, retry, walidację wartości czasu/ilości i aktywny PDF przez systemowe udostępnianie.
- Dane profilu, wydarzeń, wpisów dziennika, biblioteki treści i preferencji są przechowywane lokalnie przez `shared_preferences`; aktywne treści modułów pochodzą z JSON-ów w assets.
- Katalog i ekran pytania mają jawny stan braku wyników; ekran Etap pokazuje rzeczywiste szerokie zakresy danych zamiast udawać opis każdego tygodnia.
- W kodzie znaleziono retry dla treści w Etap/Katalog/Wiedza-pytanie oraz dla kalendarza i dziennika; problemy dotyczą spójności i kilku pozostałych ścieżek.

## Pozostała weryfikacja przed zamknięciem audytu

1. Na Flutter 3.50+/Dart 3.10+ wykonać `flutter pub get`, zapisać pełny `pubspec.lock`, uruchomić `flutter analyze` i `flutter test`; poprawić ewentualne błędy kompilacji/testów.
2. Zapewnić zgodny Gradle wrapper albo systemowy Gradle, zbudować wariant debug i sprawdzić scalony manifest/Gradle. Release można budować dopiero po podaniu trwałego `applicationId` i klucza podpisującego.
3. Na emulatorze/urządzeniu sprawdzić Android 13+: przyznanie/odmowę zgody, przypomnienie kalendarza, powiadomienie cykliczne, restart, zmianę strefy czasu oraz działanie systemowego udostępniania PDF.
4. Przejrzeć nowe testy widgetowe i dodać brakujące testy integracyjne pełnych przepływów profilu/kalendarza; obecnie nie ma testów nawigacji powiadomień ani testu UI dla komunikatu o dziecku po 12. miesiącu.
5. Zmierzyć kontrast wszystkich rzeczywistych par kolorów/tła i hit targets w głównych przepływach; sprawdzić semantykę czytnika ekranu, powiększony tekst i brak poziomego przepełnienia.
6. Zweryfikować na Flutterze i urządzeniu wybór motywu Jasny/Ciemny, migrację starszej wartości `system` do motywu jasnego oraz zakres treści po 12. miesiącu.

**Do wykonania tych kroków wynik pozostaje statycznym przeglądem i zestawem poprawek, nie potwierdzeniem poprawności runtime ani gotowości release.**
