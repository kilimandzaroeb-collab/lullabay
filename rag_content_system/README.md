# System wiedzy dla Aplikacji Mobilnej o charakterze edukacyjnym w temacie ciąży

Niezależny komponent do przygotowywania i lokalnego wyszukiwania gotowych kart. Nie zależy od repozytorium ani kodu aplikacji mobilnej.

## Przyjęty model działania

- Runtime pozostaje **offline-first**: pytanie i tydzień ciąży nie opuszczają telefonu. Lokalnie wyszukiwane są gotowe karty; system nie generuje odpowiedzi ani cytowań — online ani offline.
- Oryginały źródeł, ekstrakcja, prywatna baza wiedzy i paczka aplikacji są osobnymi warstwami. Pełne książki ani wewnętrzne dane pochodzenia nie trafiają do paczki mobilnej.
- Ten prototyp nie wywołuje AI i nie wysyła materiałów do sieci. Ewentualne agentowe przygotowanie/recenzje wymagałyby osobnej decyzji i zgody, kontroli praw do materiału oraz niezależnego wdrożenia. Nie są elementem działającego M3.
- **M5 — lokalne wydanie statyczne:** prototyp może przygotować katalog z paczką M4, manifestem SHA-256/rozmiarem i podpisem Ed25519 oraz podpisaną listą wycofań. To lokalny krok offline; hosting/CDN, pobieranie przez telefon, przypięcie klucza w aplikacji i atomowa instalacja mobilna nie są wdrożone.

## Co działa w tym prototypie

- **M1 — lokalny rejestr źródeł:** kopiuje wybrany przez operatora plik do jawnie wskazanego magazynu, nadaje nazwę opartą na SHA-256, wersjonuje metadane i sprawdza hash przy odczycie. Polecenie `source-register` nie wykonuje ekstrakcji ani transmisji sieciowej. Nowy store na POSIX otrzymuje prawa 0700/0600; istniejący store z szerszymi prawami jest odrzucany, nie szyfrowany.
- **M2 — lokalna ekstrakcja tekstu:** zarejestrowane UTF-8 `text/plain`/Markdown (limit 20 MiB) oraz PDF-y (limit 100 MiB/plik) są czytane z M1 po ponownej weryfikacji hashy i zapisywane w osobnej prywatnej bazie SQLite (POSIX 0700/0600, bez szyfrowania). PDF używa wyłącznie istniejącej warstwy tekstowej przez `pypdf`, z locatorami `page:N`; OCR, AI i połączenia sieciowe nie są używane. PDF-y bez odczytywalnego tekstu są pomijane. Ekstrakcja jest idempotentna dla danej wersji parsera i ma polecenie usuwania z metadanymi audytowymi. EPUB/DOCX nie są obsługiwane.
- **M3 — lokalna baza wiedzy SQLite:** przechowuje niezmienne wersje claimów i kart, ich wewnętrzne relacje evidence, sprzeczności i rozstrzygnięcia, bramki jakości, decyzje dwóch ról recenzenckich, akceptację właściciela oraz append-only dziennik zdarzeń. Dla `text/plain`/Markdown i PDF wymaga M2 i sprawdza, czy locator wiersza albo strony istnieje w ekstrakcji — przy tworzeniu claimu, bramce publikacji i eksporcie. M3 jest oddzielone od M1, M2 i od paczki aplikacji. Na POSIX baza i jej katalog są prywatne (0600/0700).
- Każda zmiana statusu claimu tworzy nową wersję i nowy hash. Karta jest powiązana z konkretnymi wersjami claimów i dokładnym hashem karty. Nowsza wersja claimu blokuje publikację starszej karty; otwarta sprzeczność blokuje kartę. Po rozstrzygnięciu sprzeczności wymagane są świeża bramka jakości, dwie akceptacje do bieżącego hasha i końcowa akceptacja właściciela. Prywatny szkic M3 może mieć `risk_class: null`, dopóki semantyka A/B/C nie zostanie zatwierdzona; taki szkic jest zablokowany w bramce M3, nie przyjmie pozytywnej bramki jakości i nie przejdzie walidacji M4.
- CLI M3 pozwala tworzyć/listować wersje claimów, wersje kart, rejestrować bramki i recenzje, obsługiwać sprzeczności, oceniać gotowość publikacji oraz eksportować zatwierdzone treści do prywatnego specyfikatora paczki. Dla zarejestrowanych PDF-ów M3 wymaga M2 i weryfikuje dokładne `page:N` względem odczytanej warstwy tekstowej.
- Budowanie paczki M4 sprawdza schemat, statusy i hashe claimów, evidence, bramkę jakości, akceptacje i kwarantannę sprzeczności. Build poza demo wymaga lokalnego source-store i weryfikacji metadanych oraz hashy plików źródłowych. Dla M1 z `text/plain`/Markdown lub PDF M4 dodatkowo wymaga `--extraction-store` i tuż przed buildem ponownie sprawdza hash, typ medium oraz dokładny locator M2; brak, purge lub niespójność M2 blokują utworzenie paczki.
- **M5 — lokalne podpisywanie Ed25519:** `release keygen/create/verify/revoke` tworzą parę kluczy lokalnie, pakują istniejącą paczkę M4 do nowego katalogu statycznego, podpisują katalog i listę wycofań oraz weryfikują podpisy, daty, bezpieczne ścieżki, rozmiar/hash paczki i integralność SQLite. Podpis potwierdza integralność po podpisaniu — sam nie dowodzi praw do źródeł, jakości treści, recenzji człowieka ani pochodzenia builda M4. Klucz publiczny jest podawany weryfikatorowi niezależnie i nie jest automatycznie ufany tylko dlatego, że znajduje się w katalogu wydania. Funkcje M5 wymagają opcjonalnego dodatku `cryptography`.
- Paczka aplikacji SQLite/FTS5 zawiera wyłącznie gotowe karty i lokalne dane wyszukiwarki. Wyszukiwarka zwraca sugestie albo `no_match`, bez pola z generowaną odpowiedzią, źródłami, cytowaniami i danymi recenzentów.
- Dołączone przykłady i testy używają wyłącznie danych syntetycznych. Przykładowe „akceptacje” nie są prawdziwymi recenzjami.

