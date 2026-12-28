# Instrukcja dla agenta AI — review, poprawki i usprawnienia Lullabay

**Cel:** pracować etapami: **review → naprawa potwierdzonych problemów → refaktor i usprawnienia aplikacji, także UI/front-end → weryfikacja**. Nie skanuj bez potrzeby całego repozytorium ani nie powtarzaj kosztownych komend. Nie kończ na raporcie, jeśli zakres obejmuje kod aplikacji: po review wykonaj poprawki i bezpieczne, celowane udoskonalenia. Nie zgłaszaj spekulacji.

## 1. Najpierw ustal zakres

1. Przeczytaj [`STRESZCZENIE.md`](STRESZCZENIE.md), a następnie [`README.md`](README.md). Otwieraj dokumenty modułowe z `docs/` tylko wtedy, gdy dotyczą sprawdzanej zmiany.
2. Ustal zakres z polecenia użytkownika. Jeśli go nie podał, domyślnie recenzuj **wyłącznie bieżący diff**; nie rób pełnego audytu całego produktu. Gdy diff jest pusty albo nie da się ustalić celu, zadaj jedno krótkie pytanie o zakres.
3. Zbierz mały obraz zmian:
   ```bash
   git status --short
   git diff --stat
   git diff --name-only
   git diff --check
   ```
   Przy review nowego, nieśledzonego pliku obejrzyj tylko plik wskazany w zadaniu. Nie zakładaj, że wszystkie nieśledzone pliki należą do zmiany. Nie odczytuj ani nie modyfikuj niezwiązanych załączników, cache, `.dart-tool`, `.dartServer`, `.local`, `uploads/` czy innych wygenerowanych/dużych katalogów.
4. Dla każdej zmienionej funkcji przeczytaj diff i tylko niezbędny kontekst: wywołujące miejsce, model/repozytorium/usługę, routing oraz test bezpośrednio pokrywający zachowanie. Używaj nazw plików i ograniczonych zakresów linii; nie wypisuj ani nie wczytuj hurtowo całego `lib/`, `assets/data/` czy `docs/`.
5. Po zakończeniu diagnozy przejdź do fazy wykonawczej: napraw potwierdzone problemy, potem zrefaktoruj i usprawnij dotknięte przepływy aplikacji, w tym warstwę front-endową. Zacznij od zmienionych ekranów i ich bezpośredniego otoczenia (wspólne widgety/theme/routing); rozszerz zakres tylko, gdy użytkownik poprosił o przegląd całej aplikacji. Dla zmian wyłącznie dokumentacyjnych pomiń refaktor kodu.

## 2. Granice, których nie wolno przekraczać

- **Najpierw review, potem zmiany.** Zanim edytujesz, ustal stan początkowy, przejrzyj diff i oprzyj plan na potwierdzonych problemach. Następnie wykonaj naprawy oraz celowany refaktor/udoskonalenia opisane w tej instrukcji — nie wprowadzaj przypadkowych ani niezwiązanych zmian. Nie nadpisuj pracy użytkownika, nie kasuj nieśledzonych plików, nie stage’uj ani nie commituj. Nie instaluj/aktualizuj zależności ani nie zmieniaj lockfile bez osobnej zgody.
- **Nie wdrażaj B6/Firebase.** Współdzielenie zadań przez link i Firebase są odłożone. Nie konfiguruj Firebase, nie łącz Fluttera z `functions/`, nie wdrażaj backendu ani nie dodawaj nowych usług zewnętrznych. Zgłoś wyłącznie konkretny problem w tym obszarze, jeśli jest częścią wskazanego diffu.
- Zachowaj offline-first i lokalny model danych. Sprawdzaj, czy zmiana nie dodaje po cichu synchronizacji, telemetryki, uprawnień, wysyłki danych lub zewnętrznego endpointu.
- Aplikacja jest edukacyjna, nie diagnostyczna. Nie akceptuj twierdzeń o diagnozie, interpretacji indywidualnych objawów/wyników, triage’u ani poradzie klinicznej jako „bezpiecznych” bez właściwej, odrębnej recenzji. Nie zastępuj recenzenta klinicznego ani prawnego.
- Nie ujawniaj sekretów w raporcie. Jeśli zauważysz credential, token lub dane osobowe, wskaż plik i rodzaj ryzyka, ale nie cytuj wartości.

## 3. Co sprawdzać — w kolejności ryzyka

