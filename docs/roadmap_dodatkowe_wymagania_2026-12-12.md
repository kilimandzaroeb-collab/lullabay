# Dodatkowe wymagania produktu — roadmapa aplikacji Lullabay

**Data przeglądu:** 2026-12-12

**Zakres:** mobilna aplikacja Flutter w `/home/user`. Repozytorium `/home/user/rag_content_system` jest osobnym komponentem treści/RAG, a nie klientem mobilnym.

**Status:** roadmapa robocza; nie przesądza, że wszystkie pozycje wejdą do pierwszego wydania.

## Decyzje zakresu i bezpieczeństwa

- Aktywny zakres obejmuje 28 pozycji A/B/C do wdrożenia etapami. Nie oznacza to, że wszystko trafi do jednego wydania.
- Płodność, antykoncepcja i objawy pozostają **ogólną, niepersonalizowaną edukacją**. Nie dodawać kalkulatorów płodności/antykoncepcji, indywidualnych rekomendacji, diagnozy, interpretacji objawów ani triage bez udokumentowanego i zatwierdzonego przeglądu MDR.
- MDR pozostaje **nierozstrzygnięty**. Ten dokument nie jest opinią prawną ani klasyfikacją wyrobu medycznego.
- Treści zdrowotne wymagają źródeł, daty przeglądu i właściwej recenzji. Materiały kryzysowe, RKO i pierwsza pomoc wymagają osobnej ścieżki klinicznej i bezpieczeństwa; nie wolno ich generować ani aktualizować przez generatywny RAG.
- Wymagania wdrażamy etapami. Zmiany opisane jako „po bramce” nie mogą być kodowane przed spełnieniem wskazanego warunku.

## 10 głównych obszarów

