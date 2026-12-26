# B5 — wspólna przestrzeń opieki i synchronizacja

**Status:** szkic projektu do zatwierdzenia. Wybrano Android jako pierwszy target, Firebase Auth/Firestore oraz logowanie Google; nie ma jeszcze projektu Firebase, konfiguracji ani implementacji logowania/synchronizacji.

**Data:** 2026-12-12

## Ustalenia użytkownika

- Zakres docelowy: wspólny profil rodzinny, Dziennik opieki i kalendarz rodzinny. Indywidualna rola/perspektywa, płeć, zainteresowania i ustawienia urządzenia pozostają prywatne dla danego opiekuna.
- Każdy opiekun ma osobne konto. Dołączenie do przestrzeni przez jednorazowe, wygasające zaproszenie wymaga jawnej akceptacji.
- Właściciel zarządza przestrzenią i członkostwem. Członkowie mogą odczytywać i dodawać wpisy; autorstwo jest widoczne, a autor poprawia własny wpis. Właściciel może usuwać wpisy i zarządzać przestrzenią.
- Szyfrowanie end-to-end: treść wspólnych danych nie ma być czytelna dla backendu.
- Dostęp po utracie urządzenia odzyskuje się przez osobny klucz/frazę odzyskiwania przechowywaną przez użytkownika.
- Konflikty offline zachowują wersje i wymagają jawnego rozstrzygnięcia; brak cichego „ostatni zapis wygrywa”.
- Odebranie członkostwa blokuje przyszłą synchronizację, ale nie usuwa automatycznie wpisów ani autorstwa. Kopii wcześniej pobranej przez członka nie da się zdalnie cofnąć.
- Pierwszy target implementacji: Android. Backend: Firebase Auth + Cloud Firestore. Logowanie: Google dla osobnych kont opiekunów; projekt Firebase nie został jeszcze utworzony ani skonfigurowany.

## Stan repozytorium i konsekwencje

Obecna aplikacja nie ma kont, backendu ani synchronizatora. Profil, Dziennik i wydarzenia są zapisywane lokalnie jako JSON w `SharedPreferences` (m.in. `lullabay_user_profile`, `lullabay_care_entries_v1`, `lullabay_calendar_events_v1`). Modele nie mają jeszcze identyfikatora przestrzeni, autora, rewizji ani tombstone’ów do synchronizacji.

Obecny `UserProfile` miesza kontekst ciąży/dziecka z indywidualną perspektywą i zainteresowaniami. `CareEntry` może zawierać notatki zdrowotne, ilości i pomiary; `CalendarEvent` — tytuł, miejsce, notatkę oraz ustawienie przypomnienia. Współdzielenie tych modeli wprost ujawniłoby każdemu członkowi znacznie więcej niż informację „kto ostatnio karmił”. Wymagany jest rozdział profilu rodzinnego od profilu indywidualnego oraz jawny podgląd danych przed pierwszym wysłaniem.

## Proponowany model domeny

1. **Konto opiekuna** — indywidualna tożsamość i własny, prywatny profil personalizacyjny. Płeć/perspektywa, rola, zainteresowania, motyw, tryb nocny, preferencje powiadomień i widgetu pozostają lokalne/prywatne, chyba że osobna funkcja w przyszłości uzyska oddzielną zgodę.
2. **FamilySpace** — wspólna przestrzeń z właścicielem, członkami, rolą członkostwa, numerem epoki klucza i wersją schematu.
3. **FamilyProfile** — wspólny etap rodziny oraz daty/pomiary dotyczące ciąży lub dziecka; dokładne pola i zgoda na każde pole wymagają zatwierdzenia przed migracją.
4. **Wspólny Dziennik** — wszystkie jawnie wybrane kategorie wpisów. Każdy wpis zachowuje stabilne ID, autora, czas utworzenia, czas zdarzenia, rewizję bazową, rewizje, identyfikator operacji i stan usunięcia. Wpisy historyczne bez autora pozostają oznaczone jako „autor nieznany”; importujący nie zostaje przypisany jako autor zdarzenia.
5. **Kalendarz rodzinny** — wydarzenia po jawnym wyborze. Przypomnienia systemowe i ich harmonogramy pozostają lokalne dla każdego urządzenia; treść wydarzenia (w tym lokalizacja/notatka) jest szyfrowana jak pozostałe dane.
6. **Dyżur / kto wstaje** — osobny, ręcznie ustawiany okres dyżuru z przypisanym członkiem i strefą czasową. Nie wyciągać wniosków z braku wpisów, pory karmienia ani aktywności aplikacji.

## Proponowany przepływ konta i zaproszenia

