# Plan aplikacji dla przyszłych rodziców i rodziców małych dzieci

## 1. Cel produktu

Aplikacja ma być osobistym, wiarygodnym przewodnikiem od przygotowań do starań o dziecko, przez ciążę i pierwszy rok życia dziecka, z możliwością rozwoju o kolejne lata. Łączy cztery role:

- **przewodnika po etapie** — podpowiada, co może być teraz przydatne;
- **biblioteki wiedzy** — udostępnia pełny katalog sprawdzonych treści;
- **organizera** — pomaga pamiętać o wydarzeniach, wizytach i własnych zadaniach;
- **asystenta informacyjnego** — pomaga znaleźć odpowiedź i prowadzi do źródeł.

Aplikacja wspiera użytkownika, ale nie zastępuje lekarza, położnej ani innego specjalisty. Nie stawia diagnoz, nie interpretuje objawów jako rozpoznania i nie obiecuje, że rozwój każdego dziecka będzie przebiegał identycznie.

## 2. Założenia projektowe

1. **Najpierw najważniejsze.** Użytkownik szybko widzi, co może być dla niego przydatne, bez konieczności przeglądania całej biblioteki.
2. **Pełny katalog pozostaje dostępny.** Personalizacja jest pomocą, a nie ograniczeniem.
3. **Spokojny, wspierający ton.** Bez straszenia, zawstydzania, oceniania i presji, że istnieje tylko jeden właściwy sposób rodzicielstwa.
4. **Wiarygodność jest procesem redakcyjnym.** Źródła, dowody i daty przeglądu są przechowywane wewnętrznie do audytu; interfejs podaje użytkownikowi jasną treść i jej zakres bez listy źródeł.
5. **Proste działanie.** Najczęstsze zadania da się wykonać w kilku intuicyjnych krokach.
6. **Prywatność od początku.** Zbieramy tylko dane potrzebne do wybranych funkcji; ustawienia są zrozumiałe i łatwo dostępne.
7. **Dostępność i inkluzywność.** Projekt uwzględnia różnych opiekunów, różne potrzeby i różne modele rodziny.

## 3. Główna nawigacja

Dolna nawigacja zawiera pięć głównych pozycji:

1. **Dla mnie** — dashboard dopasowany do użytkownika.
2. **Etap** — widok planowania, ciąży albo wieku dziecka.
3. **Wiedza** — wyszukiwarka i pełny katalog.
4. **Kalendarz** — wydarzenia i przypomnienia.
5. **Profil** — ustawienia, zainteresowania, rodzina i prywatność.

Ważna funkcja, np. „Zapytaj”, może być dostępna jako wyraźny przycisk na dashboardzie i w katalogu, zamiast tworzyć dodatkową pozycję w dolnym menu.

## 4. Jak użytkownik zaczyna korzystać z aplikacji

### 4.1. Onboarding

Onboarding powinien być krótki, podzielony na ekrany i możliwy do pominięcia tam, gdzie dane nie są niezbędne.

**Ekran 1 — Powitanie**
- Krótkie wyjaśnienie, w czym pomaga aplikacja.
- Główne wezwanie: „Dopasuj aplikację do siebie”.
- Opcja przejścia dalej bez zakładania konta, jeśli wybrany model produktu pozwoli na lokalny profil.

**Ekran 2 — Twoja sytuacja**
- Planuję dziecko.
- Jestem w ciąży.
- Jestem rodzicem lub opiekunem.
- Wspieram osobę w ciąży.
- Chcę zdobyć wiedzę ogólną.
- Możliwość zaznaczenia więcej niż jednej odpowiedzi.
- Opcjonalna perspektywa treści: kobieta, mężczyzna, inna lub pominięcie. Nie zastępuje ona roli użytkownika ani nie przesądza, kto jest w ciąży.

**Ekran 3 — Etap**
- Dla planowania: opcjonalne informacje o przygotowaniach.
- Dla ciąży: tydzień ciąży lub przewidywany termin porodu.
- Dla rodzica: data urodzenia dziecka; możliwość dodania kolejnego dziecka później.
- Jasna informacja, po co prosimy o dane i jak można je zmienić.

**Ekran 4 — Zainteresowania**
Użytkownik wybiera tematy, np. zdrowie, badania, emocje, poród, karmienie, sen, pielęgnacja, rozwój, bezpieczeństwo i organizacja życia rodzinnego.

**Ekran 5 — Gotowe**
Krótki podgląd przygotowanego dashboardu oraz możliwość późniejszej personalizacji.

Nie należy prosić o dostęp do powiadomień od razu przy pierwszym uruchomieniu. Najpierw aplikacja powinna pokazać wartość przypomnień, a zgodę zaproponować w kontekście, np. przy dodawaniu pierwszego wydarzenia.

### 4.2. Zmiana sytuacji użytkownika

Etap, termin, zainteresowania, rolę i opcjonalną perspektywę treści można zmienić w profilu. Perspektywa kobiety/mężczyzny nie zastępuje roli (np. osoba w ciąży, partner(ka), mama, tata) i nie służy do wnioskowania, kto jest w ciąży. Jeśli zmiana wpływa na dashboard, aplikacja wyjaśnia, co się zmieni. Stare artykuły, ulubione i wpisy użytkownika pozostają dostępne.

## 5. Jak działa dashboard „Dla mnie”

Dashboard jest ekranem startowym i osobistym centrum aplikacji. Ma pomagać, a nie konkurować o uwagę.

