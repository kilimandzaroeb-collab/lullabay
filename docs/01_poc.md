# POC — Proof of Concept

## Nazwa aplikacji (zatwierdzona)
**Lullabay** — poradnik edukacyjny dla rodziców, inspirowany materiałami literatury.

## Misja aplikacji
Przeprowadzić rodziców przez ciążę i pierwsze lata życia dziecka (start: ciąża + dziecko do 1. roku życia) za pomocą sprawdzonej wiedzy z literatury medycznej i pedagogicznej.

## Użytkownicy docelowi
- Kobiety w ciąży (wszystkie trymestry)
- Rodzice dzieci do 1. roku życia
- Partnerzy wspierający rodziców
- Osoby szukające wiarygodnej wiedzy w przystępnej formie

## Kluczowe funkcjonalności (MVP — grudzień 2026)
1. **Ścieżka ciąży** — tygodnie ciąży z opisem rozwoju płodu, zmian w ciele matki, poradami z literatury.
2. **Dziennik rozwoju dziecka** — śledzenie kamieni milowych (milestones) do 12. miesiąca życia.
3. **Moduły tematyczne** — sen, żywienie, komunikacja, rozwój i inne — zapisane jako lokalne JSON-y w `assets/data/` z podanymi odniesieniami do źródeł.
4. **Notatki i zakładki** — użytkownik może zapisywać własne obserwacje, pytania do lekarza, przypomnienia.
5. **Moduły edukacyjne** (6 modułów MVP):
   - **Ciąża** — tygodnie ciąży, rozwój płodu, zmiany w ciele matki
   - **Sen** — uspokajanie niemowlęcia, rytm snu, metody 5 S
   - **Żywienie** — karmienie piersią, rozszerzanie diety, przepisy
   - **Rozwój** — kamienie milowe, rozwój poznawczy, sensoryczny
   - **Rodzicielstwo** — relacje w rodzinie, dyscyplina, komunikacja, wsparcie partnera
   - **Zabawy** — aktywności rozwojowe, zabawy sensoryczne, Montessori, kreatywność
6. **Tryb offline** — dostęp do treści bez połączenia z internetem (ważne w szpitalu, podróży).
7. **Dostępność cyfrowa** — czytelność, kontrast, nawigacja głosowa, duże przyciski.

## Wartość unikalna (UVP)
- **Nie generyczny poradnik** — treść edukacyjna jest przechowywana lokalnie, a moduły zawierają odniesienia do wykorzystanych źródeł.
- **Personalizacja** — aplikacja dopasowuje ścieżkę do daty porodu / wieku dziecka.
- **Estetyka** — unikalny, ciepły, naturalny design, daleki od klinicznego, zimnego wyglądu aplikacji medycznych.

## Zakres MVP (stan repozytorium)
- Android — Flutter **3.50+**, Dart **3.10+**; katalog `android/` jest w repozytorium, iOS nie jest skonfigurowany
- **6 modułów MVP**: Ciąża, Sen, Żywienie, Rozwój, Rodzicielstwo, Zabawy
- **Offline-first**: treści z lokalnych JSON assets, dane użytkownika przez `shared_preferences`; brak aktywnej synchronizacji
- UI w języku polskim
- Design system: Lullabay Design System (`Natural Warm`, Playfair + Inter, ilustracje wektorowe) — patrz `03_ui_ux.md`

---
*Status: POC i zakres MVP są odzwierciedlone w kodzie. Raport i poprawki UX/UI wykonano statycznie; testy, analyze, build i weryfikacja na urządzeniu pozostają do wykonania.*
