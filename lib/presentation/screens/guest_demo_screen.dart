import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import 'package:lullabay/core/design/colors.dart';
import 'package:lullabay/core/design/typography.dart';

/// A read-only three-page showcase. All displayed values are synthetic and
/// the screen deliberately does not read or write profile and care-log data.
class GuestDemoScreen extends StatefulWidget {
  final String fallbackLocation;

  const GuestDemoScreen({
    super.key,
    this.fallbackLocation = '/onboarding',
  });

  @override
  State<GuestDemoScreen> createState() => _GuestDemoScreenState();
}

class _GuestDemoScreenState extends State<GuestDemoScreen> {
  static const _pages = <_GuestDemoPageData>[
    _GuestDemoPageData(
      icon: Icons.menu_book_rounded,
      eyebrow: 'WIEDZA',
      title: 'Odkrywaj w swoim tempie',
      description:
          'Przykładowy kafel: „Sen dziecka”. W katalogu Wiedza można spokojnie przeglądać materiały i wybrać temat.',
    ),
    _GuestDemoPageData(
      icon: Icons.edit_note_rounded,
      eyebrow: 'DZIENNIK',
      title: 'Zapisuj tylko to, co chcesz',
      description:
          'Przykładowy wpis: „Karmienie · dziś o 10:30”. To syntetyczne dane demonstracyjne — niczego nie zapisujemy.',
    ),
    _GuestDemoPageData(
      icon: Icons.tune_rounded,
      eyebrow: 'USTAWIENIA',
      title: 'Dostosuj aplikację do siebie',
      description:
          'Możesz wybrać wygląd i zdecydować o powiadomieniach. Ten pokaz niczego nie zmienia w ustawieniach urządzenia.',
    ),
  ];

  late final PageController _pageController;
  int _currentPage = 0;

  @override
  void initState() {
    super.initState();
    _pageController = PageController();
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  void _nextPage() {
    if (_currentPage == _pages.length - 1) {
      _exitDemo();
      return;
    }
    _pageController.nextPage(
      duration: const Duration(milliseconds: 220),
      curve: Curves.easeOut,
    );
  }

  void _exitDemo() {
    if (context.canPop()) {
      context.pop();
    } else {
      context.go(widget.fallbackLocation);
    }
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.lullabayColors;
    return Scaffold(
      backgroundColor: palette.sand,
      appBar: AppBar(
        backgroundColor: palette.sand,
        leading: IconButton(
          tooltip: 'Zakończ pokaz',
          onPressed: _exitDemo,
          icon: const Icon(Icons.close_rounded),
        ),
        title: const Text('Pokaz dla bliskiej osoby'),
      ),
      body: SafeArea(
        top: false,
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 4, 24, 12),
              child: Column(
                children: [
                  Semantics(
                    liveRegion: true,
                    label: 'Ekran ${_currentPage + 1} z ${_pages.length}',
                    child: LinearProgressIndicator(
                      value: (_currentPage + 1) / _pages.length,
                      minHeight: 6,
                      borderRadius: BorderRadius.circular(8),
                      backgroundColor: palette.sage.withOpacity(0.35),
                      color: palette.leaf,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Ekran ${_currentPage + 1} z ${_pages.length}',
                    style: LullabayTypography.labelSmall.copyWith(
                      color: palette.mutedText,
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: PageView.builder(
                controller: _pageController,
                itemCount: _pages.length,
                onPageChanged: (index) => setState(() => _currentPage = index),
                itemBuilder: (context, index) => _DemoPage(data: _pages[index]),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 8, 24, 20),
              child: Column(
                children: [
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: palette.cream,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: palette.sage.withOpacity(0.4)),
                    ),
                    child: Text(
                      'Pokaz używa wyłącznie przykładowych danych. Nie odczytuje profilu i niczego nie zapisuje.',
                      textAlign: TextAlign.center,
                      style: LullabayTypography.labelSmall.copyWith(
                        color: palette.mutedText,
                        height: 1.4,
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton.icon(
                      onPressed: _nextPage,
                      icon: Icon(
                        _currentPage == _pages.length - 1
                            ? Icons.check_rounded
                            : Icons.arrow_forward_rounded,
                      ),
                      label: Text(
                        _currentPage == _pages.length - 1
                            ? 'Zakończ pokaz'
                            : 'Następny ekran',
                      ),
                      style: FilledButton.styleFrom(
                        minimumSize: const Size.fromHeight(56),
                        backgroundColor: palette.leaf,
                        foregroundColor: palette.cream,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _GuestDemoPageData {
  final IconData icon;
  final String eyebrow;
  final String title;
  final String description;

  const _GuestDemoPageData({
    required this.icon,
    required this.eyebrow,
    required this.title,
    required this.description,
  });
}

class _DemoPage extends StatelessWidget {
  final _GuestDemoPageData data;

  const _DemoPage({required this.data});

  @override
  Widget build(BuildContext context) {
    final palette = context.lullabayColors;
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(24, 20, 24, 24),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.fromLTRB(22, 28, 22, 28),
        decoration: BoxDecoration(
          color: palette.cream,
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: palette.sage.withOpacity(0.38)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 76,
              height: 76,
              decoration: BoxDecoration(
                color: palette.sage.withOpacity(0.34),
                shape: BoxShape.circle,
              ),
              child: Icon(data.icon, size: 38, color: palette.leaf),
            ),
            const SizedBox(height: 24),
            Text(
              data.eyebrow,
              style: LullabayTypography.labelSmall.copyWith(
                color: palette.leaf,
                fontWeight: FontWeight.w700,
                letterSpacing: 1.1,
              ),
            ),
            const SizedBox(height: 10),
            Text(
              data.title,
              style: LullabayTypography.displayLarge.copyWith(
                color: palette.charcoal,
                fontSize: 30,
                height: 1.15,
              ),
            ),
            const SizedBox(height: 18),
            Text(
              data.description,
              style: LullabayTypography.bodyMedium.copyWith(
                color: palette.charcoal,
                fontSize: 19,
                height: 1.5,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
