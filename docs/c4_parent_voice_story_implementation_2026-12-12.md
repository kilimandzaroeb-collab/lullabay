# C4 — Ręczna bajka głosem rodzica

**Status:** zaimplementowano pierwszy lokalny wycinek. Nie potwierdzano działania mikrofonu ani odtwarzania na urządzeniu.

## Zatwierdzony zakres

- Rodzic wpisuje tytuł oraz własny tekst albo tekst, którego ma prawo użyć, potwierdza to i samodzielnie nagrywa całą narrację.
- Brak TTS, klonowania głosu, rozpoznawania treści i wysyłania tekstu lub audio do usługi sieciowej.
- Przed startem użytkownik świadomie naciska przycisk nagrywania; dopiero wtedy pakiet nagrywający sprawdza/prosi o uprawnienie mikrofonu.
- Można wstrzymać/wznowić, zatrzymać i zapisać, odsłuchać, usunąć nagranie wraz z tekstem albo rozpocząć jawny eksport.
- Niezapisany take jest odrzucany po opuszczeniu ekranu lub przejściu aplikacji w tło; aplikacja nie nagrywa w tle.
- Eksport ma osobne potwierdzenie i otwiera systemowy arkusz udostępniania. Aplikacja sama niczego nie wysyła; po wybraniu aplikacji/odbiorcy kopia może opuścić Lullabay.

## Przechowywanie

`ParentVoiceStoryRepository` zapisuje indeks JSON w wersji 1 oraz pliki `.m4a` w katalogu aplikacji uzyskanym przez `getApplicationDocumentsDirectory()`, podfolderze `parent_voice_stories`. Nazwy plików są ograniczone do bezpiecznego wzorca, indeks jest aktualizowany przez plik tymczasowy, a ścieżki audio nie pochodzą z dowolnego tekstu użytkownika. Każdy rekord zawiera tekst podany przez użytkownika i metadane nagrania.

Nagranie używa AAC-LC, mono, 44,1 kHz i 64 kbit/s. Odtwarzanie korzysta z lokalnego pliku. Eksport przekazuje tylko audio przez wybraną przez użytkownika integrację systemową; tekst bajki nie jest dołączany do eksportu.

## Konfiguracja platform

- **Android:** jawne `RECORD_AUDIO` w `android/app/src/main/AndroidManifest.xml`; żądanie runtime jest wywoływane z akcji „Rozpocznij nagrywanie”. Nie włączono usługi nagrywania w tle.
- **macOS:** `NSMicrophoneUsageDescription` w `macos/Runner/Info.plist` i `com.apple.security.device.audio-input` w entitlements Debug/Profile oraz Release.
- **Windows:** plugin `record` ma natywną implementację, ale pełna funkcja jest obecnie wyłączona, bo projekt nie dołącza implementacji `just_audio` dla Windows. W scaffoldzie nie ma dodatkowego manifestowego uprawnienia mikrofonu.
- **Linux:** pełna funkcja jest obecnie wyłączona. Sam plugin `record_linux` wymaga systemowych `parecord`, `pactl` i `ffmpeg` oraz PulseAudio lub PipeWire-Pulse, a `share_plus` nie obsługuje eksportu plików na Linuxie.
- **Web:** funkcja jest wyłączona. Nie ma tu trwałego, zweryfikowanego lokalnego magazynu nagrań; webowy stub nie zapisuje blobów.
- **iOS:** repozytorium nie ma scaffolda `ios/`, więc nie dodano konfiguracji mikrofonu dla iOS i nie deklaruje się obsługi tej platformy.

## Weryfikacja i ograniczenia

Ukierunkowane testy C4: 3 testy modelu, 5 testów repozytorium oraz 1 test widgetu — wszystkie przeszły (`flutter test --no-pub --concurrency=1`). Widget potwierdza, że rozpoczęcie jest zablokowane do czasu wpisania treści i zaznaczenia potwierdzenia praw do tekstu.

Nie wykonano nagrania, odsłuchu ani eksportu na urządzeniu. Próby pełnej analizy statycznej, kompilacji web i istniejącego testu widgetowego aplikacji przekroczyły limity czasu w środowisku; nie są zaliczone ani niezaliczone. Sprawdzenie konfiguracji i testy jednostkowe nie zastępują testu runtime. Szczególnie do sprawdzenia na Androidzie pozostają rzeczywista zgoda/odmowa mikrofonu, utworzenie pliku AAC-LC, odsłuch, usunięcie i otwarcie systemowego arkusza.
