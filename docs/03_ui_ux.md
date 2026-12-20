# UI/UX — system wizualny Lullabay

## Kierunek

Interfejs ma być ciepły, spokojny i lekki — wspierający, ale nie przypominający klinicznej aplikacji medycznej. Aktualny kierunek łączy kompaktowy, natywny układ mobilny z kremowymi powierzchniami, zgaszoną zielenią, delikatnymi obramowaniami i ilustracjami akwarelowymi. Priorytety: czytelność na telefonie, wyraźna hierarchia oraz zachowanie wszystkich dotychczasowych funkcji.

## Kolory

Wartości są zdefiniowane w `lib/core/design/colors.dart`.

| Token | HEX | Zastosowanie |
|---|---|---|
| `primary` / `clay` | `#43898B` | Główne przyciski, aktywne ikony i akcenty |
| `primaryDark` / `leaf` | `#347477` | Akcenty tekstowe i stany wybrane |
| `sand` | `#F7F6F1` | Tło ekranów i delikatne tła pól |
| `cream` | `#FFFEFB` | Karty i powierzchnie treści |
| `charcoal` / `text` | `#273135` | Tekst podstawowy |
| `border` | `#E5E2D9` | Subtelne obramowania i podziały |
| `sage` | `#C8D8D0` | Wtórne tła i elementy wybrane |
| `mint` | `#E1EEE8` | Miękkie podświetlenia i selekcje |
| `peach` | `#F4DAD2` | Ciepłe akcenty ilustracyjne |
| `dustyRose` | `#EFD2CC` | Delikatne akcenty ostrzegawcze |
| `butter` | `#F6E9C9` | Tło dekoracyjne ilustracji |

Tekst i istotne kontrolki powinny zachowywać wystarczający kontrast. Kolor nie jest jedynym sposobem komunikowania stanu — wybór ma także obramowanie, ikonę lub etykietę.

## Typografia

Aplikacja używa Roboto (systemowego kroju Androida), zdefiniowanego w `lib/core/design/typography.dart`.

| Styl | Bazowy rozmiar | Waga / interlinia | Przeznaczenie |
|---|---:|---|---|
| `displayLarge` | 26 px | 700 / 1.16 | Nagłówki i tytuły |
| `bodyMedium` | 14 px | 400 / 1.45 | Opisy i treść |
| `labelSmall` | 12 px | 400 / 1.35 | Etykiety, podpisy, metadane |

Rozmiary w widokach mogą być lokalnie zmniejszone dla kompaktowego układu, ale nie kosztem czytelności ani skalowania tekstu systemowego. Tekst główny powinien mieć swobodną interlinię; długie opisy nie mogą być obcinane bez dostępnej drogi do pełnej treści.

## Komponenty i układ

- Wspólny nagłówek ekranu: `LullabayPageHeader` — tytuł, krótki opis, opcjonalna etykieta i dopasowana ilustracja.
- Karty: powierzchnia `cream`, delikatne obramowanie `sage`/`border`, promień zwykle 20–22 px; cień tylko subtelny i oszczędny.
- Odstępy: bazuj na wielokrotnościach 4/8 px; typowe przerwy między sekcjami to 14–20 px.
- Przyciski główne: `primary`, czytelna etykieta, miękkie narożniki i obszar dotykowy co najmniej 48 dp.
- Pola formularzy: pełne tło `cream` lub `sand`, spokojne obramowanie, wyraźny stan fokusu.
- Filtry i wybory: widoczny stan wybrany oraz nieaktywny, bez zmiany logiki filtrów.
- Dolna nawigacja: pięć głównych obszarów — **Dla mnie**, **Etap**, **Wiedza**, **Kalendarz**, **Profil**.
- Układ ma pozostać responsywny na wąskich ekranach i przy powiększonym tekście.

## Ilustracje

Używamy zoptymalizowanych ilustracji WebP w `assets/images/watercolor_*.webp`. Mapowanie modułów i statusów profilu znajduje się w `lib/core/design/illustrations.dart`. Ekrany korzystają z tych samych ilustracji, a widżety obrazów powinny mieć ikonę zastępczą na wypadek braku zasobu. Ilustracja jest dekoracyjna — tekst i semantyka przekazują tę samą istotną informację.

## Ekrany

- **Dla mnie** — etap, codzienna sugestia, rekomendacje i skróty; skrót „Dodaj karmienie” prowadzi bezpośrednio do odpowiedniego formularza.
- **Etap** — podsumowanie, nawigacja po tygodniach ciąży lub miesiącach życia dziecka oraz treści z lokalnej biblioteki.
- **Wiedza** — wyszukiwarka, filtry, kategorie, ulubione i ostatnio czytane materiały. Odświeżenie wizualne nie może zmieniać zachowania filtrów.
- **Szczegóły modułu** — materiały i wskazówki z lokalnych danych; możliwość zapisania ulubionych pozostaje dostępna.
- **Kalendarz** — lista i widok miesiąca, filtry, dodawanie i edycja wydarzeń, statusy oraz lokalne przypomnienia.
- **Profil** — podsumowanie etapu, dane i ustawienia podpowiedzi. Osobny ekran edycji zachowuje wybór statusu, perspektywy, roli, dat, pomiarów, zainteresowań, zapis i usuwanie profilu.
- **Dziennik opieki** — wpisy, filtry, edycja, usuwanie i eksport. Formularz karmienia oraz timer pozostają niezmienione funkcjonalnie.
- **Zapytaj** — wyszukiwanie w lokalnym katalogu; wyniki prowadzą do pełnych materiałów, bez generowania indywidualnych porad.
- **Onboarding** — pięć kroków, postęp, możliwość pominięcia i lokalny zapis profilu.

## Dostępność i zaufanie

- Zachowuj semantyczne etykiety, podpowiedzi i rozmiary dotykowe.
- Obsługuj TalkBack/VoiceOver, klawiaturę ekranową i systemowe powiększenie tekstu.
- Stany ładowania, błędu, pustych danych i potwierdzenia muszą pozostać czytelne.
- Treści edukacyjne nie zastępują konsultacji ze specjalistą; nie sugeruj, że orientacyjne zakresy są diagnozą.
- Dane profilu, wpisy dziennika i wydarzenia pozostają lokalne zgodnie z istniejącym zachowaniem aplikacji.