| ID | Obszar i priorytet | Plan / kryterium produktu | Stan aplikacji Flutter |
|---|---|---|---|
| RQ-01 | Wstrzymanie treści ciążowych / tryb po stracie — **P0** | Użytkownik sam zmienia status; aplikacja niczego nie wnioskuje z braku aktywności. Dostępne jest szybkie wstrzymanie bez pytania o powód. W trybie pauzy nie pokazujemy zapisanych dat/roli/perspektywy/zainteresowań w widokach profilu ani nie używamy ich do automatycznego dopasowania. Po wznowieniu wymagane jest działanie użytkownika. | **Pierwszy wycinek zaimplementowany, niezweryfikowany runtime:** `ProfileStatus.paused`, przycisk w profilu, ukrycie dat, roli, perspektywy i zainteresowań w podsumowaniu oraz formularzu, brak automatycznych rekomendacji na dashboardzie i w katalogu „Wiedza”, ukrycie codziennej karty, tygodniowego podsumowania oraz sekcji „Dla Ciebie”, wyłączenie/anulowanie powiadomień o codziennej karcie. Dane pozostają lokalnie do ewentualnego wznowienia, lecz nie są używane do automatycznego dopasowania. Pełny katalog pozostaje dostępny do świadomego przeglądania; własne przypomnienia kalendarza są niezależne i neutralne. W aplikacji nie ma obecnie osobnego harmonogramu „tydzień ciąży”; testy Fluttera/emulatora są nadal wymagane. |
| RQ-02 | Płodność mężczyzny/partnera — **P2** | Nieobwiniająca ścieżka edukacyjna uwzględniająca czynniki po stronie partnera bez założeń o strukturze rodziny. Informacje o badaniu nasienia i dalszych krokach dopiero po recenzji; bez interpretacji wyniku, diagnozy i obietnic niepopartych dowodami. | Dedykowana treść i ścieżka niepotwierdzone; materiały ogólne wymagają redakcyjnej/klinicznej weryfikacji. |
| RQ-03 | Karmienie butelką jako równorzędna ścieżka — **P1** | Mleko modyfikowane, odciągnięte i karmienie mieszane mają porównywalną widoczność, język i jakość treści wobec karmienia piersią; bez zawstydzania. Indywidualne problemy kierują do specjalisty, bez diagnozy w aplikacji. | Model dziennika obsługuje różne metody karmienia i wpisy ilości; równorzędność treści i całej nawigacji wymaga audytu oraz uzupełnienia materiałów. |
| RQ-04 | Wiek korygowany wcześniaków — **P1, po zatwierdzeniu reguły** | Pokazywać osobno wiek kalendarzowy i korygowany. Wzór, zakres populacji i moment zakończenia korekty zatwierdza recenzent kliniczny przed implementacją. Brak danych nie blokuje aplikacji; wiek nie jest testem, diagnozą ani prognozą. | Niezaimplementowane. Obecny kalkulator wieku nie jest wiekiem korygowanym. |
| RQ-05 | Tryb dyskretny i prywatność — **P0** | Ustawienia treści powiadomień, szybkie wstrzymanie przypomnień i neutralny komunikat. PIN/biometria, ekran blokady, przełącznik aplikacji, kopie zapasowe, współdzielone urządzenie i scenariusze przemocy wymagają threat modelu i testów per platforma. Nie obiecywać „ukrytej aplikacji” ani neutralnej ikony na każdym urządzeniu. | Powiadomienia istnieją i mają neutralną treść; tryb pauzy wyłącza powiadomienia o codziennej karcie. Brak pełnego trybu dyskretnego/PIN-u i udokumentowanego threat modelu. Nie jest to gwarancja ukrycia aplikacji lub wszystkich danych. |
| RQ-06 | Dobrostan psychiczny rodziców i wypalenie — **P2** | Ogólna informacja o dobrostanie różnych rodziców/opiekunów i sposobach uzyskania pomocy. Bez diagnozy, punktacji przesiewowej i automatycznego rozpoznawania. Komunikaty kryzysowe wymagają lokalnej recenzji klinicznej i bezpieczeństwa. | Dedykowana, zatwierdzona treść niepotwierdzona; istniejące treści rodzicielskie nie są równoznaczne z tym modułem. |
| RQ-07 | „Co zmieniło się od ostatniego dziecka” — **P1** | Opcjonalny kontekst wcześniejszego dziecka i wybór „pokaż tylko zmiany”; przy porównaniu pokazujemy wersję/datę treści. Użytkownik bez wcześniejszego dziecka nie jest o nie pytany. Skrót nie ukrywa ostrzeżeń bezpieczeństwa i nie ujawnia historii w powiadomieniach. | Brak osobnego kontekstu poprzedniego dziecka, wersjonowanego porównania i filtra zmian. |
| RQ-08 | Antykoncepcja po porodzie i powrót płodności — **P2, MDR gate** | Wyłącznie neutralne materiały ogólne na aktualnych, zatwierdzonych źródłach. Bez obliczania indywidualnej daty powrotu płodności, doboru metody, oceny przeciwwskazań czy rekomendacji. | Brak personalizacji. Dalsze treści wyłącznie po recenzji źródeł; każde rozszerzenie funkcjonalne wymaga ponownego przeglądu MDR. |
| RQ-09 | Formalności w Polsce — **P2** | Rekordy konfiguracyjne z jurysdykcją, oficjalnym źródłem/URL, datą sprawdzenia, okresem obowiązywania, wersją i recenzentem. Nie zaszywać kwot ani progów w kodzie. Nieaktualny rekord oznaczać do weryfikacji; offline pokazywać wersję i datę. | Brak wersjonowanego rejestru formalności. Nie prezentować niezweryfikowanych kwot ani terminów jako aktualnych. |
| RQ-10 | Udokumentowana bramka MDR — **P0 przed funkcjami granicznymi** | Zapisać zamierzone przeznaczenie, użytkowników, funkcje/wyjścia, komunikaty produktu oraz wpływ na decyzje zdrowotne. Wynik, uzasadnienie, autor/recenzent i data muszą być formalnie zatwierdzone. | Status MDR nierozstrzygnięty. Funkcje personalizujące płodność/antykoncepcję, interpretujące objawy lub wysyłające alerty medyczne są zablokowane. |

