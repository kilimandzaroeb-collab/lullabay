# Poradnik użytkownika — Lullabay

## Co to jest Lullabay?

Lullabay to lokalna aplikacja edukacyjna dla osób planujących ciążę, w ciąży oraz rodziców i opiekunów. Treści modułów są dołączone do aplikacji w JSON-ach, a profil, kalendarz, dziennik, ulubione materiały i ustawienia są przechowywane lokalnie. Materiały mają charakter edukacyjny i nie zastępują konsultacji ze specjalistą.

## Pierwsze uruchomienie i profil

Wybierz kontekst korzystania z aplikacji: planowanie, ciążę, rodzicielstwo albo przeglądanie wiedzy ogólnej. Możesz ustawić rolę, opcjonalną perspektywę treści i zainteresowania. Data terminu porodu lub urodzenia dziecka służy do dopasowania widoku Etap. Pola pomiarów są opcjonalne.

Profil można później zmienić w zakładce **Profil**. Usunięcie profilu nie usuwa kalendarza, dziennika ani ulubionych materiałów; aplikacja wróci do onboardingu.

## Główne zakładki

- **Dla mnie** — etap, lokalne podpowiedzi, rekomendacje, skróty i najbliższe wydarzenie.
- **Etap** — dostępne zakresy treści dla ciąży lub dziecka. Materiały rozwoju dziecka kończą się obecnie na zakresie 6–12 miesięcy; przy starszym wieku aplikacja pokazuje komunikat o braku dopasowanej treści i nie oznacza ostatniego zakresu jako bieżącego.
- **Wiedza** — katalog lokalnych modułów, wyszukiwanie, ulubione i historia. W szczególe modułu możesz udostępnić pełny PDF.
- **Kalendarz** — własne wydarzenia, lista i widok miesiąca, statusy oraz opcjonalne przypomnienia lokalne. Sugestie terminów nie są obecnie dostępne.
- **Profil** — podsumowanie danych, ustawienia podpowiedzi oraz wybór motywu Jasny/Ciemny/System.

Ekrany szczegółowe modułu, wyszukiwania **Zapytaj**, dziennika opieki i edycji profilu mają widoczny przycisk powrotu. Systemowy przycisk lub gest Wstecz działa tak samo: wraca do poprzedniego ekranu, a gdy brak historii — do odpowiedniej zakładki. Z innej zakładki systemowy Wstecz wraca najpierw do **Dla mnie**; podczas onboardingu cofa do poprzedniego kroku.

## Dziennik opieki i PDF

Dziennik opieki pozwala zapisywać własne wpisy. Zawartość pozostaje lokalna; eksport PDF otwiera systemowy panel udostępniania. Eksport pełnego modułu jest dostępny z ekranu szczegółów modułu. Sprawdzenie eksportu na fizycznym urządzeniu/emulatorze pozostaje do wykonania.

## Prywatność i powiadomienia

Dane nie są obecnie synchronizowane pomiędzy urządzeniami. Aplikacja prosi o zgodę na powiadomienia dopiero po włączeniu ich przez użytkownika. Przypomnienia Androida są niedokładne, mogą więc dotrzeć z opóźnieniem. Treść przypomnienia o wydarzeniu nie ujawnia jego nazwy, miejsca ani notatki.

## Wygląd i dostępność

W zakładce **Profil** wybierz wygląd aplikacji: **Jasny**, **Ciemny** lub **System** (dopasowanie do ustawień urządzenia). Preferencja jest zapisywana lokalnie. Zmiany wyglądu i dostępności sprawdzono statycznie; testów Fluttera ani weryfikacji na czytniku ekranu lub urządzeniu jeszcze nie wykonano.

## Uruchomienie (dla deweloperów)

Wymagany jest Flutter 3.50+ i Dart 3.10+.

```bash
flutter pub get
flutter devices
flutter run -d <id-urzadzenia>
```

Nie uruchamiaj `flutter create .`: repozytorium zawiera już katalog `android/`. Testy można uruchomić przez `flutter test`, a analizę przez `flutter analyze`; wyników tych poleceń nie należy zakładać, dopóki nie zostaną wykonane.

Wariant release wymaga docelowego `applicationId` i własnego klucza podpisującego; szczegóły znajdują się w [`README.md`](../README.md).