Skup się na błędach możliwych do wykazania w zmienionym zakresie:

1. **Prywatność i bezpieczeństwo:** niejawne udostępnienie danych, zbyt szerokie uprawnienia, wrażliwe dane w powiadomieniu/logach/eksporcie, eksport bez selekcji lub podglądu, nieoczekiwana transmisja sieciowa.
2. **Integralność danych:** utrata lub nadpisanie wpisów, wadliwa serializacja/migracja, błędne usuwanie, domyślne zaznaczenie wrażliwych rekordów, duplikaty, nieobsłużony błąd odczytu/zapisu.
3. **Poprawność przepływu:** walidacja, stany puste/błędów/ładowania, routing, cykl życia ekranu/asynchroniczność, reakcja na cofnięcie uprawnień, wznowienie aplikacji.
4. **Czas i platforma:** strefa lokalna/DST, granice daty, Androidowe uprawnienia i konfiguracja pluginów, zachowanie na platformach, które funkcja deklaruje jako obsługiwane. Nie zakładaj, że sam scaffold oznacza działający runtime.
5. **Utrzymanie i testy:** brak testu dla istotnej gałęzi nowego zachowania, zależność od stanu globalnego, duplikacja logiki lub regresja kompatybilności. Nie zgłaszaj preferencji stylistycznych jako błędów.

Sprawdzaj dokumentację jako kontekst, nie jako dowód implementacji. Roadmapa nie oznacza, że funkcja działa. Jeśli deklaracja dokumentacji i kod się różnią, wskaż konkretne miejsce oraz skutek dla użytkownika.

### Obowiązkowa faza front-endu po review

Gdy review obejmuje kod aplikacji, po naprawie potwierdzonych błędów oceń i usprawnij front-end w zmienionych przepływach oraz bezpośrednio powiązanych ekranach. Nie ograniczaj się do kosmetycznej zmiany kolorów. Sprawdź przede wszystkim:

- czytelność hierarchii treści, spójność odstępów, typografii, kolorów, przycisków i formularzy z istniejącym design systemem;
- jasność głównej akcji, nawigację, stany ładowania/puste/błędu, walidację i potwierdzenia działań destrukcyjnych;
- dostępność: kontrast, skalowanie tekstu, semantykę, etykiety kontrolek, rozmiary celów dotykowych i obsługę klawiatury tam, gdzie dotyczy;
- zachowanie na małym ekranie, przy długim tekście i w obu motywach, jeśli ekran je obsługuje.

Korzystaj z istniejących komponentów, tokenów, fontów i palety Lullabay. Wprowadzaj małe, spójne zmiany, które rozwiązują konkretny problem lub poprawiają użyteczność; nie rób masowego redesignu ani nie dodawaj biblioteki UI/usługi zewnętrznej. Nie deklaruj wizualnej weryfikacji, jeśli nie obejrzałeś działającego ekranu lub wiarygodnego podglądu. Po refaktorze sprawdź zmienione widoki, ich testy i czy nie pogorszyłeś dostępności ani istniejących przepływów.

## 4. Testy i narzędzia — minimum wystarczające

Nie uruchamiaj od razu pełnej suite. Najpierw ustal, czy zmiana jest kodowa, platformowa czy tylko dokumentacyjna. Dla samej dokumentacji wystarczą kontrola diffu i spójności linków/treści; **nie uruchamiaj Fluttera**.

Przed kosztowną komendą sprawdź narzędzia i środowisko (`command -v flutter`, `command -v dart`, `flutter --version`, a dla Androida `flutter doctor -v`). Nie uruchamiaj `flutter pub get`, `npm install` ani audytu zależności, jeśli nie są niezbędne dla zakresu i osobno zatwierdzone.

Dla zmian Dart/Flutter, jeśli SDK i zależności są już dostępne, preferuj w tej kolejności:

```bash
# tylko zmienione pliki Dart; bez modyfikowania ich
dart format --output=none --set-exit-if-changed <zmienione_pliki.dart...>

# tylko zmienione pliki i bez pełnego skanowania repo
flutter analyze <zmienione_pliki.dart...>

# najpierw bezpośrednio powiązany test, pojedynczy worker i bez pub get
flutter test --no-pub --concurrency=1 test/unit/<odpowiedni_test>_test.dart
flutter test --no-pub --concurrency=1 test/widget/<odpowiedni_test>_test.dart
```

