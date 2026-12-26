# C1 — wizualizacja AR rozmiaru dziecka

## Status

**Zatrzymane przed implementacją danych i AR.** Użytkownik wybrał zakres tygodni ciąży oraz ARCore na obsługiwanych urządzeniach z widokiem statycznym jako fallbackiem. Zatwierdzone źródło, definicja miary i zakresy tygodni nie zostały jeszcze przekazane. Nie dodano liczb, modelu wzrostu, kamery ani AR.

## Stan repozytorium

- Repozytorium zawiera katalog `android/`, ale nie ma projektu `ios/`.
- `pubspec.yaml` nie deklaruje biblioteki AR ani kamery.
- Manifest Androida nie prosi o uprawnienie do kamery.
- W roadmapie i danych aplikacji nie wybrano zakresu wieku, miary ani źródła dla wizualizacji C1.

## Niezmienniki bezpieczeństwa i prezentacji

- To ma być wyłącznie edukacyjna, przybliżona ilustracja — nie pomiar, obraz konkretnego dziecka, ocena rozwoju ani podstawa decyzji zdrowotnej.
- Widok powinien pokazywać zakres, nazwę miary, źródło/wersję danych i ograniczenia bezpośrednio przy ilustracji.
- Nie należy deklarować gwarantowanej skali fizycznej 1:1: wynik na ekranie i perspektywa zależą m.in. od urządzenia, odległości i kalibracji.
- Obraz z kamery ani klatki podglądu nie są zapisywane ani wysyłane. Ewentualne użycie kamery może rozpocząć się dopiero po jawnym działaniu użytkownika i osobnym wyjaśnieniu uprawnienia.
- Odmowa uprawnienia lub brak obsługi AR musi pozostawić czytelny widok 2D bez sugerowania, że jest to dokładny pomiar.

## Bramka przed implementacją

1. Zakres tygodni ciąży został wybrany; dokładny przedział tygodni i miara pozostają do określenia na podstawie zatwierdzonego źródła.
2. Użytkownik przekaże źródło z wersją/datą, definicją miary, zakresami danych i prawami do wykorzystania; wymagany jest też status merytorycznej weryfikacji.
3. Wybrano ARCore uruchamiane na żądanie dla obsługiwanych urządzeń oraz statyczny fallback. Przed implementacją trzeba określić minimalne wsparcie urządzeń, opisy uprawnienia i zachowanie przy odmowie; klatki kamery nie będą zapisywane ani wysyłane.
4. Zatwierdzić tekst widocznych ograniczeń — zwłaszcza że rozmiar jest typowym przybliżeniem, a nie pomiarem konkretnego dziecka.

## Kolejność po przejściu bramki

1. Dodać lokalny, wersjonowany model zakresów ze źródłem i ograniczeniami oraz testy danych.
2. Zbudować statyczny podgląd 2D/3D, który działa bez kamery.
3. Dopiero po decyzji o platformach dodać opcjonalny tryb AR; nie zapisywać klatek kamery i testować brak uprawnienia oraz brak kompatybilnego sprzętu.
