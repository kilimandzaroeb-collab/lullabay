# Wymagania produktu i roadmapa — ciąża, połóg i rodzicielstwo

**Status:** wersja robocza do zatwierdzenia produktu i przeglądu klinicznego/regulacyjnego

**Data:** 2026-12-12

**Baza:** uwagi właściciela produktu z tej rozmowy; bez niezależnej weryfikacji podanych statystyk, uprawnień ani klasyfikacji MDR.

## 1. Ustalenia zakresu

- Główne 10 obszarów użytkownika trafia do roadmapy. Eksport PDF, pierwsza pomoc/RKO niemowlęcia, tryb offline i ściąga porodowa dla osoby wspierającej są kandydatami do backlogu, a nie obietnicą pierwszego wydania.
- Na obecnym etapie funkcje płodności, antykoncepcji i objawów mają pozostać **ogólną, niepersonalizowaną edukacją**. Nie planuje się kalkulatora dni płodnych ani antykoncepcyjnego, indywidualnej interpretacji objawów, diagnozy ani triage.
- To ograniczenie funkcjonalne **nie jest decyzją o klasyfikacji MDR**. Status regulacyjny pozostaje nierozstrzygnięty; przed kodowaniem funkcji mogących zmienić zamierzone przeznaczenie wymagany jest udokumentowany przegląd z kompetentnym specjalistą.
- Ten dokument opisuje rozszerzenia produktu i należy do komponentu treści/RAG w katalogu `rag_content_system/`. Mobilny klient Lullabay jest aplikacją Flutter w katalogu głównym repozytorium i ma już lokalny profil, dashboard, kalendarz, powiadomienia, dzienniki oraz eksport PDF. Wymagania poniżej nie oznaczają, że tych podstawowych funkcji w aplikacji nie ma.
- RAG nie jest klientem mobilnym. Integracja treści, bezpieczne wersjonowanie/aktualizacja pakietów i kompletna weryfikacja prywatności po stronie aplikacji pozostają osobnymi zadaniami. Pierwszy wycinek ręcznego trybu pauzy jest opisany i wdrażany w dokumentacji Fluttera `../../docs/roadmap_dodatkowe_wymagania_2026-12-12.md`.

## 2. Cel produktu i granice bezpieczeństwa

Aplikacja ma oferować łatwo dostępne, niediagnostyczne informacje i narzędzia organizacyjne dla osób planujących ciążę, w ciąży, po stracie, po porodzie oraz dla partnerów i innych osób wspierających. Nie powinna oceniać decyzji żywieniowych, przerzucać winy za trudności z płodnością ani sugerować, że aplikacja zastępuje lekarza.

**Wyłączenia obecnego zakresu:** diagnozowanie i leczenie; dawki lub schematy leków; interpretowanie badań; personalizowane rekomendacje antykoncepcyjne; kalkulowanie płodności z przeznaczeniem do unikania ciąży; interpretacja objawów i alarmy medyczne; automatyczne rozpoznawanie poronienia, depresji lub wypalenia. Treści alarmowe i RKO nie mogą być tworzone z generatywnego RAG.

## 3. Wymagania funkcjonalne — 10 obszarów głównych