### 5.1. Kolejność treści

1. **Nagłówek kontekstowy** — np. „Dzień dobry” oraz informacja o wybranym etapie, bez nadmiernie poufałego tonu.
2. **Karta etapu** — tydzień ciąży lub wiek dziecka; krótkie objaśnienie i wejście do pełnego widoku etapu.
3. **Najważniejsze teraz** — maksymalnie kilka rekomendacji, dopasowanych do etapu i zainteresowań.
4. **Najbliższe wydarzenie** — termin z kalendarza lub zachęta do dodania pierwszego wydarzenia.
5. **Skróty** — np. „Zapytaj”, „Wyszukaj wiedzę”, „Dodaj przypomnienie”.
6. **Dla Ciebie** — zapisane materiały, kontynuacja czytania i wybrane tematy.

### 5.2. Personalizacja

- Użytkownik może ukryć, przestawić lub dodać sekcje.
- Może wybrać, czy chce widzieć rekomendacje, czy głównie własne skróty.
- Aplikacja nie powinna sugerować artykułu jako pilnego bez jasnego powodu.
- Każda rekomendacja prowadzi do pełnej treści i wskazuje, dlaczego została pokazana, np. „na podstawie wybranego etapu”.
- Użytkownik ma zawsze dostęp do całej biblioteki.

## 6. Widok „Etap”

Widok etapu porządkuje wiedzę w czasie, ale nie przedstawia jej jako obowiązkowego harmonogramu.

### Planowanie
Sekcje przygotowania, zdrowia, rozmów ze specjalistą, dobrostanu, relacji i organizacji. Można dodać checklistę własnych przygotowań.

### Ciąża
Widok tygodnia lub miesiąca z krótkim podsumowaniem, tematami do poznania, informacjami o typowych obszarach opieki oraz materiałami dla partnera/partnerki. Aplikacja zaznacza, że doświadczenia i zalecenia są indywidualne.

### Dziecko
Widok wieku dziecka i tematy podzielone na obszary, np. sen, karmienie, pielęgnacja, bezpieczeństwo, rozwój i dobrostan opiekuna. Informacje rozwojowe są orientacyjne, a nie przedstawiane jako test, który dziecko musi zaliczyć.

### Poruszanie się po czasie
Użytkownik może wrócić do wcześniejszych etapów lub podejrzeć kolejne. Przyszłe treści mogą być oznaczone jako „do odkrycia później”, ale nie blokują dostępu.

## 7. Katalog „Wiedza”

### 7.1. Struktura

Katalog ma kategorie i podkategorie, m.in.:

- planowanie rodziny;
- ciąża;
- badania i zdrowie;
- poród i połóg;
- karmienie i odciąganie pokarmu;
- sen i odpoczynek;
- pielęgnacja, pieluchy i codzienne obserwacje;
- dziennik zdrowia i wizyt;
- rozszerzanie diety;
- rozwój dziecka;
- bezpieczeństwo;
- emocje i relacje;
- organizacja i formalności.

### 7.2. Wyszukiwanie

- Duże, łatwo zauważalne pole wyszukiwania.
- Wyniki podczas wpisywania lub po zatwierdzeniu zapytania.
- Filtry: etap, kategoria, typ materiału i czas czytania.
- Czytelny komunikat, gdy nie ma wyników, wraz z propozycją innych haseł lub kategorii.
- Wyszukiwanie powinno rozumieć potoczne sformułowania i kierować do zatwierdzonych materiałów.

### 7.3. Karta artykułu

Karta w katalogu pokazuje:
- tytuł;
- krótkie streszczenie;
- kategorię lub etap;
- orientacyjny czas czytania;
- oznaczenie typu treści, np. artykuł, lista, słownik;
- możliwość zapisania do ulubionych.

### 7.4. Widok artykułu

Każdy artykuł ma powtarzalny układ:

1. Tytuł i krótkie wprowadzenie.
2. Najważniejsza odpowiedź lub podsumowanie na początku.
3. Spis treści przy dłuższych materiałach.
4. Krótkie sekcje z czytelnymi nagłówkami.
5. Lista praktycznych wniosków, jeśli pasuje do tematu.
6. Wyróżniona sekcja „Kiedy skontaktować się ze specjalistą”, gdy jest potrzebna.
7. Jasny zakres treści i informacja o jej edukacyjnym charakterze, bez nazw źródeł.
8. Powiązane artykuły, zapisanie do ulubionych i udostępnienie.

Źródła, dowody i dane recenzenckie pozostają wewnętrzne. Użytkownik może przejść do pełnego, zatwierdzonego materiału lub powiązanego artykułu bez wyświetlania bibliografii.

## 8. „Zapytaj” — asystent informacyjny

### 8.1. Przepływ

1. Użytkownik wpisuje pytanie lub wybiera proponowany temat.
2. Aplikacja prezentuje odpowiedź zwięźle, a następnie opcję rozwinięcia.
3. Użytkownik może otworzyć pełny, zatwierdzony materiał powiązany z odpowiedzią; szczegóły źródeł i dowodów pozostają wewnętrzne.
4. Użytkownik może przejść do artykułu, zadać kolejne pytanie albo zapisać odpowiedź.

### 8.2. Zasady odpowiedzi

