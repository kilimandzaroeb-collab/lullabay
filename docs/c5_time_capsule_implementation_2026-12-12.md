# C5 — Skrzynka czasu: pierwszy lokalny wycinek

**Stan:** interfejs i lokalny przepływ zaimplementowane; testy jednostkowe przechodzą. Widget testu, pełna analiza statyczna i weryfikacja runtime pozostają niepotwierdzone.

## Zakres

- Użytkownik może utworzyć i edytować lokalny list: tytuł, treść i opcjonalną etykietę adresata.
- Termin można wybrać jako za rok, pięć albo osiemnaście lat lub wskazać własną datę i godzinę. Nowy list musi mieć termin w przyszłości; istniejący list można poprawić po terminie bez przestawiania daty.
- Lista pokazuje termin i skrót treści; osobny podgląd prezentuje pełną treść.
- Usunięcie wymaga potwierdzenia. Aplikacja usuwa lokalny rekord i próbuje anulować odpowiadające mu powiadomienie.
- Eksport ma osobny ekran potwierdzenia, po którym otwierany jest systemowy arkusz udostępniania tekstu listu. Lullabay sama nie wysyła listu. Użytkownik decyduje, czy wybierze aplikację lub odbiorcę; odbiorca może dalej zapisać albo przekazać kopię.
- Etykieta adresata nie jest kontaktem i nie steruje wysyłką.

## Lokalny zapis i prywatność

`TimeCapsuleLetterRepository` wybiera implementację IO albo stub. Na platformach IO rekordy są zapisywane jako indeks JSON w `getApplicationDocumentsDirectory()/time_capsule_letters/letters.json`. Indeks jest zapisywany przez plik tymczasowy; błędny JSON lub rekord powoduje błąd odczytu, a nie ciche zastąpienie pustym indeksem. Wersja magazynu to 1. W przeglądarce ta funkcja nie udaje trwałego zapisu — pokazuje ekran informacyjny.

Treść **nie jest szyfrowana przez tę funkcję**. Nie dodano chmury, konta, synchronizacji ani eksportu do Google Calendar/Drive. Żaden list ani jego treść nie jest wysyłany automatycznie.

## Opcjonalne przypomnienie

- Pierwszy wycinek oferuje lokalne, jednorazowe powiadomienie wyłącznie na Androidzie. Inne platformy IO nadal mogą przechowywać i przeglądać listy, ale ekran nie obiecuje planowania powiadomień.
- Android pyta o zgodę dopiero po świadomym włączeniu przełącznika. Odmowa zgody nie blokuje lokalnego zapisu.
- Zdarzenie planowane jest w lokalnej strefie czasu przez istniejącą `CalendarNotificationService` z `inexactAllowWhileIdle`. Po otwarciu Skrzynki próba synchronizuje przyszłe przypomnienia z lokalnymi zapisami.
- Tytuł to `Lullabay`, treść to `Masz przypomnienie w Lullabay.`; payload, treść i etykieta listu nie trafiają do powiadomienia. Powiadomienie jest ciche, prywatne i może być opóźnione albo nie pojawić się. To nie jest doręczenie listu ani gwarancja jego odczytania. Odinstalowanie aplikacji, ograniczenia systemu i uprawnienia mogą przerwać długoterminowe przypomnienie.

## Pliki i testy

Implementacja: `lib/data/models/time_capsule_letter.dart`, `lib/data/repositories/time_capsule_letter_repository*.dart`, `lib/data/services/time_capsule_letter_export_service.dart`, rozszerzenie `lib/data/services/calendar_notification_service.dart`, `lib/presentation/screens/time_capsule_screen.dart`, trasa `/skrzynka-czasu` i wejście z Profilu.

`dart format` zakończył się sukcesem dla 14 plików Dart. Ukierunkowane testy jednostkowe po ostatnich zmianach przeszły: 3 modelu, 4 repozytorium, 1 formatowania eksportu oraz 9 testów istniejącej usługi powiadomień (łącznie 17). Widget test obejmuje walidację formularza, lokalną kartę listu, edycję i potwierdzone usuwanie, ale nie uzyskał wyniku: próba Flutter test zakończyła się błędem wewnętrznym kompilatora po 360 s, a kolejna szczegółowa próba zatrzymała się podczas kompilowania listenera i przekroczyła limit 240 s. Ukierunkowane `flutter analyze` wcześniej przekroczyło limit 360 s; późniejsza ukierunkowana próba `dart analyze` dla ekranu i integracji również przekroczyła 180 s bez wyniku. Nie traktujemy tych prób jako czystej analizy.

Nie przeprowadzono testu na Androidzie. Przed deklaracją działania runtime trzeba sprawdzić zgodę/odmowę powiadomień, termin i strefę czasu, restart urządzenia, anulowanie przy usunięciu, działanie arkusza udostępniania oraz upływ terminu. Sukces testów jednostkowych nie potwierdza rzeczywistego dostarczenia powiadomienia ani systemowego eksportu.