## 4 dodatkowe pomysły do backlogu

| ID | Pomysł | Kryterium wejścia do realizacji | Stan aplikacji |
|---|---|---|---|
| BQ-01 | PDF na wizytę | Użytkownik wybiera eksportowane pozycje; lokalny podgląd przed udostępnieniem; bez automatycznego tworzenia diagnozy i bez kopiowania długich fragmentów książek. | Istnieje eksport PDF modułu oraz wybrane eksporty dziennika; konfigurowany, selektywny PDF na wizytę nie jest potwierdzony. |
| BQ-02 | Pierwsza pomoc / RKO niemowlęcia | Osobna recenzja pediatryczna i bezpieczeństwa, aktualne wytyczne, test dostępności offline i kontroli wersji. Treści nie mogą pochodzić z generatywnego RAG ani opóźniać kontaktu ze służbami ratunkowymi. | Niezaimplementowane; wymaga osobnej decyzji i bramki klinicznej. |
| BQ-03 | Pełna obsługa offline | Testy dostępności podstawowych funkcji i treści bez sieci, wersjonowania/aktualizacji pakietu oraz zachowania przy braku zasięgu. | Aplikacja ma lokalne JSON-y i lokalny zapis profilu/kalendarza/dzienników; kontrola aktualności i bezpieczna dystrybucja aktualizacji treści pozostają do zaprojektowania i przetestowania. |
| BQ-04 | Ściąga porodowa dla osoby wspierającej | Krótkie, konfigurowalne wskazówki organizacyjne, dobrowolne udostępnianie, neutralny język i data wersji; bez niezatwierdzonych zaleceń klinicznych. | Dedykowana ściąga niezaimplementowana. |

## Zakres docelowy A/B/C — wdrażanie etapami

**Status zakresu:** aktywnych jest 28 funkcji A/B/C do wdrażania etapami. A10 ma edytowalne, trzystronicowe karty ogólnych tematów wsparcia z podglądem i udostępnieniem PDF; ukierunkowane testy eksportu i ekranu edycji/podglądu przeszły. B12 ma kuratorowany słownik lokalny wersji 2, integrację katalogu i ekranu „Zapytaj” oraz ostrożną korektę literówek; wszystkie 15 ukierunkowanych testów jednostkowych/widgetowych przeszły, a analiza usługi i testu jednostkowego nie zgłosiła problemów. C13 ma pierwszy wycinek, a B17 — trzyekranowy pokaz syntetycznych danych dostępny przed utworzeniem profilu; ukierunkowane testy tych zmian przeszły. A2 ma wyłącznie niekliniczny szkielet: wersjonowane metadane źródeł i osobnych akceptacji klinicznej/bezpieczeństwa oraz czysty, konfigurowalny mechanizm odstępów oparty na samoocenie przypomnienia. Katalog A2 w aplikacji pozostaje pusty; nie ma kart, treści, UI, trwałego zapisu ani przypomnień, a produkcyjna częstotliwość powtórek nie została ustalona. Szkielet nie potwierdza tożsamości recenzenta ani aktualności wytycznych i nie spełnia bramki klinicznej. Dwa ukierunkowane pliki testów A2 (15 testów) oraz ukierunkowana analiza nowych plików przeszły. A4 ma nieaktywny, lokalny szkielet: wersjonowany katalog metadanych i wyszukiwanie in-memory bez sieci; katalog jest pusty, nie ma haseł, UI ani trwałego zapisu. Dziewięć ukierunkowanych testów A4 i analiza nowych plików przeszły. Treści wymagają zweryfikowanych źródeł i merytorycznej akceptacji; szkic nie weryfikuje tożsamości recenzenta ani aktualności źródeł. B14 ma pierwszy, opcjonalny lokalny szybki start z trzema presetami zainteresowań w trybie wiedzy ogólnej; nie ustawia etapu ani danych osobowych i nie włącza uprawnień, powiadomień, synchronizacji czy udostępniania. Trzy ukierunkowane testy jednostkowe B14 przeszły; test widgetowy i analiza ekranu nie zakończyły się w limicie narzędzia. Pełny zestaw testów nie zakończył się w limicie narzędzia i zgłosił także błędy poza B12. Pozostałe 21 pozycji nie są rozpoczęte; C13 wymaga dalszej implementacji. Nie oznacza to wdrożenia wszystkiego w jednym wydaniu. Zachowano identyfikatory i luki w numeracji z listy użytkownika; brakujące numery nie są dopisywane ani interpretowane.

