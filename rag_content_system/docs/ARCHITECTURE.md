# Architektura — prototyp dla Aplikacji Mobilnej o charakterze edukacyjnym w temacie ciąży

## Decyzja produktu

Runtime telefonu jest **offline-first**: wyszukuje gotowe karty w lokalnej paczce, nie generuje odpowiedzi i nie wysyła pytania ani tygodnia ciąży przez sieć. Ewentualna synchronizacja statycznych paczek jest osobnym, jeszcze niezaimplementowanym kanałem; nie przyjmuje zapytań użytkownika.

Przygotowanie treści po stronie budowania mogłoby w przyszłości korzystać z agentów AI wyłącznie po osobnej decyzji, potwierdzeniu praw do konkretnych materiałów i ocenie zasad przetwarzania. Obecny prototyp nie wywołuje AI ani nie wysyła żadnych materiałów do sieci.

Runtime FTS5 jest wyszukiwaniem leksykalnym z normalizacją i przygotowanymi wcześniej formami/synonimami. Nie jest generatywnym RAG.

## Warstwy

```text
LOKALNY BUILD / KONTROLA WŁAŚCICIELA
M1: prywatny source-store
       -> M2: lokalna ekstrakcja UTF-8 text/Markdown + PDF text-layer only (bez OCR)
       -> M3: lokalna baza claimów, evidence, wersji kart i decyzji
       -> przygotowanie/recenzje (ręcznie teraz; agenci dopiero po osobnej zgodzie)
       -> bramki + akceptacja właściciela
       -> M4: lokalna paczka SQLite FTS5, bez pochodzenia i pełnych książek
       -> M5: lokalny katalog statyczny + podpis Ed25519 + lista wycofań
       -> hosting/CDN i klient mobilny (docelowo; brak implementacji)

TELEFON — OFFLINE
pobrana paczka -> lokalny FTS5 -> 3–5 gotowych sugestii kart
```

### Magazyny

- **M1 — oryginały:** lokalny, content-addressed magazyn. `source-register` kopiuje tylko jawnie wskazany plik, zapisuje hash/wersję i deklarowany status/podstawę praw, bez nazwy/ścieżki pliku. Na POSIX nowy magazyn i pliki mają odpowiednio 0700/0600; istniejący katalog o szerszych prawach jest odrzucany, nie szyfrowany. To nie jest ocena prawna ani szyfrowanie dysku.
- **M2 — ekstrakcja:** zaimplementowana lokalna baza SQLite, osobna od M1 i M3, dla UTF-8 `text/plain`/Markdown do 20 MiB oraz PDF-ów do 100 MiB/plik (wymaga opcjonalnego dodatku `pypdf`). Baza/plik są prywatne na POSIX (0700/0600), ale nie są szyfrowane. Czyta wyłącznie zarejestrowany obiekt M1, ponownie sprawdza hash. Tekst/Markdown normalizuje zakończenia wierszy i dzieli niepuste akapity na segmenty z locatorami `line:start-end`; PDF odczytuje lokalnie istniejącą warstwę tekstową bez OCR i segmentuje strony jako `page:N`, zachowując pusty segment dla stron bez tekstu, których locator nie jest dopuszczony jako evidence. PDF-y bez odczytywalnego tekstu są odrzucane, nie podlegają OCR. Te same dane i wersja ekstraktora są obsługiwane idempotentnie. `extract purge` usuwa ekstrakcję i zachowuje tylko metadane/hash operacji; SQLite ma `secure_delete`, ale nie gwarantuje to fizycznego wymazania z nośnika, snapshotów ani kopii zapasowych. DOCX/EPUB nie są obsługiwane.
- **M3 — wiedza:** zaimplementowany lokalny rejestr SQLite, oddzielony od M1 i M4. Przechowuje niezmienne wersje claimów i kart, ich hash, wewnętrzne relacje evidence, sprzeczności i ich rozstrzygnięcia, bramki jakości, recenzje, decyzję właściciela oraz append-only zdarzenia audytowe. Wersje, evidence, recenzje, bramki i zdarzenia są chronione przed zwykłą aktualizacją/usunięciem przez triggery SQLite. Nie jest to odporny kryptograficznie rejestr — właściciel pliku bazy może go ręcznie zmienić.
- **M4 — paczka aplikacji:** tylko zatwierdzone gotowe karty i dane wyszukiwarki. Nie zawiera pełnych książek, locatorów, claim ID, danych źródeł ani identyfikatorów recenzentów. Build weryfikuje lokalny M1 dla paczek spoza demo. Jeśli M1 wskazuje `text/plain`/Markdown lub PDF, build wymaga M2 i ponownie sprawdza hash źródła, typ medium oraz każdy dokładny locator evidence; brak, purge, uszkodzenie albo niezgodność M2 blokują utworzenie pliku SQLite. `validate` może wykonać te same kontrole, gdy otrzyma ścieżki M1/M2. Syntetyczny fixture bez M1 jest wyłącznie ścieżką demonstracyjną i nie stanowi publikacji.
- **M5 — lokalne wydanie:** zaimplementowany lokalny `release keygen/create/verify/revoke`. Tworzy nowy katalog (obecnie jedna paczka M4) `catalog.json` + `revocations.json` + `packs/*.sqlite`; manifest i lista wycofań są podpisane Ed25519, a katalog wiąże identyfikator/wersję paczki z rozmiarem i SHA-256. Weryfikator wymaga niezależnie dostarczonego klucza publicznego, sprawdza key_id/podpis, daty ważności, bezpieczne ścieżki, hash/rozmiar i `PRAGMA integrity_check`. Sekwencja wycofań rośnie, a wpisów nie można tą komendą usunąć. Podpis potwierdza integralność katalogu od chwili podpisania, ale nie dowodzi M3 approval, praw do materiałów, poprawności treści ani pochodzenia builda M4. Klucz prywatny PEM jest niezaszyfrowany, lokalny, z prawami 0600 w katalogu 0700; nie jest częścią wydania. To wyłącznie prototyp zarządzania kluczem — nie implementuje dystrybucji klucza zaufanego, hostingu/CDN, klienta mobilnego, ochrony stanu przed downgrade'em ani atomowej instalacji na telefonie. Nie utworzono żadnych usług, kont ani zasobów chmurowych.