**Ważne ograniczenie M3:** bramka jakości zapisuje przekazane jej wyniki kontroli, ale sama nie uruchamia niezależnych testów treści. CLI zapisuje decyzje i identyfikatory przekazane przez operatora; nie wywołuje recenzentów AI ani nie uwierzytelnia tożsamości człowieka. Dziennik i blokady SQLite pomagają w audycie procesu, ale nie są kryptograficznie odpornym, zewnętrznym rejestrem.

## Czego prototyp jeszcze nie robi

M2 obsługuje PDF-y tylko wtedy, gdy pypdf może odczytać warstwę tekstową; nie wykonuje OCR ani AI. DOCX/EPUB nie są obsługiwane. Nie ma konektorów Drive ani generowania kart. M5 podpisuje wyłącznie lokalny katalog plików: nie ma hostingu/CDN, klienta mobilnego, przypięcia klucza w aplikacji, ochrony stanu przed downgrade'em ani atomowej instalacji na telefonie. Prototyp nie weryfikuje praw autorskich: status i podstawa praw w M1 są deklaracją operatora, nie opinią prawną. W bieżącym pilotażu użytkownik dodał i lokalnie przetworzył sześć PDF-ów z pięciu tytułów ciąża/poród w M1/M2; nie było wysyłki do sieci ani AI. Użytkownik potwierdził posiadanie praw do komercyjnego wykorzystania wszystkich dodanych książek; zapisano tę deklarację, bez niezależnej weryfikacji prawnej. Testy automatyczne nadal używają wyłącznie syntetycznych fixture'ów. Treści książek nie są zatwierdzone do aplikacji, a komponent nie jest gotowy do produkcyjnego publikowania ani użycia klinicznego. Zakres ma być edukacyjny i niediagnostyczny; wyklucza m.in. dawki i schematy leczenia, interpretację badań oraz uzupełnianie luk wiedzą spoza zaakceptowanych materiałów. Nie dostarcza triage ani reguł alarmowych; treści dotyczące sytuacji alarmowych wymagają niezależnej akceptacji właściwej osoby.

## Uruchomienie

Wymagane: Python 3.11+ z SQLite zawierającym FTS5. M1–M4 dla tekstu/Markdown nie wymagają runtime'owych zależności zewnętrznych; ekstrakcja PDF wymaga opcjonalnego dodatku `pypdf` (`python -m pip install -e '.[pdf]'`). M5 wymaga dodatku `cryptography` (`python -m pip install -e '.[signing]'`). Dodatek testowy instaluje zależności M5 i PDF potrzebne do uruchomienia pełnego zestawu testów.