### A. Mechanizmy edukacyjne

| ID | Pomysł | Kryteria i bramki do projektu |
|---|---|---|
| A2 | Powtórki rozłożone dla treści krytycznych: RKO niemowlęcia, zadławienie, gorączka u dziecka poniżej 3 miesięcy itp. | Treści wyłącznie z aktualnych, zatwierdzonych wytycznych; osobna recenzja pediatryczna i bezpieczeństwa, data/wersja, możliwość aktualizacji i wycofania. Nie generować przez RAG. Powtórka wspiera zapamiętanie, ale nie jest certyfikatem kompetencji, diagnozą ani triage; udział i przypomnienia są opcjonalne. |
| A4 | Słowniczek ok. 60 haseł żargonu medycznego z krótkim, ok. 10-sekundowym wyjaśnieniem (np. przezierność karkowa, PAPP-A, GBS, KTG). | Proste, ogólne definicje ze źródłem i datą przeglądu; jasno odróżnić objaśnienie terminu od interpretacji indywidualnego wyniku badania. Wyszukiwanie może być offline; nie wysyłać wpisywanych wyników do usługi zewnętrznej. **Stan:** lokalny model/katalog i czyste wyszukiwanie są przygotowane, ale katalog jest pusty; brak UI i opublikowanych haseł do czasu weryfikacji źródeł oraz akceptacji treści. |
| A10 | „Pokaż to tacie” — karta tematu streszczona do trzech slajdów do przekazania partnerowi. | Użytkownik wybiera kartę, przegląda i poprawia podgląd przed udostępnieniem. Bez profilu, dziennika ani innych danych wrażliwych domyślnie. Rozważyć również neutralny wariant „Pokaż osobie wspierającej”; udostępnianie jest dobrowolne i przez systemowy share sheet. **Stan:** dostępne są trzy neutralne tematy wsparcia, edycja tekstu dla każdego slajdu, podgląd i jawne udostępnienie trzystronicowego PDF; dane pozostają w pamięci ekranu i nie są pobierane z profilu ani Dziennika. Ukierunkowane testy eksportu PDF i ekranu edycji/podglądu przeszły. |

### B. Ułatwienia — największy deklarowany zwrot

