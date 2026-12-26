import 'package:flutter/material.dart';

import 'package:lullabay/core/design/colors.dart';
import 'package:lullabay/core/design/typography.dart';
import 'package:lullabay/domain/models/b6_shared_task.dart';

/// Owner-side B6 task composer. Link generation intentionally remains disabled
/// until the Firebase project, App Check, and production link domain exist.
class B6TaskShareScreen extends StatefulWidget {
  const B6TaskShareScreen({super.key});

  @override
  State<B6TaskShareScreen> createState() => _B6TaskShareScreenState();
}

class _B6TaskShareScreenState extends State<B6TaskShareScreen> {
  late final List<TextEditingController> _controllers = List.generate(
    B6TaskDraftValidator.taskCount,
    (_) => TextEditingController(),
  );

  List<String> get _taskTexts =>
      _controllers.map((controller) => controller.text).toList(growable: false);

  @override
  void dispose() {
    for (final controller in _controllers) {
      controller.dispose();
    }
    super.dispose();
  }

  Future<void> _chooseSuggestion(int taskIndex) async {
    final selected = await showModalBottomSheet<String>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (context) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Wybierz propozycję',
                style: LullabayTypography.displayLarge.copyWith(fontSize: 22),
              ),
              const SizedBox(height: 8),
              const Text('Możesz ją zmienić przed udostępnieniem.'),
              const SizedBox(height: 12),
              Flexible(
                child: ListView.separated(
                  shrinkWrap: true,
                  itemCount: b6TaskSuggestions.length,
                  separatorBuilder: (_, __) => const Divider(height: 1),
                  itemBuilder: (context, index) => ListTile(
                    leading: const Icon(Icons.add_task_outlined),
                    title: Text(b6TaskSuggestions[index]),
                    onTap: () => Navigator.of(context).pop(
                      b6TaskSuggestions[index],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
    if (!mounted || selected == null) return;
    setState(() => _controllers[taskIndex].text = selected);
  }

  Future<void> _showPreview() async {
    final tasks = _taskTexts;
    final errors = B6TaskDraftValidator.validate(tasks);
    final valid = errors.length == B6TaskDraftValidator.taskCount &&
        errors.every((error) => error == null);
    final palette = context.lullabayColors;

    await showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (context) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'Podgląd przed udostępnieniem',
                  style: LullabayTypography.displayLarge.copyWith(
                    fontSize: 22,
                    color: palette.leaf,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'Osoba bez konta zobaczy wyłącznie te trzy zadania. Będzie mogła oznaczyć każde jako zrobione lub pominięte i dodać krótką notatkę.',
                  style: LullabayTypography.labelSmall.copyWith(
                    color: palette.mutedText,
                    height: 1.45,
                  ),
                ),
                const SizedBox(height: 16),
                for (var index = 0; index < tasks.length; index++) ...[
                  Container(
                    width: double.infinity,
                    margin: const EdgeInsets.only(bottom: 10),
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: palette.cream,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: errors[index] == null
                            ? palette.sage.withOpacity(0.45)
                            : palette.border,
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Zadanie ${index + 1}',
                          style: LullabayTypography.labelSmall.copyWith(
                            color: palette.mutedText,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 5),
                        Text(
                          tasks[index].trim().isEmpty
                              ? 'Jeszcze nie wpisano zadania'
                              : tasks[index].trim(),
                          style: LullabayTypography.bodyMedium.copyWith(
                            color: palette.charcoal,
                          ),
                        ),
                        if (errors[index] != null) ...[
                          const SizedBox(height: 5),
                          Text(
                            errors[index]!,
                            style: LullabayTypography.labelSmall.copyWith(
                              color: Theme.of(context).colorScheme.error,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
                const SizedBox(height: 4),
                Text(
                  'Poza zadaniami, ich statusami i notatkami aplikacja nie przekaże profilu, kalendarza ani Dziennika zdrowia. Po uruchomieniu B6 tekst będzie przechowywany w Firestore — nie jest to E2EE.',
                  style: LullabayTypography.labelSmall.copyWith(
                    color: palette.mutedText,
                    height: 1.4,
                  ),
                ),
                const SizedBox(height: 16),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    onPressed: () => Navigator.of(context).pop(),
                    child: Text(valid ? 'Zamknij podgląd' : 'Wróć do edycji'),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildTaskCard(int index) {
    final palette = context.lullabayColors;
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: palette.cream,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: palette.sage.withOpacity(0.38)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Zadanie ${index + 1}',
            style: LullabayTypography.bodyMedium.copyWith(
              fontWeight: FontWeight.w700,
              color: palette.charcoal,
            ),
          ),
          const SizedBox(height: 8),
          TextField(
            controller: _controllers[index],
            maxLength: B6TaskDraftValidator.maxTaskLength,
            maxLines: 2,
            minLines: 1,
            textCapitalization: TextCapitalization.sentences,
            decoration: InputDecoration(
              hintText: 'Wpisz krótkie, konkretne zadanie',
              filled: true,
              fillColor: palette.sand,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: BorderSide(color: palette.border),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: BorderSide(color: palette.border),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: BorderSide(color: palette.leaf, width: 1.5),
              ),
              counterStyle: LullabayTypography.labelSmall.copyWith(
                color: palette.mutedText,
              ),
            ),
          ),
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton.icon(
              onPressed: () => _chooseSuggestion(index),
              icon: const Icon(Icons.lightbulb_outline_rounded, size: 18),
              label: const Text('Wybierz propozycję'),
              style: TextButton.styleFrom(foregroundColor: palette.leaf),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.lullabayColors;
    return Scaffold(
      backgroundColor: palette.sand,
      appBar: AppBar(
        title: const Text('Trzy zadania'),
        backgroundColor: palette.sand,
        foregroundColor: palette.charcoal,
        elevation: 0,
      ),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 20),
                children: [
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(18),
                    decoration: BoxDecoration(
                      color: palette.cream,
                      borderRadius: BorderRadius.circular(22),
                      border: Border.all(
                        color: palette.sage.withOpacity(0.38),
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(
                          Icons.volunteer_activism_outlined,
                          color: palette.leaf,
                          size: 28,
                        ),
                        const SizedBox(height: 10),
                        Text(
                          'Przygotuj zakres przed wysłaniem',
                          style: LullabayTypography.displayLarge.copyWith(
                            fontSize: 21,
                            color: palette.leaf,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'Wybierz edytowalne propozycje albo wpisz własne zadania. Zobaczysz podgląd, zanim powstanie link.',
                          style: LullabayTypography.labelSmall.copyWith(
                            color: palette.mutedText,
                            height: 1.45,
                          ),
                        ),
                        const SizedBox(height: 12),
                        Text(
                          'Udostępniaj tylko treści, które chcesz przekazać. Nie wpisuj danych medycznych ani szczegółów profilu. Po uruchomieniu B6 zadania i notatki będą przechowywane w Firebase bez E2EE.',
                          style: LullabayTypography.labelSmall.copyWith(
                            color: palette.charcoal,
                            height: 1.45,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 18),
                  for (var index = 0; index < _controllers.length; index++)
                    _buildTaskCard(index),
                  const SizedBox(height: 4),
                  OutlinedButton.icon(
                    onPressed: _showPreview,
                    icon: const Icon(Icons.visibility_outlined),
                    label: const Text('Sprawdź podgląd i zakres'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: palette.leaf,
                      minimumSize: const Size.fromHeight(50),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: palette.cream.withOpacity(0.75),
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(color: palette.border),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Tworzenie linku jeszcze wyłączone',
                          style: LullabayTypography.bodyMedium.copyWith(
                            fontWeight: FontWeight.w700,
                            color: palette.charcoal,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          'Nie tworzę atrapowego ani lokalnego linku. Firebase Functions, Firestore i domena do zweryfikowanego linku aplikacji nie są jeszcze skonfigurowane.',
                          style: LullabayTypography.labelSmall.copyWith(
                            color: palette.mutedText,
                            height: 1.45,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 14),
              decoration: BoxDecoration(
                color: palette.sand,
                border: Border(top: BorderSide(color: palette.border)),
              ),
              child: FilledButton.icon(
                onPressed: null,
                icon: const Icon(Icons.link_rounded),
                label: const Text('Utwórz link — niedostępne'),
                style: FilledButton.styleFrom(
                  minimumSize: const Size.fromHeight(52),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
