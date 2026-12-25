import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import 'package:lullabay/core/design/colors.dart';
import 'package:lullabay/core/design/typography.dart';
import 'package:lullabay/core/utils/support_share_card_export.dart';

/// Lets the user choose, edit, preview, and explicitly share a three-slide
/// support card. Draft text exists only in memory until the screen is closed.
class SupportShareCardScreen extends StatefulWidget {
  final String fallbackLocation;

  const SupportShareCardScreen({
    super.key,
    this.fallbackLocation = '/profil',
  });

  @override
  State<SupportShareCardScreen> createState() => _SupportShareCardScreenState();
}

class _SupportShareCardScreenState extends State<SupportShareCardScreen> {
  static const _templates = <_SupportCardTemplate>[
    _SupportCardTemplate(
      title: 'Podział codziennych zadań',
      slides: [
        SupportShareCardSlide(
          title: 'Najpierw zapytaj',
          body: '„Co dziś odciążyłoby Cię najbardziej?”',
        ),
        SupportShareCardSlide(
          title: 'Wybierz konkretną rzecz',
          body: 'Ustalmy, kto zajmie się jednym zadaniem i kiedy.',
        ),
        SupportShareCardSlide(
          title: 'Wróćmy do planu',
          body: 'Możemy go zmienić, jeśli potrzeby się zmienią.',
        ),
      ],
    ),
    _SupportCardTemplate(
      title: 'Rozmowa bez zgadywania',
      slides: [
        SupportShareCardSlide(
          title: 'Zatrzymajmy się na chwilę',
          body: 'Każda osoba może powiedzieć, jak się dziś czuje.',
        ),
        SupportShareCardSlide(
          title: 'Słuchaj bez poprawiania',
          body:
              'Zapytaj, czy druga osoba chce pomysłów, konkretnego działania czy po prostu obecności.',
        ),
        SupportShareCardSlide(
          title: 'Ustalmy następny krok',
          body: 'Wybierzmy jedną małą rzecz, która jest możliwa dzisiaj.',
        ),
      ],
    ),
    _SupportCardTemplate(
      title: 'Chwila odpoczynku',
      slides: [
        SupportShareCardSlide(
          title: 'Co byłoby teraz pomocne?',
          body: 'Krótka przerwa może wyglądać inaczej dla każdej osoby.',
        ),
        SupportShareCardSlide(
          title: 'Zorganizujmy ją razem',
          body: 'Ustalmy, kto przejmie obowiązki i na jak długo.',
        ),
        SupportShareCardSlide(
          title: 'Bez presji na plan',
          body: 'Jeśli chwila nie wyjdzie, można spróbować później.',
        ),
      ],
    ),
  ];

  late final PageController _previewController;
  late List<List<SupportShareCardSlide>> _drafts;
  late List<TextEditingController> _titleControllers;
  late List<TextEditingController> _bodyControllers;
  int _selectedTemplate = 0;
  int _currentSlide = 0;
  bool _sharing = false;

  @override
  void initState() {
    super.initState();
    _previewController = PageController();
    _drafts = _templates
        .map((template) => List<SupportShareCardSlide>.of(template.slides))
        .toList(growable: false);
    _loadTemplate(0);
  }

  @override
  void dispose() {
    _previewController.dispose();
    for (final controller in _titleControllers) {
      controller.dispose();
    }
    for (final controller in _bodyControllers) {
      controller.dispose();
    }
    super.dispose();
  }

  void _loadTemplate(int index) {
    _titleControllers = _drafts[index]
        .map((slide) => TextEditingController(text: slide.title))
        .toList(growable: false);
    _bodyControllers = _drafts[index]
        .map((slide) => TextEditingController(text: slide.body))
        .toList(growable: false);
  }

  void _selectTemplate(int? index) {
    if (index == null || index == _selectedTemplate || _sharing) return;
    _drafts[_selectedTemplate] = _slides;
    for (final controller in _titleControllers) {
      controller.dispose();
    }
    for (final controller in _bodyControllers) {
      controller.dispose();
    }
    setState(() {
      _selectedTemplate = index;
      _currentSlide = 0;
      _loadTemplate(index);
    });
    _previewController.jumpToPage(0);
  }

  List<SupportShareCardSlide> get _slides => List.generate(
        3,
        (index) => SupportShareCardSlide(
          title: _titleControllers[index].text,
          body: _bodyControllers[index].text,
        ),
        growable: false,
      );

  void _updateDraft(String _) {
    _drafts[_selectedTemplate] = _slides;
    setState(() {});
  }

  Future<void> _share() async {
    if (_sharing) return;
    final slides = _slides;
    if (slides.any((slide) => slide.title.trim().isEmpty || slide.body.trim().isEmpty)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Uzupełnij tytuł i treść każdego slajdu.')),
      );
      return;
    }