| ID | Pomysł | Kryteria i bramki do projektu |
|---|---|---|
| B1 | Widget „ostatnie karmienie X temu” na ekranie blokady. | Jawne włączenie, podgląd i łatwe wyłączenie; domyślnie ograniczyć wrażliwą treść na ekranie blokady. Sprawdzić różnice i ograniczenia widgetów iOS/Android oraz odświeżania danych. |
| B2 | Live Activity / Dynamic Island z czasem karmienia lub snu bez otwierania aplikacji. | Dynamic Island/Live Activities wymagają obsługi iOS oraz zgodnych urządzeń; Androidowy odpowiednik byłby osobnym zakresem. Użytkownik jawnie uruchamia i kończy licznik, a widoczne dane są konfigurowalne i prywatnościowe. |
| B3 | Jednotapowe logowanie karmienia z Apple Watch / Wear OS. | Ocenić osobno platformy i wymagane rozszerzenia natywne. Wpis musi mieć autora/czas, działać przy chwilowym braku sieci i zapobiegać duplikatom przy późniejszej synchronizacji. |
| B4 | Skróty głosowe Siri/Asystenta, np. „zapisz karmienie”. | Używać wyłącznie wywoływanej przez użytkownika integracji systemowej; bez ciągłego nasłuchiwania. Zapewnić potwierdzenie lub cofnięcie błędnego wpisu oraz nie odczytywać wrażliwych danych przy innych osobach. |
| B5 | Synchronizacja danych rodziców/opiekunów na wspólnej bazie: kto ostatnio karmił, kto wstaje. | To zmienia obecny model lokalny/offline-first. Przed implementacją określić konta, właściciela danych, wyraźną zgodę obu stron, role i autorstwo wpisów, szyfrowanie, cofnięcie dostępu, usuwanie/eksport, konflikt offline i zachowanie przy rozstaniu lub utracie urządzenia. Bez założenia, że druga osoba ma określoną płeć lub rolę. |
| B6 | Link bez konta, ważny 24 godziny, z trzema zadaniami dla partnera/babci. | Link o ograniczonym zakresie, krótkotrwały, odwoływalny i możliwy do unieważnienia po użyciu; nie może otwierać całego profilu, kalendarza ani dziennika zdrowia. Przed udostępnieniem pokazać zakres danych i zadania; zaplanować bezpieczne zachowanie przy przekazaniu linku dalej. |
| B8 | Jedna oś czasu zdarzeń: badania, wizyty, objawy i leki, do pokazania lekarzowi. | Dane wprowadza/wybiera użytkownik; zachować datę, źródło i możliwość korekty. Eksport tylko po podglądzie i selekcji, bez automatycznej interpretacji, diagnozy, oceny pilności lub triage. Dane zdrowotne wymagają odrębnego projektu prywatności i bezpieczeństwa. |
| B10 | Eksport wizyt i badań do kalendarza (ICS). | Użytkownik wybiera pozycje i ogląda podgląd przed eksportem; minimalizować wrażliwe szczegóły w tytule/opisie. Testować strefy czasowe, czas letni, import w różnych kalendarzach, aktualizacje oraz duplikaty. |
| B11 | Tryb karmienia uruchamiany po 23:00: przygaszenie, duże przyciski, brak animacji. | Funkcja opcjonalna z lokalnym harmonogramem, jawnym wyłącznikiem i ręcznym nadpisaniem; uwzględnić strefę czasową i dostępność. Godzina nie może być używana do wnioskowania o stanie rodziny; nie uruchamiać nagrań ani powiadomień bez zgody. |
| B12 | Wyszukiwarka odporna na język potoczny i słownik synonimów. | Kuratorowane, wersjonowane aliasy i synonimy, najlepiej działające lokalnie/offline; testy literówek, wieloznaczności i języka potocznego. Wyniki pozostają edukacyjne — dopasowanie zapytania o objaw nie może stać się diagnozą ani triage. **Stan:** lokalny słownik w wersji 2 obejmuje potoczne określenia dziecka, karmienia butelką/piersią, żywienia uzupełniającego, snu i zabawy; jest używany w katalogu i ekranie „Zapytaj”. Jedna literówka jest korygowana tylko przy jednoznacznym dopasowaniu dłuższego aliasu; niejednoznaczne korekty nie rozwijają zapytania. Testy jednostkowe i widgetowe obejmują polskie znaki, potoczne hasła, literówkę, niejednoznaczność i brak lokalnego materiału dla hasła objawowego; ukierunkowany zestaw B12 (15 testów) przeszedł. Analiza usługi i testu jednostkowego nie zgłosiła problemów. Wyniki nadal prowadzą wyłącznie do istniejących materiałów edukacyjnych; brak odpowiedzi generatywnych, diagnozy i triage’u. |
| B13 | Adaptacyjne przypomnienia uczące się, kiedy użytkownik odpowiada. | Wyłącznie opt-in, przejrzyste, możliwe do wyzerowania i wyłączenia; określić, jakie sygnały są używane i jak długo są przechowywane. Nie wnioskować o ciąży, stanie zdrowia ani ryzyku, nie zwiększać presji i nie karać za brak reakcji. |
| B14 | Onboarding 60-sekundowy z presetami. | Szybka, opcjonalna ścieżka z możliwością pominięcia i późniejszej edycji. Zbierać minimum danych; preset nie może po cichu włączyć powiadomień, synchronizacji ani udostępniania. **Stan — pierwszy wycinek:** trzy szybkie zestawy zainteresowań zapisują tylko wybrane tematy w trybie wiedzy ogólnej; pełny onboarding pozostaje dostępny, a presety wstępnie zaznaczają tematy. Nie zapisują etapu, roli, płci/perspektywy, dat ani pomiarów i nie zmieniają uprawnień/powiadomień/synchronizacji/udostępniania. Testy jednostkowe przeszły; widgetowy test i analiza ekranu czekają na stabilne uruchomienie. |