## M3: wersjonowanie i bramki

- `knowledge claim-create` tworzy nową wersję claimu w statusie `candidate`; dowody wskazują na jawnie zarejestrowaną wersję M1. Dla `text/plain`/Markdown i PDF M3 wymaga istniejącej bazy M2, sprawdza hash źródła ekstrakcji i dokładne dopasowanie locatora (`line:start-end` lub `page:N`) do segmentu niepustego tekstu. Ta kontrola wraca także przy bramce publikacji, akceptacji właściciela i eksporcie. Zmiana statusu tworzy kolejną wersję, a status i numer wersji są częścią hasha claimu. Dla formatów bez ekstraktora M2 locator nie jest automatycznie sprawdzany.
- `knowledge card-create` tworzy nową, niezmienną wersję karty. Karta jest powiązana z konkretnymi wersjami i hashami claimów oraz dziedziczy ich wewnętrzne relacje evidence. Hash karty obejmuje treść publiczną, wersję karty i evidence. Prywatny szkic M3 może mieć `risk_class: null`, gdy semantyka A/B/C nie jest jeszcze zatwierdzona; taki szkic jest blokowany przez bramkę M3, nie może dostać pozytywnej bramki jakości i nie przechodzi schematu M4.
- Bramka publikacji blokuje kartę, jeśli claim nie jest zaakceptowany, ma nowszą wersję lub nie zgadza się hash; blokują ją także otwarte/kwarantannowane sprzeczności. Po zmianie stanu sprzeczności trzeba ponowić kontrole i recenzje.
- Warunki przejścia: aktualna pozytywna bramka jakości, akceptacja ról `wiernosc` i `bezpieczenstwo` przypięta do bieżącego hasha, brak blokad i końcowa akceptacja właściciela po tych decyzjach. `owner-approve` odmawia, jeżeli warunki nie są spełnione.
- Eksport M3 zawiera wyłącznie karty dopuszczone przez bieżącą bramkę i powiązane wewnętrzne claimy/evidence do prywatnego build-spec JSON. Walidator/build usuwa dane pochodzenia i recenzentów z M4.

**Granica zaufania:** M3 zapisuje wyniki kontroli/recenzji przekazane przez operatora, lecz samo nie wykonuje kontroli jakości treści, nie wywołuje recenzentów AI i nie uwierzytelnia tożsamości. Teksty decyzji i identyfikatory aktorów są audytowymi wpisami, nie podpisem ani potwierdzeniem kwalifikacji. Nie traktuj technicznego `pass` ani syntetycznych testów jako rzeczywistej recenzji.

