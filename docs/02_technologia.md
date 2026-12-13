# Stack technologiczny — grudzień 2026

## Główna rekomendacja: **Flutter 4.x z Dart**

### Dlaczego Flutter w grudniu 2026?

| Kryterium | Flutter 4.x | React Native (New Arch) | Kotlin Multiplatform (KMP) |
|---|---|---|---|
| **Cross-platform (Android + iOS)** | ✅ Jeden kod, natywna kompilacja | ✅ Jeden kod, bridge | ⚠️ Wspólny kod logiki, osobne UI |
| **Unikalny / custom UI/UX** | ✅ Pełna kontrola (CustomPainter, Shadery, Animacje) | ⚠️ Ograniczony przez natywne komponenty | ⚠️ Compose Multiplatform jeszcze dojrzewa |
| **Wydajność** | ✅ Kompilacja AOT do ARM, 120fps | ⚠️ JS bridge / JSI, poprawa w 2026 | ✅ Natywne UI, ale podwójna implementacja |
| **Dostępność (a11y)** | ✅ Semantics widget, screen reader, kontrast | ✅ Ulepszone, ale mniej spójne | ⚠️ Ręczna implementacja |
| **Offline-first** | ✅ SQLite (Drift / sqflite), Hive, Isar | ✅ AsyncStorage, ale mniej wydajne | ✅ Room (Android) / CoreData (iOS) — osobno |
| **Ecosystem (2026)** | ✅ Dojrzały, stabilny, duża społeczność | ✅ Stabilny, ale fragmentacja | ⚠️ Mniejsza społeczność, mniej bibliotek UI |
| **Czas implementacji** | ✅ Szybki MVP | ⚠️ Średni | ❌ Dłuższy (podwójne UI) |

### Wniosek
Flutter jest w grudniu 2026 **najbardziej dojrzałą technologią** pozwalającą na stworzenie aplikacji z unikalnym, niegenerycznym interfejsem przy zachowaniu pełnej dostępności i wydajności. Umożliwia łatwe dodanie iOS w przyszłości bez przepisywania kodu.

---

## Architektura aplikacji

```
Lullabay (Flutter 4.x)
├── lib/
│   ├── core/                 # Konfiguracja, stałe, design system
│   ├── data/                 # Modele, repozytoria, źródła danych (PDF, JSON)
│   ├── domain/               # Logika biznesowa, use cases
│   ├── presentation/         # UI (screens, widgets, routing)
│   └── main.dart
├── assets/
│   ├── fonts/                # Fonty (Inter, Playfair Display)
│   ├── images/               # Ilustracje wektorowe (SVG)
│   └── data/                 # Pliki treści (JSON / SQLite init)
├── test/
└── pubspec.yaml
```

---

## Kluczowe biblioteki (Flutter 4.x, grudzień 2026)

| Funkcja | Biblioteka / Technologia | Uzasadnienie |
|---|---|---|
| **State Management** | `riverpod` (v3.x) | Przewidywalne, testowalne, łatwe do skalowania |
| **Routing** | `go_router` (v14.x) | Deklaratywne, wsparcie deep links, animacje przejść |
| **Offline / Baza** | `isar` (NoSQL, szybka) + `sqlite` (Drift) | Isar dla treści, SQLite dla użytkownika (notatki) |
| **HTTP / API** | `dio` (v5.x) | Interceptory, retry, cache |
| **Design System** | Custom widgets (`core/design/`) | Brak generycznych bibliotek UI — wszystko własne |
| **Animacje** | `flutter_animate` + `CustomPainter` | Płynne, naturalne ruchy — ciepły charakter |
| **Dostępność** | `flutter_semantics` + `accessibility_tools` | Pełne wsparcie WCAG 2.1 AA |
| **Testing** | `flutter_test`, `integration_test` | Unit + Widget + Integration |
| **Backend (opcjonalnie)** | Firebase (Firestore + Auth) lub self-hosted (Supabase) | Możliwość synchronizacji danych między urządzeniami |

---

## Argumentacja wyboru — podsumowanie

1. **Cross-platform** — jeden kod dla Android i iOS, co spełnia wymaganie łatwego dodania iOS w późniejszym czasie.
2. **Unikalny UI/UX** — Flutter pozwala na całkowicie customowy design (nie jest ograniczony do natywnych przycisków i list). Możemy stworzyć własny język wizualny.
3. **Dostępność cyfrowa** — natywne wsparcie dla czytników ekranu, kontrastu, dużych przycisków, nawigacji głosowej.
4. **Offline-first** — treść aplikacji (oparta na materiałach z folderu `books/`) może być wbudowana jako zasób lokalny (JSON/SQLite), bez konieczności ciągłego połączenia z internetem.
5. **Wydajność (grudzień 2026)** — Flutter 4.x kompiluje się do natywnego kodu ARM, działa płynnie nawet na starszych urządzeniach Android.
6. **Czytelność** — pełna kontrola nad typografią, odstępami, kontrastem. Możemy zaimplementować czytelny, przyjazny dla oka design.

---

## Zatwierdzenie przez użytkownika
- [ ] Akceptacja **Flutter 4.x** jako głównej technologii
- [ ] Akceptacja architektury (Clean Architecture z Riverpod)
- [ ] Akceptacja bibliotek (Isar, Dio, Go Router)
- [ ] **Decyzja o backendzie: czysto lokalny (offline-first) z opcjonalną synchronizacją w przyszłości (Firebase / Supabase)** — użytkownik zatwierdza lokalną bazę z możliwością rozszerzenia