- Asystent odpowiada na podstawie zatwierdzonej bazy treści.
- Nie udaje pewności, jeśli źródła nie pozwalają na jednoznaczną odpowiedź.
- Nie diagnozuje, nie przepisuje leczenia i nie interpretuje indywidualnych objawów jako rozpoznania.
- Nie prowadzi triage ani nie udziela pilnych porad medycznych. Przy pytaniach o indywidualne objawy zachęca do kontaktu ze specjalistą, bez diagnozowania ani określania poziomu pilności.
- Jasno oddziela wiedzę ogólną od indywidualnych zaleceń medycznych.

Jeśli nie ma jeszcze sprawdzonego asystenta, pierwsza wersja może udostępnić wyszukiwanie pytań w katalogu i ręcznie przygotowane odpowiedzi na najczęstsze pytania. Lepiej uruchomić prostszą, wiarygodną wersję niż niezweryfikowaną funkcję generującą porady.

## 9. Kalendarz i przypomnienia

### 9.1. Dodawanie wydarzenia

Użytkownik wybiera „Dodaj wydarzenie”, a następnie:
- nazwę;
- datę i godzinę;
- opcjonalne miejsce lub notatkę;
- przypomnienie i jego wyprzedzenie.

W obecnym zakresie każde wydarzenie jest jednorazowe; powtarzalność można rozważyć w późniejszej wersji. Wydarzenia mogą być własne albo sugerowane przez aplikację. Te dwa typy muszą być wizualnie rozróżnialne.

### 9.2. Widoki kalendarza

- Lista najbliższych wydarzeń jako domyślny, czytelny widok.
- Widok miesiąca jako alternatywa.
- Filtry według rodzaju wydarzenia.
- Szybkie oznaczenie wydarzenia jako zrealizowanego, przełożonego lub anulowanego.

### 9.3. Powiadomienia

- Przypomnienia są lokalne i działają offline na Androidzie. Uprawnienie systemowe jest proponowane dopiero wtedy, gdy użytkownik świadomie włączy przypomnienie.
- Treść powiadomienia jest neutralna, nie zawiera nazwy wydarzenia ani wrażliwych szczegółów na ekranie blokady.
- Brak odpowiedzi nie powoduje ponownego wysłania tego samego powiadomienia.
- Możliwe jest ustawienie ciszy nocnej i całkowite wyłączenie wybranych kategorii.

## 10. Ulubione, notatki i checklisty

- Artykuły można zapisywać do ulubionych i grupować w proste listy.
- Użytkownik może robić prywatne notatki, np. pytania na wizytę.
- Checklisty można odhaczać, edytować i — jeśli to możliwe — udostępniać drugiemu opiekunowi.
- Aplikacja rozróżnia listy informacyjne przygotowane przez redakcję od własnych list użytkownika.
- Dane użytkownika można edytować, eksportować lub usunąć zgodnie z zakresem produktu i obowiązującymi przepisami.

## 11. Profile rodzinne i wiele dzieci

W profilu można dodać kilka dzieci lub przełączyć się między kontekstami. W późniejszej wersji warto umożliwić:

- zaproszenie drugiego rodzica lub opiekuna;
- wspólny kalendarz;
- udostępnienie wybranych checklist i notatek;
- zarządzanie dostępem i odłączenie drugiej osoby.

Współdzielenie jest opcjonalne. Konto jednej osoby powinno działać samodzielnie, bez konieczności zapraszania partnera lub partnerki.

## 12. Moduły codziennej opieki

Moduły dziennika mają ułatwiać pamiętanie i współpracę między opiekunami. Nie są obowiązkowym monitoringiem ani narzędziem do diagnozowania. Użytkownik sam decyduje, co zapisuje; każdy wpis można poprawić lub usunąć.

### 12.1. Karmienie

Moduł karmienia pozwala szybko zapisać sposób karmienia i — jeśli użytkownik chce — dodatkowe szczegóły.

**Typy wpisów:**
- karmienie piersią;
- mleko odciągnięte;
- mieszanka;
- karmienie mieszane, z możliwością dodania więcej niż jednego typu;
- później: pokarmy uzupełniające w ramach osobnego modułu rozszerzania diety.

**Karmienie piersią:**
- rozpoczęcie i zakończenie stopera;
- możliwość pauzy i wznowienia;
- wybór lewej, prawej lub obu piersi;
- przełączenie strony w trakcie karmienia;
- ręczne wpisanie lub poprawienie czasu i godziny;
- możliwość zapisania karmienia bez pomiaru czasu i bez wskazania strony.

**Karmienie butelką:**
- wybór mleka odciągniętego, mieszanki lub innego skonfigurowanego typu;
- opcjonalna ilość, np. w mililitrach;
- opcjonalna notatka.

**Widoki i działanie:**
- szybki przycisk „Dodaj karmienie” z kontekstu dziecka;
- lista wpisów z danego dnia oraz chronologiczna historia;
- podsumowanie ostatniego karmienia i ostatnio użytej strony, jeżeli zostały zapisane;
- możliwość edycji i usunięcia wpisu;
- opcjonalne udostępnienie wpisów drugiemu opiekunowi.

Zapis ma być możliwy jedną ręką i w kilku prostych krokach. Stoper jest opcjonalny, a aplikacja nie ocenia częstotliwości karmień ani nie wnioskuje o ilości pokarmu przyjętego z piersi na podstawie czasu karmienia. Przypomnienia są dobrowolne, konfigurowalne i nie wywołują poczucia winy. Uprawnienie systemowe jest proponowane dopiero wtedy, gdy użytkownik świadomie włączy przypomnienie; komunikat jest neutralny, nie zawiera nazwy zdarzenia i nie jest ponawiany.

