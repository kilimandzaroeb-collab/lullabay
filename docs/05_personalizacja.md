# Plan rozwoju — personalizacja i widgety adekwatne do użytkownika

*Wizja dopisana przez użytkownika (14.12.2026). Budujemy stopniowo, etap po etapie, zgodnie z tym dokumentem.*

## Zasada nadrzędna

Aplikacja **nie pokazuje wszystkim tego samego**. Na początku użytkownik uzupełnia swoje dane i deklaruje potrzeby — na tej podstawie aplikacja przygotowuje **widgety z adekwatnymi materiałami**. Użytkownik może je w każdej chwili **zmienić / spersonalizować** — musi być dostępny **katalog do wyboru** (biblioteka modułów / widgetów).

To, co jest adekwatne dla użytkownika, określane jest **wyłącznie w oparciu o podane materiały (książki)** — `ksiazki_szczegoly.md` (31 pozycji), `rekomendacje.md`. Żadnych treści z internetu.

---

## Etap 1 — Profil użytkownika (onboarding) ✅ ZREALIZOWANY (14.12.2026)

Na starcie użytkownik podaje dane, na podstawie których aplikacja dobiera materiały:

**Zrealizowano:**
- Model `UserProfile` (`lib/data/models/user_profile.dart`) — status, opcjonalna perspektywa kobiety/mężczyzny (z opcjami „Inna” i „Wolę nie podawać”), rola, data porodu/urodzenia, potrzeby, opcjonalny wzrost/waga
- Zapis lokalny: `shared_preferences` (JSON) — `UserProfileRepository` (Isar zostaje dla treści; wymaga build_runner)
- Rola i perspektywa są odrębnymi ustawieniami: etap ciąży nie oznacza automatycznie, że użytkownik jest osobą w ciąży. Profile z perspektywą mężczyzny oraz role „przyszły tata” i „tata” wyróżniają istniejące materiały o rodzicielstwie; użytkownik może też wybrać ten temat w zainteresowaniach.
- Kalkulator dat: `PregnancyCalculator` (`lib/domain/use_cases/pregnancy_calculator.dart`) — tydzień/dzień ciąży, EDD, wiek dziecka + testy jednostkowe
- Ekran startowy `OnboardingScreen` (`/onboarding`) — formularz: status, data, potrzeby, opcjonalne pomiary
- Ekran edycji `ProfileScreen` (`/profile`) — zmiana danych w każdej chwili + usuwanie profilu
- Routing: bez profilu → onboarding; przycisk profilu na ekranie głównym
- Testy: `test/unit/pregnancy_calculator_test.dart`, `test/unit/user_profile_test.dart`

| Dane | Przykład | Do czego służy |
|---|---|---|
| Status | ciąża / dziecko do 1 r.ż. / planowanie | wybór ścieżki |
| Perspektywa treści (opcjonalnie) | kobieta / mężczyzna / inna / wolę nie podawać | dobór treści; nie zastępuje wyboru roli |
| Rola | osoba w ciąży / przyszły tata / partner(ka) / mama / tata / opiekun | kontekst doświadczenia użytkownika |
| Data porodu (EDD) lub data urodzenia | 2027-03-15 | obliczanie tygodnia/dnia, etapu |
| Wiek dziecka (jeśli po porodzie) | 4 miesiące | kamienie milowe, sen, żywienie |
| Potrzeby / zainteresowania | sen, karmienie, poród, aktywność | dobór widgetów |
| Parametry dziecka (opcjonalnie) | wzrost, waga po wizycie u ginekologa | nadpisanie wartości średnich |

