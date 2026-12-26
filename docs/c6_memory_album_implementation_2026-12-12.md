# C6 — album wspomnień: pierwszy wycinek

**Data:** 2026-12-12

**Status:** implementacja w toku; niepotwierdzona kompilacją platformową ani runtime'em.

## Zakres

Wdrożono lokalny, dobrowolny kreator albumu PDF. Użytkownik sam wybiera zdjęcia i dozwolone wpisy z Dziennika. Nie ma automatycznego włączania materiałów, synchronizacji ani drukarni zewnętrznej. Zakres nie łączy C6 z osią zdrowotną B8.

## Przepływ i ograniczenia prywatności

- Album roboczy, kolejność stron, podpisy i tytuł istnieją wyłącznie w stanie ekranu; nie dodano repozytorium ani trwałego magazynu albumu.
- Zdjęcia są wybierane wyłącznie po użyciu systemowego selektora. Plik wejściowy jest ograniczony do 40 MB i 20 MP, obracany zgodnie z orientacją, zmniejszany do maksymalnie 1800 px po dłuższym boku i ponownie kodowany jako JPEG. EXIF/GPS, ICC i tekstowe metadane są odrzucane. Album ma limit 12 zdjęć i 30 stron.
- Wpisy Dziennika nie są zaznaczone z góry. Wpisów `CareEntryType.medication` nie pokazuje selektor, odrzuca też callback ekranu i generator PDF. Z innych ręcznie wybranych wpisów do strony trafiają tylko ogólny typ i data; pola tytułu, notatki, ilości, źródła i lokalizacji nie są kopiowane.
- Użytkownik może edytować tytuł i własne podpisy, zmieniać kolejność i usuwać strony. Własny podpis jest tekstem wpisywanym przez użytkownika, a nie importem notatki z Dziennika.
- Przed udostępnieniem aplikacja rasteruje i wyświetla wszystkie strony, wymaga zaznaczenia potwierdzenia przeglądu, a następnie osobnego potwierdzenia otwarcia systemowego arkusza. Użytkownik sam wybiera dalszą aplikację/odbiorcę. Nie ma automatycznej wysyłki ani drukarni.
- Dane źródłowego Dziennika nadal pozostają w jego dotychczasowym lokalnym magazynie; C6 nie dodaje osobnego szyfrowania. W przypadku Androida odzyskane zdjęcia z selektora są dodawane dopiero po pytaniu użytkownika.

## Zmiany techniczne

- Dodano `image_picker: ^1.2.4` i `image: ^4.13.1` jako zależności bezpośrednie.
- Dodano ekran, model strony, selektor zdjęć i lokalny generator/udostępnianie PDF; trasę `/album-wspomnien` oraz wejścia z Profilu i Dziennika.
- Dodano wymagany entitlement read-only dla wybranych plików w konfiguracjach DebugProfile i Release macOS. Zmiany rejestracji pluginów są wygenerowane dla Linux, macOS i Windows.
- Dostępność fontów PDF `assets/fonts/Inter-Regular.ttf` i `assets/fonts/Inter-Bold.ttf` potwierdzono w repozytorium.

## Weryfikacja i otwarte ryzyka

- `test/unit/memory_album_pdf_export_service_test.dart`: **3/3 testy przeszły w jednym uruchomieniu** — czyszczenie EXIF/GPS, walidacja wejścia, PDF z dostarczonych stron oraz odrzucenie wpisu o leku. Późniejsza powtórka zakończyła się przed wynikami testów błędem `Dart compiler exited unexpectedly` / `Null check operator used on a null value`; nie uzyskano wtedy nowego wyniku.
- `dart format` dla zmienionych plików C6 zakończył się bez błędu.
- Widget testy obejmują wykluczenie leków i źródłowych danych prywatnych, jawny wybór zdjęcia oraz pełny podgląd i dwa potwierdzenia przed udostępnieniem. Nie ma czystego wyniku: ostatnia próba zatrzymała się na `loading` i przekroczyła limit 180 s; wcześniejsze uruchomienia również miały nieoczekiwane zakończenie/timeout kompilatora. Nie traktować ich ani jako zaliczonych, ani jako potwierdzonej usterki.
- Ukierunkowany `dart analyze` również nie uzyskał wyniku w limicie narzędzia. Nie potwierdzono builda Android/macOS/desktop, uprawnień selektora ani działania share sheet na urządzeniu.
- Następny krok: zdiagnozować stabilność Flutter widget-test/compiler w środowisku, uzyskać czysty widget test i analizę; potem sprawdzić buildy oraz ręczny przepływ selektora/podglądu/arkusza na platformach docelowych. Przed stage/commit sprawdzić diff i dodawać wyłącznie pliki projektu, bez `.cache`, `.dart-tool`, `.dartServer`, `uploads` ani materiałów RAG.