### 12.2. Odciąganie i przechowywanie pokarmu

Rozszerzenie karmienia może pozwolić zapisać odciąganie: datę i godzinę, ilość, stronę lub strony oraz notatkę. W dalszej wersji można dodać własne oznaczenia porcji i przypomnienia dotyczące przechowywania. Zasady bezpieczeństwa muszą pochodzić ze zweryfikowanych, aktualizowanych źródeł; aplikacja nie powinna automatycznie zakładać warunków przechowywania.

### 12.3. Sen i odpoczynek

Dziennik snu dziecka może zawierać początek i koniec snu, opcjonalny rodzaj snu oraz notatkę. Powinien umożliwiać szybkie rozpoczęcie i zakończenie zapisu, ręczną korektę oraz podgląd historii dnia. Dane mają służyć organizacji i rozmowie z opiekunem lub specjalistą, nie ocenie dziecka względem sztywnej normy.

### 12.4. Pieluchy i codzienne obserwacje

Opcjonalne, szybkie wpisy dotyczące zmiany pieluchy i wybranych codziennych obserwacji. Zakres danych powinien pozostać ograniczony i konfigurowalny. Aplikacja nie interpretuje tych zapisów jako diagnozy ani nie wyciąga alarmujących wniosków bez podstawy i zatwierdzonego procesu merytorycznego.

### 12.5. Dziennik zdrowia i wizyt

- lista pytań do omówienia podczas wizyty;
- prywatne notatki po konsultacji;
- przypomnienia i terminy;
- opcjonalne zapisy pomiarów z datą i wskazaniem, kto lub skąd wprowadził wartość;
- możliwość edycji, eksportu lub usunięcia wpisów.

Wizualizacje pomiarów są pomocą do obserwacji i rozmowy ze specjalistą, a nie automatyczną oceną zdrowia. Nie należy formułować diagnoz ani zaleceń na podstawie samych zapisów w aplikacji.

### 12.6. Ukojenie i codzienne rytuały

Prywatna lista czynności, które opiekun chce pamiętać jako pomocne w codziennych sytuacjach, np. spacer, noszenie lub spokojne otoczenie. To osobista ściąga, nie gwarantowany sposób na uspokojenie każdego dziecka.

### 12.7. Rozszerzanie diety

Moduł planowany na późniejszy etap może zawierać dziennik wprowadzanych pokarmów, osobiste notatki i materiały edukacyjne. Informacje o alergiach, bezpieczeństwie i ryzyku zadławienia wymagają szczególnej weryfikacji merytorycznej. Aplikacja nie diagnozuje alergii ani nie zastępuje konsultacji.

### 12.8. Współdzielenie opieki

Jeśli użytkownik zdecyduje się zaprosić drugiego opiekuna, może udostępnić wybrane wpisy, kalendarz lub checklisty. Zakres dostępu musi być widoczny i możliwy do zmiany lub cofnięcia. Konto powinno działać w pełni także bez współdzielenia.

## 13. Zasady prezentowania treści

### Ton komunikacji

- ciepły, rzeczowy, spokojny i nieoceniający;
- bez nakazów, zawstydzania i przesadnie zdrobniałego języka;
- bez założeń, że każdy użytkownik jest matką, ojcem, jest w związku lub ma identyczne doświadczenia;
- jasne oznaczanie informacji orientacyjnych i różnic indywidualnych.

### Forma

- krótkie streszczenie przed długim tekstem;
- jeden główny temat na kartę;
- umiarkowana liczba elementów na ekranie;
- proste ikony wspierające tekst, nie zastępujące go;
- ilustracje i wykresy wyłącznie wtedy, gdy objaśniają temat;
- brak automatycznie odtwarzanych animacji lub dźwięków.

### Źródła i redakcja

Każdy materiał powinien mieć wewnętrzne metadane: autora, recenzenta, źródła/dowody, datę publikacji i datę przeglądu. Panel redakcyjny powinien pozwalać na aktualizację, wersjonowanie, wycofanie i oznaczenie materiału do ponownej weryfikacji. Nazwy źródeł nie są domyślnie prezentowane użytkownikowi.

## 14. Kierunek wizualny

### 14.1. Charakter

Aplikacja ma być nowoczesna, przyjazna i wyróżniająca się, ale nie infantylna ani przesłodzona. Powinna kojarzyć się ze spokojem, zaufaniem i uporządkowaną wiedzą, a nie z klinicznym systemem lub sklepem z produktami dla dzieci.

### 14.2. Kolory

Proponowany kierunek:
- ciepła, jasna baza, np. złamana biel lub bardzo jasny krem;
- główny kolor: stonowana zieleń, morski turkus albo głęboki granat jako kolor zaufania;
- uzupełniające, delikatne barwy dla kategorii, np. brzoskwinia, lawenda i jasny błękit;
- kontrastowy kolor akcji używany oszczędnie;
- tekst w ciemnym, czytelnym odcieniu.

Kolor nie może być jedynym sposobem przekazania znaczenia. Kategorie powinny mieć także etykiety i ikony.

### 14.3. Typografia i układ

