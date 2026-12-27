# C9 — Dźwięki tła — pierwszy lokalny wycinek Android

Data: 2026-12-12
Status: prototyp UI/logiki i lokalnego generatora; bezpieczeństwo pediatryczne niezatwierdzone, build/runtime Androida nieweryfikowane.

## Uzgodniony zakres

- Pierwszy wycinek obejmuje Androida. Inne platformy pokazują informację o braku obsługi.
- Dźwięki powstają lokalnie jako krótkie pętle WAV PCM: szum biały, różowy i miękki szum niskotonowy inspirowany dźwiękiem macicy. Ostatni preset jest jawnie syntetyczny i nie jest nagraniem biologicznym; nie pobieramy ani nie wysyłamy audio.
- Odtwarzanie startuje wyłącznie po dotknięciu przycisku. Dostępne timery to 5, 10, 15 i 30 minut; domyślny to 15 minut. Końcowe 30 sekund jest wyciszane liniowo. Nie ma odtwarzania bezterminowego.
- Wymagane jest aktywne odtwarzanie w tle po zgaszeniu ekranu. Działa przez `just_audio_background` z systemowym powiadomieniem/sterowaniem. Zatrzymanie działa z UI lub systemu; podczas pauzy timer dalej odlicza.
- Aplikacja ogranicza własny cyfrowy gain do 20% i rozpoczyna od 8%. To nie jest limit ani pomiar dBA: rzeczywisty poziom zależy od głośności systemowej, sprzętu, odległości i akustyki pomieszczenia.
- UI prosi o najniższą wygodną głośność i ustawienie urządzenia jak najdalej od dziecka — nie w łóżeczku. Nie obiecujemy zaśnięcia, efektu terapeutycznego ani bezpieczeństwa dźwięku na podstawie procentu gain.
- Ponieważ `just_audio_background` opakowuje odtwarzacze `just_audio` w aplikacji, wcześniejszy lokalny odsłuch C4 jest zatrzymywany przy przejściu aplikacji w tło, aby nie rozszerzać go niezamierzenie o playback background.

## Podstawa bezpieczeństwa i ograniczenia

AAP w polityce z 2023 r. wskazuje, że jeśli używane są niemowlęce urządzenia szumowe, ostrożniej jest umieścić je jak najdalej od dziecka, ustawić możliwie najniższą głośność i ograniczyć czas przez timer lub wyłączyć urządzenie po zaśnięciu. W tej implementacji są ostrzeżenie, niski limit gain aplikacji, skończony timer i fade-out; ustawienie 15 minut jest decyzją produktową, nie klinicznie zatwierdzoną normą. Telefon nie mierzy poziomu akustycznego, a model nie odtwarza autentycznych dźwięków prenatalnych.

Przed wydaniem potrzebne są osobna recenzja pediatryczna/audiologiczna i pomiary na reprezentatywnych urządzeniach oraz głośnikach. Nie zatwierdzono progów głośności, maksymalnego czasu ekspozycji ani twierdzeń o wpływie dźwięku na sen. Funkcja pozostaje prototypem technicznym, nie poradą medyczną.

## Implementacja

- Generator WAV i polityka timera: `lib/domain/use_cases/c9_soothing_sound.dart`.
- Prywatny cache generowanych plików: `lib/data/repositories/c9_generated_sound_repository.dart`.
- UI, sterowanie sesją, timer/fade i ograniczenie gain: `lib/presentation/screens/c9_soothing_sounds_screen.dart`.
- Androidowy background media service i metadane powiadomienia: `just_audio_background 0.0.1-beta.17`, konfiguracja `main.dart`, `MainActivity.kt` i manifestu.
- Wejście z Profilu i trasa: `lib/presentation/screens/profile_tab_screen.dart`, `lib/presentation/routing/app_router.dart`.
- C4 zatrzymuje odsłuch przy przejściu do tła: `lib/presentation/screens/parent_voice_stories_screen.dart`.

## Testy i status platformowy

- Po ostatnich poprawkach etykiety, tekstu bezpieczeństwa i ID kanału powiadomień testy pure-Dart C8+C9 przeszły 21/21 (`TZ=Europe/Warsaw`): polityki C8, lokalne repozytorium, WAV PCM, granice sygnału, skończony timer/fade i prywatny cache.
- Po tych samych poprawkach ukierunkowane widget testy C8+C9 przeszły 4/4 przy filtrowanym uruchomieniu `flutter test ... --plain-name 'shows'`: ograniczenie platformy oraz ekran Androida dla każdego wycinka.
- `dart format` oraz `git diff --check` przeszły. `dart analyze` dla generatora i lokalnego repozytorium C9 zgłosił „No issues found”. Analiza plików zależnych od Flutter przekroczyła limity 180 s (`flutter analyze`) i 90 s (`dart analyze`) bez diagnostyki.
- Build Androida nie został uruchomiony: `ANDROID_HOME` i `ANDROID_SDK_ROOT` są puste, brak SDK. Nie sprawdzono na urządzeniu: foreground service, lock-screen controls, zachowanie timer/fade przy zgaszonym ekranie, przerwania audio, rzeczywista głośność i zużycie baterii.

## Źródła

- American Academy of Pediatrics, *Preventing Excessive Noise Exposure in Infants, Children, and Adolescents* (2023): <https://publications.aap.org/pediatrics/article/152/5/e2023063752/194468/Preventing-Excessive-Noise-Exposure-in-Infants>
- `just_audio_background` 0.0.1-beta.17, dokumentacja konfiguracji Android foreground service/media controls i licencja MIT: <https://pub.dev/packages/just_audio_background>