**Zasady:**
- Profil zapisywany **lokalnie** (Isar) — offline-first, bez konta.
- Profil można **edytować w każdej chwili** (ekran „Mój profil").
- Katalog modułów/widgetów dostępny do wyboru — użytkownik włącza/wyłącza to, co go interesuje.

## Etap 2 — Ekran główny spersonalizowany (przykład: kobieta w ciąży) ✅ ZREALIZOWANY (14.12.2026)

**Zrealizowano (zgodnie z nadrzędnym planem `docs/PLAN.md`, sekcja 5 — dashboard „Dla mnie"):**
- Dolna nawigacja (5 pozycji): Dla mnie, Etap, Wiedza, Kalendarz, Profil — `MainShell` + `StatefulShellRoute`
- Dashboard: nagłówek kontekstowy (powitanie + etap) → karta etapu (tydzień/dzień, EDD, pasek postępu) → „Najważniejsze teraz" (rekomendacje dopasowane do etapu i zainteresowań, z krótkim wyjaśnieniem) → najbliższe wydarzenie (stan pusty) → skróty → „Dla Ciebie" (tematy + stan pusty ulubionych)
- `RecommendationService` — dobór rekomendacji: etap (tydzień/wiek) + zainteresowania, treści wyłącznie z `assets/data/*.json` + testy jednostkowe
- Katalog Wiedza: 6 modułów z wyszukiwaniem po tytule, karty prowadzą do ekranu modułu
- Zakładki Etap / Kalendarz / Profil: podsumowanie etapu, stan pusty kalendarza, podsumowanie profilu z edycją
- Stary `home_screen.dart` usunięty (zastąpiony dashboardem + katalogiem)

## Pełny widok „Etap” — wdrożenie (12.12.2026)

- Zastąpiono ekran „w budowie” widokiem z selektorem tygodnia ciąży (1–40) lub miesiąca życia dziecka (1–12); można wracać do wcześniejszych i przeglądać kolejne okresy.
- Dla ciąży wyświetlana jest treść z modułu `pregnancy`; dla dziecka — tematy z modułów Rozwój, Sen, Żywienie, Rodzicielstwo i Zabawy.
- Ekran pokazuje zakres dostępnej treści i zastrzeżenie edukacyjne; nazwy źródeł i metadane weryfikacji pozostają wewnętrzne. Zakresy rozwoju są opisane jako orientacyjne.
- Dla statusu planowania dostępny jest osobny widok tematów oraz przejście do całego katalogu Wiedza.

**Ograniczenie danych:** obecne JSON-y mają treści w szerokich przedziałach (ciąża: trzy trymestry; dziecko: przedziały kilku miesięcy), a nie osobny materiał dla każdego tygodnia/miesiąca. Selektor pozwala poruszać się po osi czasu, ale ekran jawnie pokazuje zakres dostępnej treści i nie przedstawia jej jako indywidualnego opisu wybranego tygodnia. Uzupełnienie materiałów per tydzień/wiek pozostaje kolejnym zadaniem redakcyjnym.

## Etap 3 — sekcje etapowe (wdrożenie techniczne, 12.12.2026)

- Model `ModuleStageContent` obsługuje opcjonalne pola `bodyChanges`, `curiosities` oraz wewnętrzne metadane dowodowe (`references`); starsze JSON-y bez tych pól nadal się wczytują.
- Widok „Etap” i pełny materiał pokazują sekcje „Zmiany w ciele i samopoczuciu”, „Ciekawostki” i „Wskazówki” tylko wtedy, gdy dane są dostępne. Metadane źródeł pozostają w warstwie redakcyjnej i nie są wyświetlane użytkownikowi.
- Dla trzech trymestrów rozdzielono w JSON istniejące informacje z lokalnego podsumowania i wskazano książkę wymienioną przy danym etapie. Nie dodano treści z internetu ani nowych zaleceń.
- **Ograniczenie redakcyjne:** w repozytorium nie ma pełnych plików książek (jest tylko bibliografia i istniejące krótkie podsumowania JSON). Rozbudowa treści, weryfikacja medyczna i materiały per tydzień wymagają udostępnienia/akceptacji konkretnych fragmentów źródeł.

Po wejściu na stronę główną widać **aktualny status płodu/dziecka** i widgety adekwatne do etapu:

### 1) Status płodu/dziecka (widget główny)
- Który **tydzień/dzień** ciąży (np. 24. tydzień, dzień 3)
- **Przewidywany termin porodu** (EDD) + odliczanie dni
- **Wzrost i waga** — parametry orientacyjne/średnie **lub** uzupełniane przez rodzica samodzielnie po wizycie u ginekologa
- **Wielkość dziecka w porównaniu** z owocem/warzywem (np. „jak awokado") **lub coś bardziej oryginalnego**, co każdy łatwo zwizualizuje (np. porównanie do przedmiotów codziennego użytku, zwierząt, długości dłoni)

### 2) Co dzieje się z ciałem kobiety
- Opis aktualnych zmian fizjologicznych
- Jak może się czuć (objawy typowe dla etapu)
- Co może pomóc (ulga, pozycje, nawyki)

### 3) Ciekawostki
- Krótkie, zapadające w pamięć fakty adekwatne do tygodnia (np. rozwój zmysłów, odruchy)

### 4) Wskazówki — co warto zrobić / kupić / przygotować
- Lista działań na dany etap (wizyty, badania, zakupy, przygotowanie domu/torby do szpitala)

Każdy widget zachowuje wewnętrzny ślad redakcyjny i dowodowy, który służy do weryfikacji treści; nazwy źródeł nie są pokazywane użytkownikowi.

---

## Etap 3 — Analogicznie dla dziecka po porodzie

Gdy użytkownik zadeklaruje dziecko (data urodzenia), widgety zmieniają się na:
- wiek dziecka (tygodnie/miesiące/dni), wzrost, waga (siatki centylowe — średnie lub dane rodzica)
- kamienie milowe adekwatne do wieku (moduł Rozwój)
- sen / żywienie adekwatne do wieku (moduły Sen, Żywienie)
- ciekawostki i wskazówki z książek (Baby 411, Precious Little Sleep, Mayo Clinic…)

## Etap 4 — Katalog do wyboru

- Ekran „Katalog" — wszystkie moduły i widgety z opisami.
- Użytkownik włącza/wyłącza, zmienia kolejność — ekran główny układa się z wybranych elementów.
- Zmiany zapisywane lokalnie, działają offline.

---

## Mapowanie na architekturę (propozycja techniczna)

| Element planu | Realizacja |
|---|---|
| Profil użytkownika | model `UserProfile` (Isar) + ekran onboarding + ekran edycji profilu |
| Obliczanie tygodnia/dnia, EDD | `domain/use_cases/` — czysta logika dat (testowalna) |
| Wzrost/waga średnie | dane referencyjne w `assets/data/` (tabele tygodniowe) |
| Wzrost/waga od rodzica | pola w `UserProfile`, nadpisują średnie |
| Porównanie wielkości | tabela `size_comparison` w JSON (owoc/warzywo + alternatywa oryginalna) |
| Widgety adekwatne | `presentation/widgets/` — widgety statusu, ciała, ciekawostek, wskazówek; dobór po etapie |
| Treści z książek | rozbudowa `assets/data/module_*.json` o sekcje: `body_changes`, `curiosities`, `checklist` per etap |
| Katalog do wyboru | ekran katalogu + zapis preferencji w profilu |
| Nawigacja | rozbudowa `AppRouter` o `/onboarding`, `/profile`, `/catalog` |

## Kolejność budowy (propozycja — do zatwierdzenia)

1. **Profil + onboarding** (model, zapis lokalny, ekran startowy)
2. **Widget statusu ciąży** na ekranie głównym (tydzień/dzień, EDD, wzrost/waga, porównanie wielkości)
3. **Sekcje etapowe**: ciało kobiety → ciekawostki → wskazówki (treści z książek, per tydzień)
4. **Katalog do wyboru** (włączanie/wyłączanie widgetów i modułów)
5. **Wariant po porodzie** (wiek dziecka, kamienie milowe, sen, żywienie)
6. Dopięcie nawigacji i notatek/PDF do nowych ekranów

---

*Status: plan dopisany przez użytkownika 14.12.2026 — oczekuje na zatwierdzenie kolejności budowy.*