```bash
cd rag_content_system
python -m venv .venv
. .venv/bin/activate             # Windows: .venv\\Scripts\\activate
python -m pip install -e '.[test]'
python -m unittest discover -s tests -v
```

Możesz sprawdzić rejestrację wyłącznie na dołączonym pliku syntetycznym. Wskaż nowy katalog magazynu **poza repozytorium**:

```bash
python -m pregnancy_content source-register examples/synthetic_source.txt \
  --store /private/path/m1-synthetic \
  --source-id synthetic-only --version 1 \
  --rights-status synthetic_test \
  --rights-basis "synthetic-fixture-only" --allow-synthetic
```

`source-register` kopiuje plik lokalnie pod nazwę opartą na hashu; samo polecenie nie wykonuje ekstrakcji, OCR ani wysyłki sieciowej. Ekstrakcja tekstu jest oddzielną, jawną operacją M2 opisaną niżej. Dla prawdziwych materiałów wymagane jest osobne sprawdzenie prawa do przetwarzania i jawne potwierdzenie operatora; same etykiety w rejestrze nie ustanawiają praw.

## Lokalne CLI M2

M2 jest osobną, prywatną bazą SQLite poza M1, M3 i repozytorium. Parser obsługuje poprawny tekst UTF-8 `text/plain`/Markdown do 20 MiB oraz PDF-y do 100 MiB/plik. Dla PDF używa `pypdf` i wyłącznie istniejącej warstwy tekstowej; skan bez tekstu kończy się błędem, bez próby OCR. Przed ekstrakcją zainstaluj dodatek `python -m pip install -e '.[pdf]'`. Dla plików innych niż `synthetic_test` wymagane jest osobne `--confirm-local-processing` oraz wcześniejsza rejestracja w M1 z potwierdzeniem praw operatora. Bieżący workspace pilota zawiera 6 lokalnie przetworzonych PDF-ów z 5 tytułów, ale same źródła, prywatne magazyny M1/M2/M3 i szczegółowy manifest nie są częścią tego komponentu ani commitu. Automatyczne testy parsera używają wyłącznie syntetycznych fixture'ów. Analiza alternatywnym PyMuPDF dla Ina May to osobny audyt strony i nie zastępuje zapisanej ekstrakcji pypdf w M2:

```bash
python -m pregnancy_content extract text \
  --db /private/path/m2/extraction.sqlite3 \
  --source-store /private/path/m1-synthetic \
  --source-id synthetic-only --version 1 --allow-synthetic

python -m pregnancy_content extract list \
  --db /private/path/m2/extraction.sqlite3 --source-store /private/path/m1-synthetic

python -m pregnancy_content extract show \
  --db /private/path/m2/extraction.sqlite3 --source-store /private/path/m1-synthetic \
  --source-id synthetic-only --version 1 --segment-index 1
```

Przykład dla PDF po jego osobnej rejestracji w M1 i potwierdzeniach operatora:

```bash
python -m pregnancy_content extract text --db /private/path/m2/extraction.sqlite3 --source-store /private/path/m1 --source-id book-01 --version 1 --confirm-local-processing
```

`extract text` zwraca tylko metadane; `extract show` wyświetla wybrany tekst lokalnie. Locator akapitu `line:1-1` albo strony PDF `page:1` można zapisać wewnętrznie jako `evidence.locator` w M3; M3 sprawdza go względem M2 i nie dopuszcza stron bez wyodrębnionego tekstu. Dla kart/claimów opartych na innych typach plików brak obsługi ekstrakcji oznacza, że locator nie jest automatycznie weryfikowany. `extract purge` usuwa tekst danego źródła z M2 i pozostawia tylko hash oraz metadane operacji. SQLite włącza `secure_delete`, ale to nie gwarantuje fizycznego wymazania z nośnika, kopii zapasowych ani snapshotów.

## Lokalne CLI M3

