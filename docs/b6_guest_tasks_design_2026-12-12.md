# B6 — link do trzech zadań dla gościa

**Data:** 2026-12-12

**Stan:** funkcja odłożona. Na prośbę użytkownika (12.12.2026) usunięto z Fluttera ekrany, wejścia, trasy, model Dart oraz prototypowy Android App Link. Szkic serwerowy i niniejszy opis pozostają materiałem referencyjnym; brak aktywnej integracji i wdrożenia.

**Decyzja zakresowa (2026-12-12):** B6/Firebase jest odłożone na przyszłość. Priorytetem jest sprawdzenie obecnej aplikacji bez nowych integracji. Flutter nie zawiera już ekranów ani tras B6; szkic backendu i dokumentacja pozostają materiałem referencyjnym. Nie konfigurować projektu Firebase, nie łączyć Fluttera z Functions i nie wdrażać funkcji, dopóki zakres nie zostanie osobno wznowiony.

**Powiązane wymaganie:** `docs/roadmap_dodatkowe_wymagania_2026-12-12.md`, B6.

## Uzgodniony przepływ

- Odbiorca korzysta z aplikacji Android; nie musi tworzyć konta, ale musi mieć aplikację. Nie projektujemy widoku WWW.
- Właściciel przygotowuje **dokładnie trzy** zadania. Może wybrać neutralne, edytowalne propozycje albo wpisać własny tekst; przed wysłaniem ogląda zakres i podgląd.
- Gość widzi tylko te zadania. Dla każdego może ustawić status „do zrobienia”, „zrobione” lub „pominięte” i dodać krótką notatkę (maks. 240 znaków). Nie ma dostępu do profilu, kalendarza ani Dziennika zdrowia.
- Link można zrealizować raz, w ciągu **24 godzin od utworzenia**. Po realizacji wejście z linku zostaje zużyte, a sesja gościa wygasa **24 godziny od pierwszego poprawnego otwarcia**.
- Właściciel dostaje osobny, ośmiocyfrowy kod i przekazuje go innym kanałem niż link. Po pięciu błędnych próbach zaproszenie zostaje zablokowane; trzeba wystawić nowe. Posiadacz samego linku może więc zużyć te próby i spowodować blokadę; nowy link rozwiązuje taki przypadek.
- Właściciel może odwołać zaproszenie w dowolnym momencie. Sprawdzenie statusu, realizacja, zapis odpowiedzi i odwołanie są po stronie serwera.
- Bez weryfikacji tożsamości: osoba, która jako pierwsza zdobędzie link **i osobny kod**, może odebrać zaproszenie. Kod trzeba przekazać innym kanałem; po pierwszym poprawnym użyciu link nie działa ponownie. Jeśli link trafi do niewłaściwej osoby przed realizacją, właściciel może odwołać zaproszenie. B6 nie potwierdza, czy odbiorca jest partnerem, babcią ani inną konkretną osobą.

## Granice danych i zagrożenia

- Aplikacja nie pobiera ani automatycznie nie dołącza żadnych pól z profilu, kalendarza czy Dziennika. Do serwera trafiają wyłącznie trzy jawnie wpisane/wybrane tytuły, statusy, krótkie notatki i techniczne znaczniki czasu.
- Tytuły zadań i notatki są w tym wycinku przechowywane jako tekst w Firestore. **To nie jest E2EE:** właściciele projektu Firebase z odpowiednimi uprawnieniami administracyjnymi mogą uzyskać do nich dostęp. Użytkownik zaakceptował tę granicę wyłącznie dla neutralnych zadań/notatek bez danych medycznych ani szczegółów profilu; jeśli zakres się zmieni, przed udostępnianiem trzeba wrócić do projektu szyfrowania po stronie klienta. UI ostrzega, by nie wpisywać danych medycznych ani szczegółów profilu.
- Klient przesyła token i sekrety w treści żądania HTTPS callable; funkcja nie loguje payloadów. W Firestore przechowywane są wyłącznie skróty SHA-256 tokenu linku, klucza właściciela i sesji gościa. Kod jest przechowywany jako HMAC z tajnym `B6_CODE_PEPPER`; kod ani klucze właściciela/gościa nie są zapisywane jawnie w Firestore. Wartość peppera nie trafia do repozytorium.
- B6 nie wymaga logowania właściciela ani gościa. Klient ma generować losowy 32-bajtowy klucz właściciela i sesji oraz przechowywać je w Android Keystore-backed secure storage. Utrata danych aplikacji/klucza właściciela oznacza, że nie da się odzyskać dostępu do podglądu ani ręcznie odwołać zaproszenia; serwer nadal odrzuca je po terminie.
- Callable Cloud Functions wymagają App Check. App Check ogranicza wywołania do aplikacji, ale nie zastępuje sekretu właściciela, kodu, walidacji danych ani reguł Firestore.
- Reguły Firestore zabraniają bezpośredniego odczytu i zapisu dokumentów B6 z klienta; operacje wykonuje Admin SDK funkcji.
- Serwer odrzuca odczyt i zapis dokładnie po terminie albo po odwołaniu. TTL Firestore służy do późniejszego usunięcia dokumentu, ale samo fizyczne usunięcie TTL nie jest natychmiastowe i może nastąpić do 24 godzin po terminie; nie należy utożsamiać TTL z kontrolą dostępu.

## Link w Androidzie

Brak wybranej domeny produkcyjnej i docelowego identyfikatora aplikacji. W repo dodano wyłącznie prototypowy schemat:

`lullabay://invite/b6/guest?token=<losowy-token>`