    setState(() => _sharing = true);
    try {
      await shareSupportCardPdf(slides: slides);
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Nie udało się przygotować karty do udostępnienia.')),
        );
      }
    } finally {
      if (mounted) setState(() => _sharing = false);
    }
  }

  void _movePreview(int direction) {
    final next = (_currentSlide + direction).clamp(0, 2).toInt();
    if (next == _currentSlide) return;
    _previewController.animateToPage(
      next,
      duration: const Duration(milliseconds: 200),
      curve: Curves.easeOut,
    );
  }

  void _exit() {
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
        title: const Text('Karta dla osoby wspierającej'),
        leading: IconButton(
          tooltip: 'Wróć',
          onPressed: _sharing ? null : _exit,
          icon: const Icon(Icons.arrow_back_rounded),
        ),
      ),
      body: SafeArea(
        top: false,
        child: Column(
          children: [
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(18, 8, 18, 16),
                children: [
                  Text(
                    'Wybierz temat, sprawdź trzy slajdy i popraw ich treść ' +
                        'przed udostępnieniem. Dane profilu ani Dziennika nie są dołączane.',
                    style: LullabayTypography.bodyMedium.copyWith(
                      color: palette.mutedText,
                      height: 1.4,
                    ),
                  ),
                  const SizedBox(height: 14),
                  DropdownButtonFormField<int>(
                    initialValue: _selectedTemplate,
                    decoration: const InputDecoration(
                      labelText: 'Temat karty',
                      border: OutlineInputBorder(),
                    ),
                    items: [
                      for (var index = 0; index < _templates.length; index++)
                        DropdownMenuItem(
                          value: index,
                          child: Text(_templates[index].title),
                        ),
                    ],
                    onChanged: _sharing ? null : _selectTemplate,
                  ),
                  const SizedBox(height: 16),
                  SizedBox(
                    height: 220,
                    child: PageView.builder(
                      controller: _previewController,
                      itemCount: 3,
                      onPageChanged: (index) =>
                          setState(() => _currentSlide = index),
                      itemBuilder: (context, index) => _SlidePreview(
                        slideNumber: index + 1,
                        title: _titleControllers[index].text,
                        body: _bodyControllers[index].text,
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      IconButton.outlined(
                        tooltip: 'Poprzedni slajd',
                        onPressed: _currentSlide == 0
                            ? null
                            : () => _movePreview(-1),
                        icon: const Icon(Icons.chevron_left_rounded),
                      ),
                      Semantics(
                        liveRegion: true,
                        child: Text('Slajd ${_currentSlide + 1} z 3'),
                      ),
                      IconButton.outlined(
                        tooltip: 'Następny slajd',
                        onPressed: _currentSlide == 2
                            ? null
                            : () => _movePreview(1),
                        icon: const Icon(Icons.chevron_right_rounded),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  TextField(
                    controller: _titleControllers[_currentSlide],
                    maxLength: 70,
                    textCapitalization: TextCapitalization.sentences,
                    decoration: const InputDecoration(
                      labelText: 'Tytuł slajdu',
                      border: OutlineInputBorder(),
                    ),
                    onChanged: _updateDraft,
                  ),
                  const SizedBox(height: 8),
                  TextField(
                    controller: _bodyControllers[_currentSlide],
                    maxLength: 280,
                    minLines: 2,
                    maxLines: 4,
                    textCapitalization: TextCapitalization.sentences,
                    decoration: const InputDecoration(
                      labelText: 'Treść slajdu',
                      border: OutlineInputBorder(),
                    ),
                    onChanged: _updateDraft,
                  ),
                  Text(
                    'Wybierz każdy slajd, by sprawdzić podgląd i wprowadzić własne poprawki.',
                    style: LullabayTypography.labelSmall.copyWith(
                      color: palette.mutedText,
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(18, 8, 18, 14),
              child: SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  onPressed: _sharing ? null : _share,
                  icon: _sharing
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.ios_share_rounded),
                  label: Text(_sharing ? 'Przygotowuję kartę…' : 'Udostępnij 3 slajdy'),
                  style: FilledButton.styleFrom(
                    minimumSize: const Size.fromHeight(54),
                    backgroundColor: palette.leaf,
                    foregroundColor: palette.cream,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SupportCardTemplate {
  final String title;
  final List<SupportShareCardSlide> slides;

  const _SupportCardTemplate({required this.title, required this.slides});
}

class _SlidePreview extends StatelessWidget {
  final int slideNumber;
  final String title;
  final String body;

  const _SlidePreview({
    required this.slideNumber,
    required this.title,
    required this.body,
  });

  @override
  Widget build(BuildContext context) {
    final palette = context.lullabayColors;
    return Semantics(
      label: 'Podgląd slajdu $slideNumber z 3',
      child: Container(
        width: double.infinity,
        margin: const EdgeInsets.symmetric(horizontal: 2),
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: palette.cream,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: palette.sage.withOpacity(0.45)),
        ),
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'LULLABAY · ${slideNumber.toString()} / 3',
                style: LullabayTypography.labelSmall.copyWith(
                  color: palette.leaf,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 12),
              Text(
                title,
                style: LullabayTypography.displayLarge.copyWith(
                  color: palette.charcoal,
                  fontSize: 22,
                  height: 1.15,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                body,
                style: LullabayTypography.bodyMedium.copyWith(
                  color: palette.charcoal,
                  fontSize: 16,
                  height: 1.35,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