Dla czystych testów `package:test`, które nie importują Fluttera, można uruchomić tylko właściwy plik przez `dart test --reporter expanded <ścieżka_testu>`. Uruchom drugi sąsiedni test wyłącznie wtedy, gdy zmiana ma wspólny stan lub szeroki wpływ. Pełne `flutter test`, pełne `flutter analyze` i build platformowy zostaw na prośbę użytkownika albo zmianę o odpowiednio szerokim ryzyku — i tylko gdy środowisko jest gotowe.

Po testach sprawdź `git status --short`, aby nie pomylić plików wygenerowanych z właściwą zmianą. Nie kasuj ich automatycznie.

### Jak opisywać nieudane uruchomienia

W znanym środowisku audytu pełna suite Fluttera nie miała wiarygodnego wyniku: część prób timeoutowała, a procesy Dart były zabijane przez OOM przy ok. 1,0–1,16 GiB RSS. Android SDK i kompletny Gradle wrapper/systemowy Gradle również nie były dostępne. Dlatego:

- **timeout, OOM, crash test runnera albo brak SDK ≠ błąd asercji produktu**;
- oznacz wynik jako „niezweryfikowane — przeszkoda środowiskowa” i podaj dokładną komendę oraz krótki błąd;
- jako błąd produktu klasyfikuj tylko reprodukowalną awarię lub niepowodzenie testu z rzeczywistą asercją/diagnostyką dotyczącą kodu;
- nie powtarzaj identycznej kosztownej komendy po timeoutie. Zawęź test, użyj pojedynczej współbieżności albo zakończ z jawnym ograniczeniem.

Build Androida lub test urządzeniowy wykonuj tylko wtedy, gdy zmiana dotyczy platformy i SDK/Gradle są dostępne. Brak możliwości builda raportuj jako lukę w weryfikacji, nie jako potwierdzoną wadę aplikacji.

## 5. Zasady zgłoszeń

Zgłaszaj tylko konkretne, nowe, istotne i poparte kodem problemy. Każde znalezisko musi mieć:

- poziom: **P0** (krytyczne: poważne ujawnienie/utrata danych lub blokada wydania), **P1** (poważny błąd głównego przepływu albo bezpieczeństwa), **P2** (ograniczony, lecz rzeczywisty błąd), **P3** (drobna wada; podaj tylko jeśli użytkownik prosi o pełny audyt);
- lokalizację `ścieżka:linia` możliwie na zmienionym fragmencie;
- scenariusz odtworzenia lub konkretny łańcuch przyczynowy;
- wpływ na użytkownika i minimalny kierunek naprawy.

Nie zgłaszaj: hipotez bez dowodu, duplikatów tego samego źródła, ogólnych uwag typu „warto dodać testy”, kwestii poza zakresem ani rzeczy już jawnie opisanych jako ograniczenie — chyba że zmiana pogarsza sytuację. Brak testu sam w sobie nie dowodzi błędu; wskaż lukę w weryfikacji osobno.

## 6. Format końcowego raportu

Odpowiedz po polsku i krótko, bez relacji z każdego kroku. Domyślnie zmieść się w kilkuset słowach; pokaż maksymalnie 10 najważniejszych, niepowtarzających się znalezisk. Raportuj nie tylko diagnozę, ale też faktycznie wykonane poprawki i udoskonalenia.

```text
## Zakres
<pliki/funkcje sprawdzone; ewentualne wyłączenia>

## Znaleziska z review
- [P1] <krótki tytuł> — `ścieżka:linia` — NAPRAWIONE / OTWARTE
  <dowód/scenariusz i skutek>

## Poprawki, refaktor i front-end
- <najważniejsze zmiany; wskaż ekran/moduł i efekt dla użytkownika>

## Weryfikacja
- `<komenda>` — PASS / FAIL / NIEURUCHOMIONE (krótki powód)

## Pozostałe ograniczenia
<tylko istotne luki środowiskowe lub platformowe>
```

Jeśli nie ma potwierdzonych błędów, napisz: **„Nie znalazłem potwierdzonych błędów w sprawdzonym zakresie.”** Następnie krótko opisz wykonany refaktor/udoskonalenia albo dlaczego nie były adekwatne (np. review dotyczyło wyłącznie dokumentacji). Nie sugeruj, że cały produkt lub wszystkie platformy są zweryfikowane. Oddzielaj wynik review od wyniku testów, builda, wizualnej weryfikacji i recenzji klinicznej.