- Czytelny bezszeryfowy krój pisma.
- Wyraźna hierarchia: tytuł, nagłówek, tekst, metadane.
- Duży rozmiar tekstu podstawowego i wygodne odstępy między wierszami.
- Karty z umiarkowanym zaokrągleniem i subtelnym podziałem powierzchni.
- Duże, łatwe do trafienia przyciski; ważne działania nie mogą być ukryte w małych ikonach.
- Ograniczona liczba krojów, kolorów i stylów ikon.

### 14.4. Ilustracje i wyróżnienie marki

Warto używać autorskich, prostych ilustracji i charakterystycznego motywu przewodniego, np. rozwijającej się ścieżki lub delikatnej linii łączącej etapy. Unikać generycznych zdjęć szczęśliwych rodzin na każdym ekranie. Grafika ma uzupełniać treść i wspierać różnorodność, a nie narzucać jednego obrazu rodzicielstwa.

### 14.5. Tryb ciemny

W aplikacji dostępny jest wybór **Jasny / Ciemny / System** w zakładce Profil. Preferencja zapisywana jest lokalnie, a ciemny motyw korzysta z osobnej semantycznej palety zamiast odwracania kolorów. Weryfikacja testami Fluttera i na urządzeniu pozostaje do wykonania.

## 15. Zachowanie interfejsu i mikrointerakcje

- Ważne akcje mają jasne etykiety: „Dodaj przypomnienie”, „Zapisz artykuł”, „Czytaj pełny materiał”.
- Po zapisaniu lub odhaczeniu pojawia się krótkie potwierdzenie.
- Usuwanie i zmiany mają możliwość cofnięcia, gdy to praktyczne.
- Długie ładowanie zastępują szkielety ekranów lub czytelny wskaźnik postępu.
- Puste ekrany wyjaśniają, co można zrobić, np. „Nie masz jeszcze wydarzeń — dodaj pierwsze przypomnienie”.
- Błędy są wyjaśnione prostym językiem i podają następny możliwy krok.
- Animacje są krótkie, subtelne i możliwe do ograniczenia przez ustawienia dostępności systemu.

## 16. Responsywność, szybkość i Android

### Responsywność

Podstawowy cel to telefon z Androidem, ale układ powinien dobrze działać na małych i dużych ekranach:
- układ jednokolumnowy na telefonach;
- większe marginesy i szersze karty na większych ekranach;
- na tabletach możliwy układ dwukolumnowy dla katalogu i artykułu;
- poprawne działanie przy powiększonym tekście i zmianie orientacji;
- bez poziomego przewijania kluczowych ekranów.

### Szybkość

- Najpierw ładuje się szkielet i najważniejsza zawartość ekranu.
- Obrazy są ograniczone, kompresowane i ładowane w odpowiednim rozmiarze.
- Artykuły tekstowe powinny otwierać się szybko i nie zależeć od ciężkich animacji.
- Warto buforować ostatnio otwarte treści i ulubione, aby część aplikacji była dostępna przy słabym połączeniu.
- Błędy sieci nie powinny kasować wpisanego tekstu ani notatek.

### Android

- Zgodność z aktualnymi wersjami Androida oraz testy na różnych rozmiarach i gęstościach ekranu.
- Powiadomienia zgodne z uprawnieniami i zasadami Androida; prośba o zgodę dopiero przy użyciu funkcji.
- Obsługa cofania, klawiatury ekranowej, czytników ekranu i ustawień powiększenia tekstu.
- Projektowanie komponentów tak, aby późniejsza wersja iOS mogła zachować tę samą logikę produktu, treści i strukturę nawigacji.

## 17. Prywatność i bezpieczeństwo danych

- Zbieramy tylko dane potrzebne do funkcji, z których użytkownik korzysta.
- Przed podaniem danych wyjaśniamy, po co są potrzebne.
- Użytkownik może zmienić profil, wyłączyć personalizację i powiadomienia.
- Jasno opisujemy przechowywanie, synchronizację, udostępnianie i usuwanie danych.
- Dane dzieci i dane dotyczące zdrowia wymagają szczególnie ostrożnego traktowania.
- Blokada aplikacji PIN-em lub biometrią może być opcjonalna.
- Treść powiadomień na ekranie blokady powinna być kontrolowana przez użytkownika.

## 18. Wymagane stany ekranów

Każdy ekran należy zaprojektować nie tylko dla sytuacji idealnej, ale także dla stanów:

- ładowanie;
- brak danych;
- brak połączenia;
- błąd pobierania lub zapisu;
- brak wyników wyszukiwania;
- odmowa uprawnienia do powiadomień;
- użytkownik bez skonfigurowanego etapu;
- użytkownik zmieniający etap lub profil dziecka.

## 19. Proponowany zakres pierwszej wersji

### MVP — pierwsza użyteczna wersja

1. Onboarding, wybór etapu i zainteresowań.
2. Dashboard z rekomendacjami i skrótami.
3. Widoki: planowanie, ciąża i dziecko do 1. roku życia.
4. Katalog i wyszukiwarka zatwierdzonych treści.
5. Artykuły z jasnym zakresem treści; metadane dowodowe i data przeglądu są utrzymywane wewnętrznie.
6. Ulubione i ostatnio czytane.
7. Kalendarz z jednorazowymi wydarzeniami własnymi i lokalnymi przypomnieniami.
8. Podstawowy moduł karmienia: timer karmienia piersią z wyborem strony oraz opcjonalne wpisy karmienia butelką.
9. Podstawowe ustawienia prywatności i personalizacji.
10. Dostępność, stany błędów i działanie przy słabym połączeniu.

### Kolejne etapy

