# UI/UX Design — Lullabay Design System

## Filozofia designu
Aplikacja ma być **ciepła, naturalna, intymna** — jak rozmowa z zaufaną położną lub przyjacielem, a nie jak kliniczna aplikacja medyczna. Design inspirowany naturą: ziemia, światło poranka, miękkość tkanin, ciepło skóry.

---

## Kolory

### Paleta podstawowa (Natural Warm)
| Kolor | HEX | Użycie | Kontrast (WCAG) |
|---|---|---|---|
| **Clay** (glina) | `#8B6F5A` | Nagłówki, akcenty, przyciski główne | 4.8:1 (AA) |
| **Sand** (piasek) | `#F5EFE6` | Tło główne, karty | — |
| **Leaf** (liść) | `#6B7B5C` | Ikony zdrowia, pozytywne komunikaty | 3.2:1 (na białym — używać z białym tekstem) |
| **Cream** (krem) | `#FFF8F0` | Tło sekcji, tryb nocny | — |
| **Charcoal** (węgiel) | `#2D2926` | Tekst główny, nagłówki | 12.5:1 (AAA) |

### Paleta pomocnicza (Soft Pastels — dla ilustracji)
| Kolor | HEX | Użycie |
|---|---|---|
| **Peach** | `#F4D0B5` | Akcenty, ilustracje, gradienty |
| **Sage** | `#C5CDB5` | Tło modułów, ikony pomocnicze |
| **Dusty Rose** | `#D4A5A5` | Ostrzeżenia (delikatne), powiadomienia |
| **Midnight** | `#3A3A4A` | Tryb nocny, tło ciemne |

---

## Typografia

| Rola | Font | Waga | Rozmiar (mobile) | Użycie |
|---|---|---|---|---|
| **Nagłówki** | Playfair Display (Serif) | 600 / 700 | 28–36 px | Tytuły sekcji, cytaty, nazwy modułów |
| **Tekst główny** | Inter (Sans-serif) | 400 / 500 | 16–18 px | Treść poradników, opisy |
| **Tekst pomocniczy** | Inter | 300 / 400 | 14 px | Podpisy, daty, etykiety |
| **Przyciski** | Inter | 600 | 16 px | Przyciski główne i pomocnicze |
| **Notatki użytkownika** | Playfair Display (Italic) | 400 | 18 px | Osobiste wpisy, cytaty, refleksje |

### Zasady czytelności
- **Interlinia**: 1.6 (dla tekstu głównego), 1.2 (dla nagłówków)
- **Długość wiersza**: max 60 znaków (mobile) — zapobiega zmęczeniu oczu
- **Kontrast**: minimum 4.5:1 (AA), cel 7:1 (AAA) dla tekstu głównego
- **Wielkość przycisków**: min 48×48 dp (zgodnie z wytycznymi Material Design i WCAG 2.1)

---

## Ikonografia i ilustracje

- **Styl**: ręcznie rysowane, wektorowe ilustracje (SVG) — miękkie linie, brak ostrych krawędzi.
- **Tematyka**: natura, macierzyństwo, dziecko, sen, jedzenie — wszystko w palecie `Natural Warm`.
- **Brak zdjęć stockowych** — wszystko ilustracje, co buduje spójność i unikalność.
- **Animacje**: ilustracje mogą subtelnie się poruszać (np. liść powiewa przy przewijaniu sekcji).

---

## Kompozycja i układ

### Zasady
1. **Asymetria z równowagą** — treść nie jest wyśrodkowana, ale ma wyraźną hierarchię. Nagłówki po lewej, ilustracje po prawej (lub odwrotnie), co tworzy dynamikę.
2. **Dużo białej przestrzeni** — oddech między sekcjami. Aplikacja ma być "przestrzenna", nie ciasna.
3. **Karty z miękkimi cieniami** — brak ostrych ram. Karty mają subtelny cień (`BoxShadow` z rozmyciem 20 px) i zaokrąglone rogi (24 px).
4. **Nawigacja dolna (Bottom Navigation)** — 5 głównych sekcji: Ciąża, Dziecko, Moduły, Notatki, Profil. Ikony niestandardowe.
5. **Gesty** — przewijanie w poziomie dla etapów ciąży (np. tygodnie), przewijanie pionowe dla treści.

---

## Dostępność cyfrowa (WCAG 2.1 AA / AAA)

### Wymagania
- [ ] **Kontrast**: tekst `#2D2926` na `#F5EFE6` = 12.5:1 (AAA)
- [ ] **Rozmiar dotyku**: przyciski min 48×48 dp, odstępy min 8 dp
- [ ] **Font**: Inter — czytelny przy dysleksji, duże x-height
- [ ] **Semantyka**: wszystkie elementy opisane (`Semantics` widget w Flutterze)
- [ ] **Nawigacja głosowa**: wsparcie dla TalkBack / VoiceOver
- [ ] **Skalowanie tekstu**: wsparcie dla systemowego powiększenia (do 200%)
- [ ] **Tryb nocny i dzienny** — paleta `Midnight` / `Cream` automatycznie przełączana

---

## Prototyp wizualny (opis ekranów)

### Ekran główny
- Tło: gradient `#F5EFE6` → `#FFF8F0`
- Nagłówek (Playfair Display, 32 px): "Witaj w Lullabay"
- Podtytuł (Inter, 16 px, kolor Clay): "Twoja podróż przez ciążę i pierwsze lata dziecka"
- Karty modułów: Ciąża, Sen, Żywienie, Rozwój — każda z unikalną ilustracją i miękkim cieniem

### Ekran modułu (np. Ciąża — tydzień 12)
- Nagłówek sekcji: ilustracja płodu / macierzyństwa (lewa strona)
- Treść (prawa strona): tytuł tygodnia, opis rozwoju, porady z literatury (z odnośnikiem do książki z folderu `books/`)
- Przycisk "Dodaj notatkę" — delikatny, z ikoną długopisu

### Ekran notatek
- Tło: `#FFF8F0`
- Tekst użytkownika (Playfair Display Italic, 18 px) — wygląda jak ręczny wpis w dzienniku
- Data automatycznie dodawana
- Możliwość eksportu do PDF

---

## Unikalność — co wyróżnia aplikację
- **Brak generycznych przycisków** — wszystko ma miękkie zaokrąglenia, niestandardowe kształty.
- **Brak zdjęć** — wyłącznie ilustracje wektorowe, co buduje spójność z materiałami papierowymi.
- **Brak "medycznego chłodu"** — kolory ziemiste, nie niebieskie i zielone szpitale.
- **Typografia z charakterem** — serif (Playfair) dla emocji, sans-serif (Inter) dla czytelności.
- **Animacje naturalne** — nie skokowe, ale płynne, jak oddech.

---

## Zatwierdzenie przez użytkownika
- [ ] Akceptacja palety kolorów `Natural Warm`
- [ ] Akceptacja fontów (Playfair Display + Inter)
- [ ] Akceptacja stylu ilustracji (wektorowe, miękkie linie)
- [ ] Akceptacja zasad dostępności (WCAG 2.1 AA)
- [ ] Akceptacja braku zdjęć — tylko ilustracje
- [ ] Decyzja: czy aplikacja ma mieć tryb nocny jako domyślny opcjonalny?