| ID | Obszar | Proponowany priorytet | Wymagania i kryteria akceptacji |
|---|---|---|---|
| RQ-01 | Tryb po stracie lub zakończeniu ciąży | **P0 — bezpieczeństwo** | Status zmienia wyłącznie użytkownik; aplikacja nie wnioskuje o stracie z braku aktywności. Dostępna jest natychmiastowa opcja wstrzymania treści ciążowych bez podawania przyczyny. Po zmianie statusu anulowane są lokalne i oczekujące przypomnienia „tydzień ciąży”; ponowienie, zmiana strefy czasowej i powrót z trybu offline nie mogą przywrócić komunikatu o ciąży. Po zmianie stanu powiadomienia z serwera, jeśli kiedykolwiek będą użyte, mają neutralny payload bez treści zdrowotnej i nie ujawniają stanu na ekranie blokady. Użytkownik może później samodzielnie rozpocząć nową ciążę. Brak wymuszonego pytania o szczegóły straty. |
| RQ-02 | Płodność mężczyzny / partnera | **P2 — treści po przeglądzie** | Dostępna jest ścieżka edukacyjna, która uwzględnia czynniki po stronie partnera bez obwiniania i bez założenia, że para ma określoną strukturę. Informacje o badaniu nasienia i dalszych krokach wymagają źródeł oraz recenzji klinicznej. Brak interpretacji wyniku, diagnozy i obietnic typu „tanie/szybkie” bez udokumentowanego źródła. |
| RQ-03 | Karmienie butelką jako równorzędna ścieżka | **P1 — podstawowy zakres treści** | Karmienie mlekiem modyfikowanym, odciągniętym i mieszane nie są ukryte ani przedstawiane jako moralnie gorsze. Nawigacja, ton i jakość treści są porównywalne ze ścieżką karmienia piersią. Tekst nie zawstydza ani nie zakłada, że użytkownik musi uzasadniać wybór. Indywidualne problemy z karmieniem są kierowane do właściwego specjalisty, nie diagnozowane przez aplikację. |
| RQ-04 | Wiek korygowany wcześniaków | **P1 — po zatwierdzeniu reguły klinicznej** | Jeśli użytkownik poda potrzebne dane, aplikacja pokazuje osobno wiek kalendarzowy i korygowany oraz objaśnia, co oznacza korekta. Wzór, granice stosowania i moment zakończenia korekty muszą być zatwierdzone klinicznie przed implementacją. Brak danych nie blokuje korzystania z aplikacji. Korekta nie jest oceną rozwoju, diagnozą ani prognozą. Testy obejmują granice i brakujące dane. |
| RQ-05 | Tryb dyskretny i prywatność | **P0 — bezpieczeństwo** | Użytkownik może wyłączyć treść powiadomień, włączyć neutralne nazwy/komunikaty i szybko wstrzymać przypomnienia. PIN/biometria oraz zachowanie po zablokowaniu ekranu są projektowane per platforma. Neutralna ikona jest zależna od możliwości systemu i nie może być obiecywana dla wszystkich urządzeń. Przed wdrożeniem obowiązkowy threat model obejmuje ekran blokady, historię powiadomień, przełącznik aplikacji, kopie zapasowe, udostępnione urządzenie i scenariusz przemocy domowej. Brak treści ciąży/straty w analityce i logach. Nie używać określenia „ukryta aplikacja” jako gwarancji bezpieczeństwa. |
| RQ-06 | Depresja poporodowa ojca/partnera i wypalenie rodzicielskie | **P2 — treści po przeglądzie** | Treści obejmują dobrostan różnych rodziców i opiekunów, bez założenia płci lub rozpoznania. W pierwszym zakresie są to informacje ogólne i wskazanie możliwości uzyskania pomocy; brak samodzielnego diagnozowania lub punktacji przesiewowej. Kryzysowe komunikaty i ścieżki pomocy wymagają osobnego, lokalnego przeglądu klinicznego i bezpieczeństwa. |
| RQ-07 | „Zmieniło się od ostatniego dziecka” | **P1 — personalizacja bez presji** | Użytkownik może oznaczyć znane mu tematy jako „pokaż tylko zmiany” i dobrowolnie podać kontekst poprzedniego dziecka. Widok wskazuje datę/wersję porównywanych treści. Nie zakłada, że użytkownik ma wcześniejsze dziecko, ani nie ujawnia tej informacji w powiadomieniach. Kluczowe ostrzeżenia i zmiany bezpieczeństwa nie mogą zostać ukryte przez skróty. |
| RQ-08 | Antykoncepcja po porodzie i powrót płodności | **P2 — tylko ogólna edukacja; MDR gate** | Może powstać neutralny materiał edukacyjny oparty na zatwierdzonych, aktualnych źródłach. Bez wyliczania indywidualnej daty powrotu płodności, doboru metody, oceny przeciwwskazań czy rekomendacji antykoncepcyjnej. Każda zmiana w kierunku personalizacji wymaga ponownego przeglądu zamierzonego przeznaczenia i MDR przed kodowaniem. |
| RQ-09 | Formalności w Polsce jako wersjonowana konfiguracja | **P2 — dane utrzymywane, nie zaszyte w logice** | Informacje o urlopach, świadczeniach (np. 800+/Aktywny Rodzic) i formalnościach PESEL są rekordami konfiguracyjnymi z jurysdykcją, oficjalnym źródłem, datą sprawdzenia, okresem obowiązywania, wersją i osobą recenzującą. Nie wpisuje się kwot ani progów na sztywno w kod. Nieaktualny rekord jest oznaczany jako wymagający weryfikacji, a nie prezentowany jako bieżąca porada. Pakiet offline pokazuje datę aktualizacji i wersję. |
| RQ-10 | Udokumentowana bramka MDR | **P0 — przed kodowaniem funkcji granicznych** | Powstaje zapis zamierzonego przeznaczenia, grupy użytkowników, funkcji, rodzaju wyjścia, komunikatów marketingowych i tego, czy aplikacja ma wpływać na decyzje zdrowotne. Rejestruje się w nim wynik przeglądu, uzasadnienie, autora/recenzenta i datę. Do czasu udokumentowanej i formalnie zatwierdzonej oceny nie koduje się obliczeń płodności/antykoncepcji, indywidualnej interpretacji objawów ani alertów mogących wpływać na decyzje medyczne. Ten dokument PRD nie wydaje opinii prawnej ani nie przesądza, że aplikacja jest lub nie jest wyrobem medycznym. |