## Agregacja i redakcja — kierunek docelowy, poza implementacją

1. Obecny lokalny extractor obsługuje UTF-8 text/Markdown oraz lokalne PDF-y z warstwą tekstową po wymaganych potwierdzeniach praw i lokalnego przetwarzania; zapisuje locatory wierszy/stron. Nie uruchamia OCR ani AI. Parsery innych formatów i OCR wymagają osobnego zadania oraz testów jakości.
2. Przyszły agregator może zaproponować atomowe twierdzenia, rozdzielając zakresy, wydania i sprzeczności. Nie uzupełnia luk z wiedzy modelu ani spoza zaakceptowanych materiałów.
3. Autor przygotowuje parafrazowaną kartę wyłącznie na podstawie zaakceptowanych claimów, wraz z 8–30 pytaniami wzorcowymi.
4. Kontrole kodowe obejmują schemat, zakres tygodni, prawa i hashe M1, linki/hashy claimów, otwarte sprzeczności, dane źródłowe w treści oraz podstawową kontrolę podobieństwa.
5. Wymagane są osobne recenzje wierności i bezpieczeństwa do dokładnego hasha karty, potem akceptacja właściciela. Nierozstrzygnięta kwestia oznacza kwarantannę. Aktualny prototyp przechowuje te dane, ale ich nie wykonuje ani nie uwierzytelnia.

Zakres treści jest edukacyjny i niediagnostyczny. Nie obejmuje dawek ani schematów leczenia, interpretacji badań, diagnozy ani uzupełniania luk wiedzą zewnętrzną. Klasy techniczne `A/B/C` nie mają zdefiniowanej semantyki medycznej. Nie ma reguł alarmowych ani triage. Pilne reguły wymagają niezależnego opracowania i zatwierdzenia przez odpowiednią osobę; brak alarmu nie oznacza, że sytuacja jest bezpieczna.

## Kontrakt wyszukiwarki lokalnej

Wejście pozostaje na telefonie i nie jest API sieciowym:

```json
{"question":"jak przygotować pytania do wizyty","gestational_week":null}
```

Przykładowy wynik:

```json
{"status":"suggestions","items":[{"card_id":"demo-visit-prep","title":"Przykładowa lista pytań do rozmowy","topic":"organizacja rozmowy","body":"…"}],"topics":["organizacja rozmowy"],"pack":{"pack_id":"pregnancy-education-demo-pl","version":1,"release":1,"demo_only":true}}
```

Brak dopasowania:

```json
{"status":"no_match","items":[],"topics":["organizacja rozmowy"],"pack":{"pack_id":"pregnancy-education-demo-pl","version":1,"release":1,"demo_only":true}}
```

Wynik nie ma pól `answer`, `citations` ani `sources`. Interfejs powinien mówić „Te materiały mogą pomóc”, a nie „Odpowiedź na Twoje pytanie”. Wyszukiwanie może nie rozumieć negacji i nietypowych sformułowań.

## Synchronizacja — kierunek docelowy

1. Telefon pobiera statyczny katalog i sprawdza podpis, wydanie oraz datę.
2. Pobiera paczkę, sprawdza rozmiar i SHA-256.
3. Instaluje atomowo, zachowując ostatnią poprawną paczkę przy błędzie/offline.
4. Sprawdza listę wycofań.

M5 przygotowuje i lokalnie weryfikuje pliki statyczne, ale żaden hosting/CDN, transport sieciowy ani klient aplikacji nie jest zaimplementowany. Klucz publiczny weryfikatora musi być przypięty lub dostarczony niezależnym zaufanym kanałem; klucz prywatny nigdy nie powinien trafiać do aplikacji.

## Granica AI i prywatność

Brak wybranego dostawcy/modelu i brak poświadczeń. Prototyp nie wywołuje AI. Jakiekolwiek przyszłe przetwarzanie prawdziwych materiałów przez usługę AI wymaga osobnej, świadomej zgody, sprawdzenia praw dla konkretnych plików oraz decyzji o retencji i zabezpieczeniach; sama architektura nie jest zgodą. Runtime telefonu nie wysyła pytania ani tygodnia ciąży. Nie wysyłaj fragmentów lub pełnych źródeł do dostawcy ani nie wdrażaj konektora bez osobnego zatwierdzenia.