Baza M3 musi być w prywatnym katalogu i osobnym plikiem niż M1/M2. Konstruktor odrzuca wskazany wprost katalog source-store będący symlinkiem, zbyt szerokie uprawnienia POSIX oraz umieszczenie M3 wewnątrz M1. Wszystkie polecenia M3 wymagają `--db`, `--source-store`; dla claimów z UTF-8 text/Markdown lub PDF oraz kontroli publikacji tych kart podaj też `--extraction-store` wskazujący istniejącą bazę M2. Obsługa danych syntetycznych wymaga dodatkowo jawnego `--allow-synthetic`.

```bash
python -m pregnancy_content knowledge init \
  --db /private/path/m3/knowledge.sqlite3 \
  --source-store /private/path/m1-synthetic \
  --allow-synthetic
```

Następnie lokalny plik JSON z syntetycznym claimem (przechowuj go w prywatnym katalogu M3, nie w repozytorium):

```json
{
  "claim_id": "CLAIM-SYNTH-01",
  "statement": "Synthetic workflow fixture only; not a factual or medical claim.",
  "scope": "test-only; no pregnancy or clinical guidance",
  "evidence": [
    {
      "source_id": "synthetic-only",
      "source_version": 1,
      "locator": "line:1-1"
    }
  ],
  "actor": "synthetic-author"
}
```

```bash
python -m pregnancy_content knowledge claim-create \
  --db /private/path/m3/knowledge.sqlite3 --source-store /private/path/m1-synthetic \
  --extraction-store /private/path/m2/extraction.sqlite3 \
  --allow-synthetic --input /private/path/m3/claim.json

# Zmiana statusu tworzy kolejną wersję. W tym przykładzie v1 candidate -> v2 accepted.
python -m pregnancy_content knowledge claim-transition \
  --db /private/path/m3/knowledge.sqlite3 --source-store /private/path/m1-synthetic \
  --allow-synthetic --claim-id CLAIM-SYNTH-01 --expected-version 1 \
  --status accepted --actor synthetic-owner --reason "synthetic workflow test"

python -m pregnancy_content knowledge claim-list \
  --db /private/path/m3/knowledge.sqlite3 --source-store /private/path/m1-synthetic \
  --allow-synthetic --claim-id CLAIM-SYNTH-01
```

Pozostałe operacje to `contradiction-open`, `contradiction-get`, `contradiction-resolve`, `card-create`, `card-get`, `quality-gate`, `review`, `gate`, `owner-approve`, `events` i `export-spec`. Każde polecenie pokazuje argumenty przez `--help`. Pliki wejściowe do `card-create`, `quality-gate`, `review` i `export-spec` są lokalnymi JSON-ami o polach przekazanych do tych operacji; hash należy skopiować dokładnie z wyniku `card-create`/`card-get`. Dwie role recenzenckie to `wiernosc` i `bezpieczenstwo`. Dla kart szkicowych `risk_class: null` jest dopuszczalne tylko w M3; przed pozytywną bramką jakości trzeba przypisać A/B/C według zatwierdzonej definicji.

`export-spec` zapisuje prywatny build-spec JSON (na POSIX: katalog docelowy musi mieć prawa 0700, plik dostaje 0600). Ten plik zachowuje wewnętrzne ID i pochodzenie — nie udostępniaj go jako paczki aplikacji. Następnie można zbudować paczkę z gotowego specyfikatora:

```bash
python -m pregnancy_content build /private/path/m3/release-spec.json \
  --out /private/path/m4/content.sqlite \
  --source-store /private/path/m1-synthetic \
  --extraction-store /private/path/m2/extraction.sqlite3 \
  --allow-synthetic-demo
```

M4 ponownie sprawdza M1 i M2 na końcowej granicy builda, więc sam wcześniej wyeksportowany JSON nie wystarcza: build zablokuje brak/purge ekstrakcji, niezgodny hash lub locator spoza segmentów. `validate` dla fixture'a demo bez magazynów sprawdza strukturę; dla specyfikatora nie-demo wymaga `--source-store`, a dla tekstowych locatorów także `--extraction-store` (oraz `--allow-synthetic-demo` przy syntetycznym M1/M2). Flaga `--allow-synthetic-demo` jest wyłącznie do fixture'ów. Nie wolno traktować ich jako prawdziwych zatwierdzeń.

## Lokalne wydanie M5 (bez hostingu i sieci)