## 4. Kandydaci do backlogu — dodatkowe pomysły

| ID | Pomysł | Warunek wejścia do realizacji |
|---|---|---|
| BQ-01 | Eksport PDF na wizytę | Użytkownik wybiera, co eksportować; podgląd przed udostępnieniem; generowanie lokalne; dane osobiste tylko po wyraźnym wyborze; bez kopiowania długich fragmentów książek. Ustalić, czy eksport jest notatką użytkownika, czy materiałem medycznym. |
| BQ-02 | Pierwsza pomoc / RKO niemowlęcia | Osobny pakiet wysokiego ryzyka: aktualne wytyczne, formalna recenzja pediatryczna i bezpieczeństwa, test dostępu offline oraz kontrola wersji. Treści nie mogą być generowane ani modyfikowane przez RAG; projekt nie może opóźniać kontaktu z lokalnymi służbami ratunkowymi. |
| BQ-03 | Pełna obsługa offline | Zasada offline-first jest już kierunkiem architektury, ale klient mobilny i zarządzanie aktualizacjami nie są wdrożone. Przed wydaniem sprawdzić dostępność treści bez sieci, wersję/aktualność pakietu, bezpieczne aktualizacje i zachowanie przy braku zasięgu. |
| BQ-04 | Ściąga porodowa dla osoby wspierającej | Krótkie, konfigurowalne i dobrowolnie udostępniane wskazówki organizacyjne; neutralny język, bez założenia płci/relacji; widoczna data wersji; bez zaleceń klinicznych poza zatwierdzonym zakresem. |

## 5. Roadmapa proponowana

### Etap 0 — bramki przed funkcjami mobilnymi

1. Zatwierdzić zamierzone przeznaczenie i zakres edukacyjny; wykonać udokumentowany przegląd MDR. **Status MDR pozostaje otwarty.**
2. Wykonać analizę prywatności i zagrożeń dla trybu straty oraz dyskretnego; określić minimalne dane, lokalne szyfrowanie, retencję, backupy i zasady powiadomień.
3. Ustalić źródła treści, role klinicznych recenzentów, daty przeglądu i procedurę aktualizacji/wycofania treści.
4. Potwierdzić, że podane odsetki są hipotezami do sprawdzenia, nie faktami do copy, rozmiaru rynku ani obietnic produktu.

### Etap 1 — bezpieczeństwo i podstawowe ścieżki