| B17 | Tryb gościa / „pokaz dla babci”: duży tekst, trzy ekrany, bez logowania. | Używać syntetycznych danych demonstracyjnych, nie ujawniać profilu ani historii użytkownika, zapewnić wyraźne wyjście i brak trwałego zapisu sesji gościa. Sprawdzić dostępność, skalowanie tekstu i prywatność przy wspólnym urządzeniu. **Stan:** trzyekranowy, tylko do odczytu pokaz jest dostępny z onboardingu i Profilu, a wejście do niego nie wymaga utworzonego profilu; dane są statyczne i sesja nie zapisuje zmian. Ukierunkowane testy widgetowe uruchomiono i przeszły. |

### C. „Bajery z sensem”

| ID | Pomysł | Kryteria i bramki do projektu |
|---|---|---|
| C1 | AR pokazujące rozmiar dziecka 1:1 „na biurku”. | Traktować jako edukacyjną wizualizację przybliżoną, a nie pomiar ani obraz konkretnego dziecka; pokazywać zakres/źródło i ograniczenia. Nie przechowywać obrazu z kamery bez osobnej zgody i potrzeby. |
| C3 | Kołysanka z imieniem dziecka. | Określić model audio, prawa do muzyki/głosu i wymowę imienia; nie składać obietnic terapeutycznych. Imię i wygenerowany/utworzony materiał pozostają prywatne; udostępnianie jest jawne. |
| C4 | Bajka czytana wcześniej nagranym głosem rodzica. | Nagranie tylko po świadomym działaniu i zgodzie osoby nagrywającej; lokalne przechowywanie jako ustawienie domyślne, z odsłuchem, usunięciem i eksportem. Nie klonować głosu z cudzych materiałów ani nie wysyłać nagrań do zewnętrznej usługi bez odrębnej zgody. |
| C5 | Skrzynka czasu — listy do odczytania za rok, pięć lub osiemnaście lat. | Użytkownik wybiera termin, odbiorcę i sposób przypomnienia; umożliwić podgląd, eksport i usunięcie. Nie obiecywać doręczenia w przyszłości bez trwałej usługi/konta; powiadomienie nie powinno ujawniać treści listu. |
| C6 | Automatyczny album ciąży / pierwszego roku z dziennika i zdjęć, do druku. | Opt-in i wybór źródeł; domyślnie wyłączyć notatki medyczne, leki, dokładne lokalizacje i inne wrażliwe dane. Zawsze pokazać/edytować podgląd; przekazanie zdjęć do drukarni wymaga osobnej zgody, informacji o dostawcy i retencji oraz bezpiecznego usunięcia kopii. |
| C7 | „Twoja noc w liczbach” — delikatne poranne podsumowanie bez oceny i komunikatu „za mało snu”. | Opcjonalne podsumowanie wyłącznie z zarejestrowanych danych, z widocznym brakiem/niepełnością wpisów. Bez ocen, norm, diagnozy, wnioskowania o stanie zdrowia ani presji; nie przedstawiać braku logów jako braku snu. |
| C8 | „1 sekunda wideo dziennie” → film roku. | Dobrowolna funkcja bez obowiązku serii i zawstydzających przypomnień; wybór, podgląd i usunięcie klipów; lokalne przechowywanie domyślne i jawne udostępnienie/eksport. Zaplanować ochronę prywatności dziecka i osób widocznych w nagraniach. |
| C9 | Biały szum / dźwięki macicy z timerem i wygaszaniem, także przy wyłączonym ekranie. | Recenzja bezpieczeństwa pediatrycznego dla poziomu/głośności, czasu i ustawienia urządzenia; domyślny timer i wygaszanie. Bez twierdzeń o leczeniu lub gwarantowanym uspokojeniu; „dźwięki macicy” opisać jako stylizowane, nie jako wierne/medyczne nagranie. Odtwarzanie jawnie uruchamiane i łatwe do zatrzymania. |
| C10 | Porównanie z samym sobą sprzed miesiąca, nigdy z innymi. | Użytkownik wybiera porównywaną metrykę; porównywać tylko zgodne wpisy i pokazywać brak danych. Bez rankingu, norm rozwojowych, prognozy lub wniosków klinicznych; metryki zdrowotne wymagają osobnego przeglądu. |
| C11 | Prywatna, opcjonalna mapa wspomnień: pierwsze miejsce, krok, wizyta. | Dodawanie ręczne jako domyślne; bez śledzenia lokalizacji w tle. Przed udostępnieniem ukrywać lub zgrubniać adresy, pokazać podgląd i zapewnić usuwanie/eksport; dane prywatne pozostają lokalne, o ile użytkownik nie zdecyduje inaczej. |
| C12 | „Nocna zmiana taty” — tryb dyżuru partnera i wyciszanie powiadomień mamy. | Roboczą nazwę można uzupełnić neutralną „osoba na dyżurze”. Wyciszenie na urządzeniu innej osoby tylko po jej osobnej, jawnej zgodzie; nie wyłączać po cichu ważnych przypomnień ani nie zmieniać ustawień drugiej osoby automatycznie. Wymaga wspólnego modelu użytkowników, kontroli dostępu, jasnego wskazania osoby dyżurującej i łatwego cofnięcia. |
| C13 | Mikro-celebracje bez punktów i rankingów. | Delikatne, opcjonalne potwierdzenia działań; bez punktów, serii, porównywania, presji lub tonu oceniającego. Można je wyłączyć; brak działania nie wywołuje negatywnego komunikatu. **Stan:** pierwszy wycinek to lokalny przełącznik (domyślnie wyłączony) i neutralne, krótkie potwierdzenie po zapisie wpisu w Dzienniku; ukierunkowane testy preferencji i dostawcy uruchomiono i przeszły. |