- asystent odpowiadający w oparciu o zatwierdzoną bazę wiedzy;
- dzienniki snu, pieluch i codziennych obserwacji;
- dziennik zdrowia i wizyt;
- zapisy odciągania i bezpiecznego przechowywania pokarmu;
- rozszerzanie diety;
- profile wielu dzieci;
- opcjonalne współdzielenie wpisów opieki, kalendarza i checklist;
- tryb offline dla wybranych materiałów;
- kolejne lata rozwoju dziecka;
- dodatkowe języki i platforma iOS.

## 20. Jak sprawdzić, czy projekt działa

Przed szerokim wdrożeniem warto przeprowadzić testy użyteczności z osobami planującymi dziecko, osobami w ciąży, rodzicami i partnerami. Uczestnicy powinni wykonać konkretne zadania:

- znaleźć odpowiedź na pytanie;
- otworzyć pełny, zatwierdzony materiał powiązany z odpowiedzią;
- dodać przypomnienie;
- zmienić etap lub zainteresowania;
- zapisać artykuł i odnaleźć go ponownie;
- znaleźć pełny katalog mimo spersonalizowanego dashboardu.

Obserwujemy, czy użytkownik rozumie nazwy sekcji, czy potrafi znaleźć potrzebne informacje bez pomocy i czy ton aplikacji jest wspierający, a nie oceniający. Po wdrożeniu można mierzyć m.in. skuteczność wyszukiwania, ukończenie zadań, szybkość działania, liczbę błędów i oceny przydatności treści — bez zbierania danych, które nie są potrzebne.

## 21. Podsumowanie doświadczenia

Użytkownik otwiera aplikację i od razu widzi swój etap, najważniejsze materiały, nadchodzące wydarzenie i prosty sposób zadania pytania. Jeśli potrzebuje więcej, przechodzi do pełnego katalogu, czyta materiał, zapisuje artykuł albo dodaje własne przypomnienie. Interfejs pozostaje spokojny i czytelny, treść jest podawana bez presji, a użytkownik zachowuje kontrolę nad personalizacją, danymi i powiadomieniami.

## 22. Dodatkowe wymagania produktu i roadmapa

Poniższe punkty rozszerzają plan mobilnej aplikacji Flutter Lullabay w `/home/user`. Nie oznaczają, że całość ma trafić do pierwszego wydania. Szczegółowe kryteria, warunki realizacji i stan każdego punktu są w **[`docs/roadmap_dodatkowe_wymagania_2026-12-12.md`](roadmap_dodatkowe_wymagania_2026-12-12.md)**. `/home/user/rag_content_system` jest osobnym komponentem treści/RAG, a nie jedynym repozytorium aplikacji.

### 22.1. Główne obszary do roadmapy

| ID | Obszar | Kierunek |
|---|---|---|
| RQ-01 | Wstrzymanie treści ciążowych / tryb po stracie | P0; status zmienia tylko użytkownik, bez pytania o powód; pierwszy wycinek trybu pauzy jest w kodzie, ale wymaga testów i weryfikacji na urządzeniu. |
| RQ-02 | Płodność mężczyzny/partnera | P2; edukacja bez obwiniania, po przeglądzie źródeł; bez diagnozy i interpretacji wyników. |
| RQ-03 | Równorzędne karmienie butelką | P1; audyt języka, nawigacji i treści dla mieszanki, mleka odciągniętego i karmienia mieszanego. |
| RQ-04 | Wiek korygowany wcześniaków | P1 po zatwierdzeniu reguły klinicznej; na razie bez obliczeń wieku korygowanego. |
| RQ-05 | Tryb dyskretny i prywatność | P0; istnieją neutralne treści powiadomień, ale PIN/biometria i pełny threat model nie są wdrożone. |
| RQ-06 | Dobrostan psychiczny rodziców i wypalenie | P2; ogólna edukacja i ścieżki pomocy po recenzji; bez przesiewu i diagnozy. |
| RQ-07 | „Co zmieniło się od ostatniego dziecka” | P1; opcjonalne porównanie wersjonowanych treści, bez założenia wcześniejszego dziecka. |
| RQ-08 | Antykoncepcja po porodzie i powrót płodności | P2, wyłącznie ogólna edukacja; żadnych indywidualnych wyliczeń ani rekomendacji. |
| RQ-09 | Formalności w Polsce | P2; wersjonowane dane z oficjalnym źródłem i okresem obowiązywania, bez stałych kwot w kodzie. |
| RQ-10 | Udokumentowana bramka MDR | P0; status nierozstrzygnięty, funkcje graniczne zablokowane do formalnego przeglądu. |

### 22.2. Dodatkowe pomysły backlogu

- **BQ-01:** selektywny PDF na wizytę, lokalny podgląd i świadomy wybór danych. Istnieją eksporty PDF modułu/dziennika, ale nie potwierdzają jeszcze konfiguratora eksportu na wizytę.
- **BQ-02:** pierwsza pomoc/RKO niemowlęcia — tylko po osobnej recenzji pediatrycznej, wersjonowaniu i testach offline; nie generować przez RAG.
- **BQ-03:** pełna obsługa offline — lokalne treści i zapisy już istnieją; aktualność pakietów, aktualizacje i zachowanie bez sieci wymagają weryfikacji.
- **BQ-04:** dobrowolna, konfigurowalna ściąga porodowa dla osoby wspierającej, bez niezatwierdzonych wskazówek klinicznych.