- Rejestracja tworzy osobne konto i klucz użytkownika na urządzeniu. Uwierzytelnianie konta jest odrębne od kluczy szyfrujących.
- Właściciel generuje losowy, jednorazowy token zaproszenia z krótkim terminem ważności. Link nie zawiera klucza przestrzeni ani danych rodziny; jest tylko uchwytem do zaproszenia i może zostać unieważniony.
- Zaproszona osoba loguje się na własne konto, widzi zakres danych i akceptuje zaproszenie. Przestrzeń nie jest udostępniana, dopóki właściciel i zaproszona osoba nie zakończą jawnego potwierdzenia.
- Przed wysłaniem klucza właściciel weryfikuje klucz publiczny zaproszonej osoby (np. przez krótki kod/QR potwierdzony poza samym backendem). Sam backend nie może móc podmienić klucza i po cichu dołączyć podszywającego się członka.
- Backend otrzymuje wyłącznie niezbędne dane konta/członkostwa i nieprzezroczyste szyfrogramy. Nie wysyłać treści wpisów w push-notyfikacjach, logach, crash-reportach ani analityce. Dokładny zakres widocznych metadanych (np. rozmiar i czas synchronizacji) wymaga threat modelu.

## Konsekwencje wyboru Firebase

- Firebase Auth i Cloud Firestore są wybranym kierunkiem, nie gotową konfiguracją. Repozytorium nie zawiera jeszcze `firebase_options.dart`, `google-services.json`, projektu ani danych logowania; nie wolno ich tworzyć przez zgadywanie.
- Zaproszenie do przestrzeni i link logowania Firebase to dwa różne, jednorazowe przepływy. Link logowania potwierdza konto; token zaproszenia dodaje członkostwo. Żaden link nie przenosi klucza rodzinnego.
- Mobilny klient Firestore przechowuje lokalny cache i synchronizuje oczekujące zmiany po odzyskaniu sieci. Dokumentacja opisuje semantykę „last write wins” dla wielu zmian jednego dokumentu. Aby spełnić wybrane ręczne rozstrzyganie, nie wolno aktualizować tego samego dokumentu wpisu w miejscu: każda rewizja/operacja otrzymuje własny niezmienny dokument ID, a klient wykrywa rozgałęzienia `baseRevision` i pokazuje konflikt.
- Cache Firestore ma zawierać tylko szyfrogramy danych rodziny. Informacje niezbędne dla reguł dostępu (UID członka, członkostwo/rola, autor operacji, epoch klucza, identyfikator rewizji i ewentualny czas serwera) mogą pozostać widocznymi metadanymi; ich minimalny zakres musi być jawnie zaakceptowany.
- Reguły Firestore muszą egzekwować członkostwo i role po stronie serwera; nie wystarczy ukrycie ekranu w Flutterze. Treść pozostaje szyfrowana po stronie klienta, a reguły mogą sprawdzać tylko jawne metadane. Operacje oczekujące na potwierdzenie serwera nie powinny być prezentowane jako już udostępnione drugiej osobie.
- Firebase App Check można dodać jako dodatkową ochronę zasobów przed nadużyciami; nie zastępuje Firebase Auth, reguł Firestore ani szyfrowania E2EE.

## Proponowane szyfrowanie i klucze

To jest wymaganie architektoniczne, nie specyfikacja kryptograficzna. Nie implementować własnych algorytmów ani protokołu bez przeglądu bezpieczeństwa.

- Generować losowy klucz danych przestrzeni po stronie zaufanego klienta; używać go wyłącznie przez sprawdzoną bibliotekę do szyfrowania uwierzytelnionego. Backend nie otrzymuje klucza w plaintext.
- Opakować klucz przestrzeni oddzielnie dla każdego członka/urządzenia oraz dla osobnego klucza odzyskiwania. Każda zmiana członkostwa tworzy nową epokę klucza.
- Klucze urządzeń przechowywać w systemowym bezpiecznym magazynie (Android Keystore; Keychain na iOS, jeśli platforma zostanie objęta). Nie przechowywać kluczy ani fraz w `SharedPreferences`, zwykłym JSON-ie, linku zaproszenia ani logach.
- Frazę odzyskiwania generować losowo i pokazać tylko przy konfiguracji; nie traktować zwykłego hasła logowania jako klucza szyfrującego. Po utracie wszystkich urządzeń i frazy odzyskiwania zawartość E2EE jest nieodzyskiwalna — backend nie może jej zresetować.
- Dobór krzywych, KDF, formatu kopert kluczy, nonce, rotacji i bibliotek zostaje otwarty do przeglądu. Nie utrwalać algorytmów w modelu domenowym.

## Synchronizacja offline i konflikt

- Operacje mają stabilne, losowe ID i idempotentny identyfikator urządzenie/licznik; ponowne wysłanie tej samej operacji nie tworzy duplikatu.
- Edycja zapisuje `baseRevision`. Jeśli backend otrzyma dwie niezgodne rewizje odłączone offline, zachowuje obie i oznacza konflikt; UI pokazuje różnice, pozwala wybrać lub ręcznie połączyć treść i zapisuje wynik jako nową rewizję.
- Usunięcia są tombstone’ami synchronizowanymi do wszystkich urządzeń, aby późniejszy upload starej kopii nie odtworzył wpisu. Zachować audytowalną historię rewizji i jawne reguły retencji.
- Czas zdarzenia (np. karmienia) pozostaje oddzielony od czasu utworzenia/synchronizacji. Kolejność serwera nie może zmieniać czasu wprowadzonego przez opiekuna.