### Bramki przekrojowe dla nowych propozycji

- **Kliniczne i MDR:** A2 oraz treści o RKO/zadławieniu/gorączce wymagają osobnej recenzji klinicznej i aktualizacji wytycznych. B8 może zawierać dane objawowe; nie wolno ich interpretować ani prowadzić triage bez udokumentowanego przeglądu MDR. C7/C10 pozostają opisem własnych wpisów, nie oceną zdrowia lub rozwoju. RAG nie może generować ani aktualizować treści ratunkowych.
- **Prywatność i bezpieczeństwo:** lock screen/Live Activity, linki gościnne, wspólna synchronizacja, dziennik zdrowia, przypomnienia adaptacyjne, nagrania, zdjęcia i lokalizacje wymagają minimalizacji danych, jawnej zgody, ustawień widoczności, retencji/usuwania i osobnego threat modelu przed udostępnieniem.
- **Platformy i architektura:** B1–B4 wymagają macierzy iOS/Android/Watch; obecny plan repozytorium wskazuje Android scaffold bez katalogu `ios/`, więc nie zakładać gotowości Apple Watch, Live Activities ani Dynamic Island. B5 zmienia lokalny model danych na synchronizowany i wymaga odrębnego projektu kont, konfliktów offline i bezpieczeństwa.
- **Priorytety:** kategorie A/B/C i deklaracja „największy zwrot” pochodzą od użytkownika; wszystkie 28 pozostałych pozycji są docelowym zakresem, ale kolejność, wydania, właściciele i kryteria sukcesu wymagają etapowego planowania oraz spełnienia wskazanych bramek.