### 22.3. Zakres pierwszej implementacji RQ-01

W profilu dodano ręcznie uruchamiany status `paused` / „Treści wstrzymane”. Nie zapisuje on powodu. Zapisane daty, rola, perspektywa i zainteresowania pozostają lokalnie do ewentualnego wznowienia, ale w trybie pauzy nie są pokazywane w podsumowaniu profilu ani formularzu i nie są używane do automatycznego dopasowania. Dashboard wstrzymuje rekomendacje, codzienną kartę, tygodniowe podsumowanie oraz sekcję „Dla Ciebie”; katalog „Wiedza” nie wyświetla automatycznych rekomendacji. Powiadomienia o codziennej karcie są wyłączane i anulowane. Pełna biblioteka pozostaje dostępna do świadomego przeglądania. Własne wydarzenia kalendarza nie są usuwane; ich przypomnienia są neutralne i niezależne. Aplikacja nie ma obecnie osobnego harmonogramu przypomnień „tydzień ciąży”.

To jest **częściowa implementacja**, nie zweryfikowana funkcja wydania: testy Fluttera, analiza/build i testy na emulatorze/telefonie pozostają do wykonania. Tryb pauzy nie jest trybem ukrycia aplikacji i nie zastępuje analizy zagrożeń dla RQ-05. Płodność, antykoncepcja i objawy pozostają ogólną, niepersonalizowaną edukacją; bez udokumentowanego przeglądu MDR nie dodawać kalkulatorów, indywidualnych rekomendacji, diagnozy, interpretacji objawów ani triage.

### 22.4. Nowe propozycje A/B/C do oceny

To docelowy zakres 28 funkcji A/B/C do wdrożenia etapami, nie wszystko naraz w MVP. Szczegółowe wymagania, prywatność, wykonalność platformową i bramki kliniczne/MDR opisuje dokument roadmapy; zachowano identyfikatory z listy źródłowej.

**A. Mechanizmy edukacyjne**
- **A2:** rozłożone powtórki tylko dla treści krytycznych (RKO niemowlęcia, zadławienie, gorączka poniżej 3 miesięcy) — po recenzji klinicznej, bez RAG i bez sugerowania certyfikacji. **Stan:** dodano wyłącznie niekliniczny szkielet metadanych wersji, bramkę źródeł oraz osobnych akceptacji klinicznej/bezpieczeństwa i czysty scheduler z konfigurowalnymi odstępami. Katalog jest pusty; nie ma kart, treści, UI, trwałego zapisu ani powiadomień. Funkcja pozostaje nieaktywna do dostarczenia aktualnych zatwierdzonych wytycznych i rzeczywistych recenzji; produkcyjna częstotliwość powtórek nie została wybrana.
- **A4:** słowniczek ok. 60 terminów medycznych z krótkimi, prostymi objaśnieniami; nie interpretuje indywidualnych wyników. **Stan:** dodano wyłącznie pusty katalog metadanych i wyszukiwanie in-memory nad lokalnymi wpisami; brak haseł, UI, trwałego zapisu i żądań sieciowych. Treści nie są aktywne do czasu dodania zweryfikowanych, zatwierdzonych haseł.
- **A10:** „Pokaż to tacie” — edytowalna karta w trzech slajdach do dobrowolnego udostępnienia; rozważyć też neutralną nazwę „osobie wspierającej”. W kodzie są trzy ogólne tematy wsparcia, podgląd i korekta treści oraz eksport PDF przez systemowy arkusz udostępniania; bez profilu i danych Dziennika. Ukierunkowane testy eksportu PDF i ekranu edycji/podglądu przeszły.