## Migracja danych i widoczność

- Utworzenie przestrzeni nie uruchamia automatycznego uploadu. Właściciel wybiera kategorie i zakres dat, widzi podgląd pól i akceptuje wysłanie; lokalna kopia zostaje zachowana.
- Dane sprzed synchronizacji nie mają wiarygodnego autora. Import zachowuje autora jako nieznanego i zapisuje osobno, kto wykonał import.
- Każda osoba widzi wspólny profil, Dziennik, wydarzenia i dyżury po akceptacji; indywidualne ustawienia i profil personalizacyjny nie są kopiowane.
- Export odszyfrowuje dane lokalnie dopiero po jawnej akcji, pokazuje podgląd i umożliwia selekcję. Usunięcie przestrzeni wymaga potwierdzenia, unieważnienia członkostwa i kluczy oraz stanu usunięcia widocznego dla członków.

## Odebranie dostępu, rozstanie i utrata urządzenia

- Odebranie członkostwa blokuje dalsze odświeżenia i wymaga rotacji klucza dla pozostających członków. Wpisy i autorstwo pozostają w historii, zgodnie z wybranym wariantem.
- Re-encryption/rotacja nie może usunąć wiedzy, kluczy ani plaintextu już zapisanych przez dawną osobę na jej urządzeniu; tę granicę należy pokazać przed zaproszeniem.
- Właściciel może przekazać własność innemu aktywnemu członkowi. Przed usunięciem własnego konta albo rozwiązaniem przestrzeni pokazujemy eksport i skutki dla innych członków; szczegółowy przepływ czeka na zatwierdzenie.
- Utrata telefonu wymaga ponownego logowania i frazy odzyskiwania albo zatwierdzenia już zaufanym urządzeniem. Utrata wszystkich urządzeń i frazy oznacza brak odzyskiwania treści.

## Bramki przed implementacją

1. Zatwierdzić konkretne pola FamilyProfile i zakres wspólnych danych (w szczególności zdrowotne notatki/pomiary oraz lokalizacje w kalendarzu) oraz zakres podglądu/importu.
2. Utworzyć/wybrać projekt Firebase i zarejestrować Android app. Google Sign-In wymaga włączenia providera i fingerprintów SHA-1; link zaproszenia do FamilySpace pozostaje osobnym tokenem. W repozytorium nie ma jeszcze plików konfiguracji Firebase.
3. Android jest wybranym pierwszym targetem; repozytorium nie zawiera iOS, więc w tym etapie nie obiecywać obsługi iOS.
4. Przejrzeć threat model i protokół zaproszenia/rotacji/recovery przed przenoszeniem jakichkolwiek danych. Wykonać testy migracji, offline, konfliktów, odwołania dostępu, export/delete i utraty klucza.
5. Nie dodawać domyślnej synchronizacji. Osobne konta i przestrzeń rodzinna pozostają opcjonalne; użytkownik może dalej używać aplikacji wyłącznie lokalnie.

## Źródła do przeglądu

- [OWASP MASTG — Cryptographic Key Storage](https://mas.owasp.org/MASTG/knowledge/android/MASVS-STORAGE/MASTG-KNOW-0047/): rekomendacje dotyczące przechowywania i opakowywania kluczy na Androidzie.
- [Android Developers — Android Keystore system](https://developer.android.com/privacy-and-security/keystore): nieeksportowalny materiał klucza, opcjonalne powiązanie z TEE/StrongBox i ograniczenia użycia.
- [Firebase — Access data offline](https://firebase.google.com/docs/firestore/manage-data/enable-offline): cache offline i synchronizacja zapisów Firestore.
- [Firebase — Security Rules and Firebase Authentication](https://firebase.google.com/docs/rules/rules-and-auth): serwerowa kontrola dostępu oparta o uwierzytelnione UID.
- [Firebase — Flutter setup](https://firebase.google.com/docs/flutter/setup): konfiguracja projektu przez FlutterFire CLI i wygenerowanie opcji aplikacji.
- [Firebase — Federated identity and social sign-in](https://firebase.google.com/docs/auth/flutter/federated-auth): Google Sign-In dla Fluttera; wymaga włączenia providera i Android SHA-1.
- [Firebase — App Check for Flutter](https://firebase.google.com/docs/app-check/flutter/default-providers): dodatkowa kontrola antyabuse, nie zamiennik Auth/Rules.
- [Apple Developer — Storing CryptoKit Keys in the Keychain](https://developer.apple.com/documentation/cryptokit/storing-cryptokit-keys-in-the-keychain): natywne sposoby przechowywania kluczy CryptoKit w Keychain, jeśli B5 ma obsługiwać iOS.