M5 składa **jedną już zbudowaną** paczkę M4 w nowy katalog statyczny. Do podpisywania wymagane jest `cryptography`; katalog wydania zawiera `catalog.json`, `revocations.json` i `packs/*.sqlite`. Podpis Ed25519 obejmuje dokument bez pola `signature`, zakodowany jako UTF-8 z kluczami obiektów posortowanymi, bez białych znaków i bez uciekania znaków ASCII. Katalog wiąże identyfikator/wersję paczki z jej rozmiarem i SHA-256. Weryfikator potrzebuje zaufanego klucza publicznego przekazanego niezależnym kanałem — nie ufa kluczowi dołączonemu do katalogu wydania.

Uruchamiaj wyłącznie na fixture'ach syntetycznych w tej pracy. Utwórz prywatny katalog klucza **poza repozytorium** (na POSIX: 0700); nie używaj klucza produkcyjnego i nigdy nie dołączaj klucza prywatnego do wydania:

```bash
python -m pip install -e '.[signing]'
mkdir -m 700 /private/path/release-keys
python -m pregnancy_content release keygen \
  --private-key /private/path/release-keys/demo-private.pem \
  --public-key /private/path/release-keys/demo-public.pem

mkdir -m 700 -p /private/path/m5
python -m pregnancy_content release create /private/path/m4/content.sqlite \
  --out /private/path/m5/release-1 \
  --private-key /private/path/release-keys/demo-private.pem \
  --allow-synthetic-demo

python -m pregnancy_content release verify /private/path/m5/release-1 \
  --public-key /private/path/release-keys/demo-public.pem

# Przykładowe wycofanie również dotyczy wyłącznie syntetycznej karty:
printf '{"items":[{"card_id":"demo-visit-prep","max_version":1}]}\n' > /private/path/revocations.json
python -m pregnancy_content release revoke /private/path/m5/release-1 \
  --private-key /private/path/release-keys/demo-private.pem \
  --items /private/path/revocations.json
```

`keygen` zapisuje **niezaszyfrowany PEM** z prawami 0600; bezpieczeństwo zależy od ochrony urządzenia i katalogu. To prototyp zarządzania kluczami, nie procedura produkcyjna. Wydanie tworzy nowy katalog atomowo i nie nadpisuje istniejącego. Wycofania aktualizuje się przez JSON, np. `{"items":[{"card_id":"demo-visit-prep","max_version":1}]}`, i polecenie `release revoke`; numer sekwencji rośnie, a raz dodanego wycofania nie można tą komendą usunąć. Nie ma tu klienta mobilnego, hostingu, transportu HTTP, ochrony trwałego stanu przed downgrade'em ani instalacji aktualizacji na telefonie.

## Wyszukiwanie i walidacja paczki

```bash
python -m pregnancy_content validate examples/demo_pack.json
python -m pregnancy_content build examples/demo_pack.json \
  --out build/demo.sqlite --allow-synthetic-demo
python -m pregnancy_content search build/demo.sqlite "jak przygotować pytania do wizyty"
```

Wynik wyszukiwania jest JSON-em z `status`, listą gotowych kart albo tematów do przeglądania oraz wersją paczki. Prototyp nie wykonuje triage ani wykrywania pilnych objawów; nie ma pola z generowaną odpowiedzią ani cytowaniami.

## Zasady przed produkcją

1. Nie dodawaj pełnych książek ani fragmentów źródeł do paczki mobilnej.
2. Nie wysyłaj prawdziwych źródeł do dostawcy AI bez osobnej, świadomej zgody, weryfikacji praw i decyzji o retencji. Runtime telefonu zawsze pozostaje bez generowania online; pytanie i tydzień ciąży nie mogą być wysyłane.
3. Przed produkcją nadal potrzebne będą m.in. uwierzytelnione role, niezależne recenzje, audyt i testy regresji oraz wdrożenie zaufanego zarządzania kluczami, katalogu wersji, dystrybucji, ochrony przed downgrade'em, atomowej instalacji i procedury wycofania. Lokalny podpis Ed25519 w M5 jest prototypem, nie gotową procedurą operacyjną.
4. Reguły pilnych objawów pozostają nieaktywne. Przed użyciem wymagają niezależnego zatwierdzenia przez odpowiednią osobę.
5. Wynik walidacji AI nie jest równoważny ludzkiej recenzji medycznej. Nie nazywaj treści „zweryfikowanymi medycznie” bez właściwego zatwierdzenia.
