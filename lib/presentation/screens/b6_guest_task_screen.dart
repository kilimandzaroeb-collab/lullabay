import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'package:lullabay/core/design/colors.dart';
import 'package:lullabay/core/design/typography.dart';

/// Accountless entry point for the prototype B6 app link.
/// The token is deliberately never rendered or logged. Until Firebase and a
/// verified production domain are configured, no token is exchanged or accepted.
class B6GuestTaskScreen extends StatelessWidget {
  final String? inviteToken;

  const B6GuestTaskScreen({super.key, this.inviteToken});

  @override
  Widget build(BuildContext context) {
    final palette = context.lullabayColors;
    final hasToken = inviteToken != null && inviteToken!.isNotEmpty;
    return PopScope<Object?>(
      canPop: false,
      child: Scaffold(
        backgroundColor: palette.sand,
        appBar: AppBar(
          automaticallyImplyLeading: false,
          title: const Text('Zadania dla mnie'),
          backgroundColor: palette.sand,
          foregroundColor: palette.charcoal,
          elevation: 0,
          actions: [
            IconButton(
              tooltip: 'Zamknij',
              onPressed: SystemNavigator.pop,
              icon: const Icon(Icons.close_rounded),
            ),
          ],
        ),
        body: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 520),
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(22),
                  decoration: BoxDecoration(
                    color: palette.cream,
                    borderRadius: BorderRadius.circular(24),
                    border: Border.all(
                      color: palette.sage.withOpacity(0.4),
                    ),
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(
                        hasToken ? Icons.link_off_rounded : Icons.link_rounded,
                        size: 30,
                        color: palette.leaf,
                      ),
                      const SizedBox(height: 14),
                      Text(
                        hasToken ? 'Link nie jest jeszcze aktywny' : 'Brakuje kodu zaproszenia',
                        style: LullabayTypography.displayLarge.copyWith(
                          fontSize: 22,
                          color: palette.leaf,
                        ),
                      ),
                      const SizedBox(height: 10),
                      Text(
                        hasToken
                            ? 'Ograniczony widok gościa jest przygotowany, ale serwer Firebase nie został jeszcze skonfigurowany. Nie wpisuj tutaj kodu i poproś właściciela o nowy link po uruchomieniu tej funkcji.'
                            : 'Otwórz pełny link z zaproszeniem. Nie udostępnia on profilu, kalendarza ani Dziennika zdrowia.',
                        style: LullabayTypography.labelSmall.copyWith(
                          color: palette.mutedText,
                          height: 1.5,
                        ),
                      ),
                      const SizedBox(height: 18),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: palette.sand,
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: Text(
                          'Ten ekran nie wczytuje danych z profilu, kalendarza ani Dziennika zdrowia. W tej wersji nie realizuje ani nie zapisuje zaproszenia.',
                          style: LullabayTypography.labelSmall.copyWith(
                            color: palette.charcoal,
                            height: 1.45,
                          ),
                        ),
                      ),
                      const SizedBox(height: 20),
                      SizedBox(
                        width: double.infinity,
                        child: FilledButton.icon(
                          onPressed: SystemNavigator.pop,
                          icon: const Icon(Icons.close_rounded),
                          label: const Text('Zamknij ekran gościa'),
                          style: FilledButton.styleFrom(
                            minimumSize: const Size.fromHeight(50),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
