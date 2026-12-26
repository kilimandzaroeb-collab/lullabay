# C1 — wizualizacja AR rozmiaru dziecka

## Status

**Zatrzymane przed implementacją funkcji.** Nie dodano liczb, modelu wzrostu, kamery ani AR. Brakuje zatwierdzonego źródła danych, zdefiniowanej miary i docelowego zakresu wieku/tygodni.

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

1. Określić, czy C1 dotyczy tygodni ciąży, wieku po urodzeniu, czy obu zakresów.
2. Wskazać używaną miarę i zatwierdzone źródło z wersją/datą, zakresem danych oraz prawami do wykorzystania; zakres i sposób opisu powinien przejść właściwą merytoryczną weryfikację.
3. Wybrać doświadczenie: kamera/ARCore uruchamiane na żądanie czy model 3D/ilustracja 2D bez kamery. Dla trybu AR określić obsługiwane urządzenia i fallback.
4. Zatwierdzić tekst widocznych ograniczeń — zwłaszcza że rozmiar jest typowym przybliżeniem, a nie pomiarem konkretnego dziecka.

## Kolejność po przejściu bramki

1. Dodać lokalny, wersjonowany model zakresów ze źródłem i ograniczeniami oraz testy danych.
2. Zbudować statyczny podgląd 2D/3D, który działa bez kamery.
3. Dopiero po decyzji o platformach dodać opcjonalny tryb AR; nie zapisywać klatek kamery i testować brak uprawnienia oraz brak kompatybilnego sprzętu.