- Model stanów użytkownika z kontrolowanym zakończeniem/wstrzymaniem ciąży i trybem po stracie.
- Bezpieczne powiadomienia oraz tryb dyskretny; testy lock-screen, kolejki i wznowienia.
- Offline jako wymóg architektoniczny klienta; nie uzależniać podstawowej treści od zasięgu.
- Równorzędna ścieżka karmienia butelką.

### Etap 2 — adaptacja do sytuacji rodziny

- Wiek korygowany, dopiero po zatwierdzeniu formuły i granic.
- Skróty dla kolejnego dziecka, z możliwością przywrócenia pominiętej treści.
- Materiały o płodności partnera, zdrowiu psychicznym rodziców i okresie poporodowym po weryfikacji źródeł i recenzji.
- Konfiguracja polskich formalności z procesem wygaszania nieaktualnych danych.

### Etap 3 — dodatki i ponowna ocena ryzyka

- PDF na wizytę i ściąga dla osoby wspierającej.
- RKO/ pierwsza pomoc wyłącznie po osobnym zatwierdzeniu klinicznym i testach offline.
- Każde wejście w personalizowane obliczenia płodności, antykoncepcji lub interpretację objawów wraca do Etapu 0 i MDR gate.

## 6. Dowody i jakość treści

Wskazane w rozmowie wartości (około połowy czynników niepłodności po stronie mężczyzny, około 7% wcześniactwa, około 10% depresji poporodowej ojców) są **niezweryfikowanymi twierdzeniami wejściowymi**. Przed użyciem w interfejsie, materiałach marketingowych lub priorytetyzacji wymagają źródeł, definicji populacji, daty i recenzji klinicznej. Nie są dowodami ani kryterium akceptacji.

Każda karta zdrowotna powinna mieć zatwierdzone źródła, datę ostatniej recenzji, zakres populacji i właściciela aktualizacji. W przypadku formalności prawnych dodatkowo: oficjalny URL, daty obowiązywania i status ważności. Treści bezpieczeństwa i RKO wymagają osobnej ścieżki recenzji; test syntetyczny lub techniczne `pass` nie zastępuje recenzji klinicznej.

## 7. Kryteria gotowości wydania

Wydanie nie jest gotowe, dopóki:

- nie ma podpisanego zakresu produktu i wyniku przeglądu regulacyjnego dla zamierzonego przeznaczenia;
- testy potwierdzają, że po zakończeniu/wstrzymaniu ciąży nie pojawią się komunikaty o tygodniu ciąży — również z kolejki, po retry, restarcie, zmianie strefy czasowej i wznowieniu po offline;
- żaden ekran blokady, log, analityka ani eksport nie ujawnia wrażliwego statusu bez świadomego działania użytkownika;
- wszystkie twierdzenia zdrowotne i formalności mają źródło, wersję oraz recenzję odpowiedniej osoby;
- wiek korygowany i wszystkie obliczenia są sprawdzone na przypadkach brzegowych przez recenzenta merytorycznego;
- ścieżki karmienia są równorzędne językowo i nawigacyjnie;
- treści awaryjne, jeśli zostaną zatwierdzone, działają bez sieci i przeszły osobny przegląd;
- zachowanie danych osobowych, PIN-u, usuwania danych, backupu i odzyskiwania jest opisane dla każdej wspieranej platformy.

## 8. Otwarte decyzje przed implementacją

1. Kto zatwierdza klinicznie treści i regułę wieku korygowanego?
2. Jakie platformy mobilne, model przechowywania danych i dostawca powiadomień są planowane?
3. Czy użytkownik ma mieć profil wielokrotnego użytku, czy dane mają pozostać wyłącznie lokalne i możliwe do usunięcia bez konta?
4. Jak często weryfikować polskie formalności i kto odpowiada za wycofanie starego pakietu offline?
5. Jaki jest formalny wynik oceny MDR? Do czasu tej decyzji w zakresie pozostaje wyłącznie ogólna edukacja, a kodowanie funkcji granicznych jest zablokowane.