**B. Ułatwienia — deklarowany największy zwrot**
- **B1–B4:** widget ekranu blokady „ostatnie karmienie”, Live Activity/Dynamic Island dla karmienia/snu, jedno-tapowe logowanie z Apple Watch/Wear OS i wywoływane głosem skróty Siri/Asystenta. Wymagają osobnej oceny platform i prywatności; bez stałego nasłuchiwania.
- **B5–B6:** synchronizacja rodziców/opiekunów na wspólnej bazie oraz 24-godzinny, ograniczony link z trzema zadaniami dla bliskiej osoby. To zmienia model lokalny; wymaga zgody, kontroli dostępu, ograniczonego zakresu i możliwości cofnięcia. **Nie są częścią bieżącego etapu:** priorytetem jest uruchomienie i sprawdzenie obecnej aplikacji bez nowych usług integrujących. B6/Firebase odłożono 2026-12-12; wrócić do integracji dopiero po osobnej decyzji. Szczegóły: `docs/b6_guest_tasks_design_2026-12-12.md`.
- **B8, B10:** wspólna oś czasu wizyt/badań/objawów/leków i eksport wybranych wizyt/badań do ICS; bez interpretacji klinicznej, z podglądem eksportu i ochroną wrażliwych danych. **B10 — pierwszy wycinek:** wybór i podgląd lokalnych, zaplanowanych wydarzeń przed jawnym udostępnieniem pliku ICS; eksportuje neutralny tytuł, czas rozpoczęcia w UTC, stabilny UID i `SEQUENCE`, bez nazwy, miejsca, notatki ani przypomnienia; podgląd ostrzega, że kalendarz docelowy może dodać własne domyślne powiadomienie. Dodano testy formatu, stref/DST, aktualizacji, duplikatów, prywatności i podglądu. Sześć ukierunkowanych testów pure-Dart formattera/modelu przeszło przez `dart test` (6/6), a analiza tych plików była czysta; widgetowy test Fluttera zawisł na `loading`, a pełna analiza i build web nie zakończyły się w limicie. Użytkownik potwierdził lokalny test B10; konkretne kalendarze i wyniki ponownego importu nie zostały zapisane, więc nie przypisuję testu do aplikacji ani nie zakładam pokrycia wszystkich importerów. Zachowanie UID/SEQUENCE przy ręcznym imporcie może różnić się między kalendarzami.
- **B11–B14:** opcjonalny tryb nocny po 23:00, słownik potocznych synonimów w wyszukiwarce, adaptacyjne przypomnienia oraz onboarding 60-sekundowy z edytowalnymi presetami. **B11 — pierwszy wycinek:** lokalny harmonogram (domyślnie wyłączony, 23:00–06:00, edytowalny), ręczne nadpisanie tylko w sesji aplikacji, ciemna paleta, większe cele dotykowe i ograniczone animacje ekranowe/przejścia; sprawdza lokalny czas i DST, nie wnioskuje z godziny o stanie rodziny ani nie wywołuje dźwięku/powiadomień. Osiem testów pure-Dart przeszło w `TZ=Europe/Warsaw`; analiza Fluttera i test runtime na urządzeniu czekają na stabilne narzędzia. B12 — lokalny słownik w wersji 2 jest używany w katalogu Wiedza i ekranie „Zapytaj”; pojedyncza literówka rozwija się tylko przy jednoznacznym aliasie. Ukierunkowane testy jednostkowe i widgetowe przeszły (15/15); analiza usługi i testu jednostkowego również przeszła bez uwag. **B13 — pierwszy wycinek Android:** osobny opt-in dla adaptacji pory powiadomień kart „Dziś dla Was”; zapisuje wyłącznie lokalne znaczniki czasu jawnych otwarć, także przy starcie z powiadomienia. Próg to 3 otwarcia z ostatnich 30 dni; pora wyznaczana jest medianą lokalnej godziny, a poniżej progu wraca do 10:00. Dostarczenie, brak reakcji, odrzucenie i przypomnienia kalendarza nie są sygnałami. Profil udostępnia wyłącznik, bieżący stan/liczbę/pory i reset historii; po wyłączeniu nie dopisuje się zdarzeń. Cztery testy pure-Dart algorytmu przeszły; ukierunkowana analiza algorytmu, modelu, usługi i repozytorium była czysta. Flutter test zakończył się błędem wewnętrznym kompilatora, analiza providera/UI, build i urządzenie nie są potwierdzone. B14 — pierwszy wycinek: trzy szybkie zestawy zainteresowań zapisują tylko tematy w trybie wiedzy ogólnej, bez etapu, roli, płci/perspektywy, dat i pomiarów; pełna ścieżka pozostaje dostępna, a presety wstępnie zaznaczają tematy. Skrót nie włącza powiadomień, synchronizacji ani udostępniania. Testy jednostkowe przeszły; widgetowy test i analiza ekranu wymagają ponowienia w stabilnym środowisku.
- **B17:** gościnny „pokaz dla babci” — trzy ekrany, duży tekst, syntetyczne dane i bez logowania. Pierwszy wycinek jest dostępny z onboardingu i Profilu; pokaz nie czyta ani nie zapisuje danych użytkownika. Ukierunkowane testy widgetowe przeszły.

**C. „Bajery z sensem”**
- **C1:** edukacyjna wizualizacja AR rozmiaru 1:1, bez obietnicy dokładnego pomiaru.
- **C3–C4:** kołysanka z imieniem oraz bajka z wcześniej nagranym głosem rodzica; z prawami do audio, zgodą i prywatnym przechowywaniem.
- **C5–C6:** skrzynka listów do odczytu za rok/5/18 lat oraz album do druku z wybranych wpisów i zdjęć; wymagają kontroli podglądu, retencji i udostępnienia.
- **C7–C10:** delikatne podsumowanie nocy bez ocen, film z opcjonalnych sekundowych klipów, biały szum/dźwięki stylizowane z timerem oraz porównanie wyłącznie z własnym wpisem sprzed miesiąca.
- **C11–C13:** prywatna, opcjonalna mapa wspomnień; lokalny, ręczny tryb dyżuru; mikro-celebracje bez punktów, serii i rankingów. C12 — pierwszy wycinek: odwracalny przełącznik na tym urządzeniu wstrzymuje wyłącznie opcjonalne powiadomienia kart, zachowuje bazową preferencję i nie dotyka kalendarza/Skrzynki czasu; część współdzielona pozostaje zablokowana do bramek B5. C13 — lokalny, domyślnie wyłączony komunikat po udanym zapisie wpisu Dziennika, także dla wpisu karmienia ze szkicu głosowego; brak śledzenia braku aktywności. Testy wcześniejszego wycinka C13 przeszły, a czysty test pure-Dart trzech wariantów komunikatu przeszedł; nowy test Fluttera dla wpisu głosowego nie uzyskał wyniku, bo runner zatrzymał się na `loading`.

Dla A2, B8 i wszelkich funkcji, które mogłyby interpretować objawy lub wpływać na decyzje zdrowotne, obowiązują bramki kliniczne/MDR. Funkcje ekranów blokady, synchronizacji, linków, głosu, zdjęć i lokalizacji wymagają osobnego przeglądu prywatności i bezpieczeństwa.