## Roadmapa wdrożenia

### Etap 0 — bramki, bezpieczeństwo i weryfikacja

1. Utrzymać ograniczenie: płodność/antykoncepcja/objawy = edukacja ogólna; brak personalizacji, diagnozy, interpretacji i triage.
2. Udokumentować zamierzone przeznaczenie i przegląd MDR; wynik nadal otwarty.
3. Dla trybu pauzy wykonać testy jednostkowe, widgetowe i na urządzeniu: status zmienia tylko użytkownik; zapisane daty/rola/perspektywa/zainteresowania nie są wyświetlane ani używane do automatycznego dopasowania; automatyczny feed oraz rekomendacje w katalogu są ukryte; codzienne powiadomienia nie wracają po restarcie; wznowienie wymaga jawnej zmiany. Potwierdzić, że przypomnienia utworzone samodzielnie pozostają neutralne.
4. Dla trybu dyskretnego przeprowadzić osobny threat model; obecny tryb pauzy nie jest trybem ukrywania aplikacji.
5. Zatwierdzić właścicieli recenzji klinicznych, źródła treści i procedurę aktualizacji/wycofania.

### Etap 1 — treści podstawowe i równość ścieżek

- Audyt karmienia butelką/mieszanego w UI, materiałach, rekomendacjach i języku; poprawić braki bez wartościowania wyboru.
- Uzupełnić ogólne treści o płodności partnera i dobrostanie rodziców dopiero po weryfikacji źródeł oraz recenzji.
- Zbudować model formalności jako wersjonowane dane, nie stałe w logice aplikacji.

### Etap 2 — personalizacja po zatwierdzeniu reguł

- Wiek korygowany dopiero po podpisanej regule klinicznej i testach granic.
- „Pokaż tylko zmiany” dopiero z wersją i datą porównywanych materiałów.
- Utrzymać bramkę MDR dla antykoncepcji i wszelkich obliczeń/interpretacji.

### Etap 3 — dodatki i ponowna ocena ryzyka

- Selektywny PDF na wizytę i ściąga dla osoby wspierającej po przeglądzie prywatności/treści.
- RKO/pierwsza pomoc wyłącznie po osobnym zatwierdzeniu, pracy redakcyjnej klinicznej oraz testach offline i wersjonowania.
- Pełne offline-first oznaczać jako gotowe dopiero po testach aktualizacji, wersji i zachowania bez sieci.

## Kryteria gotowości

- Żaden status rodzinny nie jest wywnioskowany z braku aktywności.
- Tryb pauzy nie ujawnia zapisanych dat, roli, perspektywy ani zainteresowań w widokach profilu, nie używa ich do automatycznych rekomendacji i nie odtwarza wyłączonych powiadomień po ponownym uruchomieniu.
- Tryb pauzy nie usuwa ani nie zmienia wydarzeń kalendarza użytkownika; ich powiadomienia pozostają neutralne i niezależne.
- Treści kliniczne i formalności mają źródło, wersję, datę przeglądu i właściciela aktualizacji.
- Nie dodano niedozwolonych kalkulatorów, indywidualnych rekomendacji, diagnoz, interpretacji objawów ani triage.
- Testy Fluttera, build i weryfikacja na emulatorze/telefonie są zapisane osobno od recenzji klinicznej; sukces techniczny nie zastępuje recenzji merytorycznej.