Niestandardowy schemat może zostać przejęty przez inną aplikację i nie jest zweryfikowanym Android App Linkiem. Ośmiocyfrowy kod przekazywany osobnym kanałem ogranicza skutki przechwycenia samego linku, ale nie zastępuje domeny. **Nie używać tego schematu jako publicznego linku produkcyjnego.**

Przed wydaniem trzeba wybrać domenę HTTPS, skonfigurować zweryfikowany Android App Link i opublikować plik Digital Asset Links dla docelowego `applicationId` oraz certyfikatu podpisującego release. Jeżeli aplikacja nie jest zainstalowana, obecny zakres nie przewiduje awaryjnej strony WWW.

## Model serwera

- `b6TaskOwners/{sha256(ownerSecret)}` — wskaźnik na jedno bieżące zaproszenie właściciela; nie zawiera profilu.
- `b6TaskInvites/{sha256(inviteToken)}` — trzy zadania, stany odpowiedzi, HMAC kodu, skróty sekretów, stan, terminy `redeemBy` / `sessionExpiresAt` / `expireAt`.
- Wywołania: `createB6TaskInvite`, `claimB6TaskInvite`, `getB6GuestTasks`, `updateB6GuestTask`, `getB6OwnerInvite`, `revokeB6OwnerInvite`.
- Powtórzenie żądania utworzenia/realizacji z tym samym sekretem jest idempotentne, aby utrata odpowiedzi sieciowej nie tworzyła drugiego zaproszenia ani nie zużywała go dla nowej sesji.
- Firestore TTL należy włączyć dla collection groups `b6TaskInvites` i `b6TaskOwners`, na polu `expireAt`. Odczyt gościa i tak sprawdza termin po stronie funkcji; dokument klucza właściciela wygasa z końcem bieżącego zaproszenia/sesji.

## Co znajduje się w repo teraz

- `functions/index.js` — callable Functions v2 z App Check, atomową realizacją, limitem prób, walidacją, odwołaniem i ograniczeniem dostępu do trzech zadań.
- `functions/src/b6_domain.js` oraz `functions/test/b6_domain.test.js` — walidacja/normalizacja i testy logiki niezależnej od Firebase.
- `firebase.json`, `firestore.rules`, `functions/package.json` — szkielet do uruchomienia po wybraniu projektu Firebase; nie zawiera identyfikatora projektu ani sekretów.
- Z wcześniejszego prototypu Flutter usunięto ekran przygotowania zadań, ekran gościa, wpis w Profilu, trasy `/b6/share` i `/b6/guest`, model Dart oraz filtr intentu Androida. Flutter nie wywołuje funkcji Firebase.
- Nie utworzono `google-services.json`, `firebase_options.dart`, konfiguracji App Check, domeny ani sekretu `B6_CODE_PEPPER`. Funkcje nie są wdrożone.

## Warunki ewentualnego wznowienia (nie są zadaniami bieżącego etapu)

1. Użytkownik wcześniej zaakceptował plan Firebase Blaze jako możliwą bramkę przyszłego wdrożenia. Decyzja zakresowa z 2026-12-12 odkłada integrację; obecnie nie tworzyć projektu ani nie włączać rozliczeń. Jeśli funkcja zostanie kiedyś wznowiona, przed aktywacją sprawdzić bieżące ceny i ustawić alert budżetowy; Blaze jest pay-as-you-go, a limity bezpłatne nie są limitem wydatków.
2. Utworzyć/wybrać projekt Firebase i bazę Firestore w regionie UE; sprawdzić zgodność regionu bazy z `europe-central2` użytym przez Functions przed pierwszym wdrożeniem.
3. Ustawić `B6_CODE_PEPPER` jako sekret Cloud Functions, używając losowej wartości o długości co najmniej 32 bajtów; nie zapisywać jej w repozytorium, pliku aplikacji ani w parametrach `--dart-define`.
4. Włączyć i skonfigurować App Check dla Androida (Play Integrity; podczas lokalnych testów bezpieczny debug token). Nie obniżać `enforceAppCheck` w produkcji.
5. Włączyć TTL na polu `expireAt` dla collection groups `b6TaskInvites` i `b6TaskOwners`; pamiętać, że usuwanie jest asynchroniczne.
6. Dopiero po dostarczeniu konfiguracji Firebase włączyć bootstrap Flutter, dodać klienta Functions/App Check i secure storage, a następnie połączyć UI z API. Nie dodawać rzeczywistych sekretów do repozytorium.
7. Wybrać domenę HTTPS, docelowy application ID i certyfikat release; zastąpić prototypowy schemat zweryfikowanym Android App Linkiem.
8. Przetestować w emulatorach Firebase: poprawny i błędny kod, pięć prób, równoczesne realizacje, ponowienie żądania, wygaśnięcie linku i sesji, zapis notatki/statusu, odwołanie oraz brak możliwości czytania jakiejkolwiek kolekcji B6 bez funkcji.
9. Utrzymać zaakceptowany wąski zakres: wyłącznie neutralne zadania/notatki bez danych medycznych lub profilu; przy zmianie zakresu ponownie zaprojektować E2EE. Wdrożenie serwera samo w sobie nie uruchamia udostępniania w aplikacji.

## Źródła do bramki produkcyjnej

- [Firebase — wywoływanie callable Functions i App Check](https://firebase.google.com/docs/functions/callable)
- [Firebase — FAQ i wymaganie planu Blaze dla Cloud Functions](https://firebase.google.com/docs/functions/faq-and-troubleshooting)
- [Firebase — retencja przez Firestore TTL](https://firebase.google.com/docs/firestore/ttl)
- [Android Developers — weryfikacja Android App Links](https://developer.android.com/training/app-links/verify-applinks)
- [Android Developers — konfiguracja Digital Asset Links](https://developer.android.com/training/app-links/configure-assetlinks)
