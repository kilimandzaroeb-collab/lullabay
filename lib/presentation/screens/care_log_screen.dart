import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:lullabay/core/design/colors.dart';
import 'package:lullabay/core/design/illustrations.dart';
import 'package:lullabay/core/design/night_feeding_theme.dart';
import 'package:lullabay/core/design/typography.dart';
import 'package:lullabay/core/providers/care_entry_provider.dart';
import 'package:lullabay/core/providers/gentle_feedback_provider.dart';
import 'package:lullabay/core/providers/profile_providers.dart';
import 'package:lullabay/core/services/android_speech_recognition_service.dart';
import 'package:lullabay/core/settings/gentle_feedback_preference.dart';
import 'package:lullabay/core/utils/feeding_voice_command_parser.dart';
import 'package:lullabay/data/models/care_entry.dart';
import 'package:lullabay/domain/use_cases/pregnancy_calculator.dart';
import 'package:lullabay/presentation/widgets/route_back_button.dart';

/// Private care logs stored on the current device. The screen intentionally
/// contains no diagnostic, developmental scoring, or feeding-intake estimate.
class CareLogScreen extends ConsumerStatefulWidget {
  final CareEntryType? initialType;

  const CareLogScreen({super.key, this.initialType});

  @override
  ConsumerState<CareLogScreen> createState() => _CareLogScreenState();
}

class _CareLogScreenState extends ConsumerState<CareLogScreen> {
  CareEntryType? _filter;
  bool _voiceEntryInProgress = false;
  bool _voicePrivacyNoticeShown = false;

  bool get _supportsAndroidVoiceInput =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  @override
  void initState() {
    super.initState();
    final initialType = widget.initialType;
    if (initialType != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _editEntry(type: initialType);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final entriesAsync = ref.watch(careEntriesProvider);
    final entries = entriesAsync.asData?.value ?? const <CareEntry>[];

    return Scaffold(
      backgroundColor: context.lullabayColors.sand,
      appBar: AppBar(
        automaticallyImplyLeading: false,
        leading: const RouteBackButton(fallbackLocation: '/'),
        backgroundColor: context.lullabayColors.sand,
        foregroundColor: context.lullabayColors.clay,
        title: Text(
          'Dziennik opieki',
          style: LullabayTypography.displayLarge.copyWith(
            fontSize: 22,
            color: context.lullabayColors.charcoal,
          ),
        ),
        actions: [
          IconButton(
            tooltip: 'Album wspomnień',
            onPressed: () => context.push('/album-wspomnien'),
            icon: const Icon(Icons.photo_album_outlined),
          ),
          IconButton(
            tooltip: 'Wybierz wpisy do PDF',
            onPressed: () => context.push('/opieka/os-czasu'),
            icon: const Icon(Icons.ios_share_outlined),
          ),
          PopupMenuButton<String>(
            tooltip: 'Więcej opcji',
            onSelected: (value) {
              if (value == 'delete_all') _deleteAll();
            },
            itemBuilder: (context) => [
              PopupMenuItem<String>(
                value: 'delete_all',
                enabled: entries.isNotEmpty,
                child: const Text('Usuń wszystkie wpisy'),
              ),
            ],
          ),
        ],
      ),
      body: entriesAsync.when(
        data: _buildContent,
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, stackTrace) => Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.error_outline, color: context.lullabayColors.clay),
                const SizedBox(height: 8),
                const Text('Nie udało się wczytać dziennika.'),
                TextButton(
                  onPressed: () => ref.invalidate(careEntriesProvider),
                  child: const Text('Spróbuj ponownie'),
                ),
              ],
            ),
          ),
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _chooseEntryType,
        backgroundColor: context.lullabayColors.clay,
        foregroundColor: context.lullabayColors.cream,
        icon: const Icon(Icons.add),
        label: const Text('Dodaj wpis'),
      ),
    );
  }

  Widget _buildContent(List<CareEntry> entries) {
    final visibleEntries = _filter == null
        ? entries
        : entries.where((entry) => entry.type == _filter).toList();
    final latestFeeding = _latestFeeding(entries);

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 100),
      children: [
        _InfoCard(
          icon: Icons.lock_outline,
          title: 'Twoje wpisy, Twoja decyzja',
          message:
              'Zapisy są dobrowolne i przechowywane na tym urządzeniu. '
              'Możesz je edytować i usuwać; do PDF wybierasz tylko wpisy '
              'zdrowotne w osobnej osi czasu. Dziennik nie diagnozuje ani nie '
              'ocenia dziecka.',
        ),
        if (_supportsAndroidVoiceInput) ...[
          const SizedBox(height: 10),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: context.lullabayColors.cream,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: context.lullabayColors.border),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Prywatna mapa wspomnień',
                  style: LullabayTypography.bodyMedium.copyWith(
                    color: context.lullabayColors.charcoal,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Dodaj ręcznie miejsce ważnego wspomnienia. Lokalizacja urządzenia jest opcjonalna i odczytywana dopiero po dotknięciu; mapa online wymaga osobnego włączenia.',
                  style: LullabayTypography.labelSmall.copyWith(
                    color: context.lullabayColors.mutedText,
                    height: 1.4,
                  ),
                ),
                const SizedBox(height: 10),
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton.icon(
                    onPressed: () => context.push('/opieka/mapa-wspomnien'),
                    icon: const Icon(Icons.map_outlined),
                    label: const Text('Otwórz mapę wspomnień'),
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size.fromHeight(48),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
        const SizedBox(height: 10),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: context.lullabayColors.cream,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: context.lullabayColors.border),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Oś czasu dla lekarza',
                style: LullabayTypography.bodyMedium.copyWith(
                  color: context.lullabayColors.charcoal,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                'Wybierz własne wpisy o badaniach, wizytach, objawach i lekach. Przed udostępnieniem zobaczysz pełny PDF.',
                style: LullabayTypography.labelSmall.copyWith(
                  color: context.lullabayColors.mutedText,
                  height: 1.4,
                ),
              ),
              const SizedBox(height: 10),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  onPressed: () => context.push('/opieka/os-czasu'),
                  icon: const Icon(Icons.timeline_rounded),
                  label: const Text('Otwórz oś czasu'),
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size.fromHeight(48),
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 10),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: context.lullabayColors.cream,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: context.lullabayColors.border),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Porównanie własnych wpisów',
                style: LullabayTypography.bodyMedium.copyWith(
                  color: context.lullabayColors.charcoal,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                'Porównaj swoje wpisy o karmieniu, śnie lub pieluchach z wpisami z poprzedniego miesiąca. Bez norm, ocen i porównywania z innymi.',
                style: LullabayTypography.labelSmall.copyWith(
                  color: context.lullabayColors.mutedText,
                  height: 1.4,
                ),
              ),
              const SizedBox(height: 10),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  onPressed: () => context.push('/opieka/porownanie'),
                  icon: const Icon(Icons.calendar_month_outlined),
                  label: const Text('Porównaj miesiące'),
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size.fromHeight(48),
                  ),
                ),
              ),
            ],
          ),
        ),
        if (_supportsAndroidVoiceInput) ...[
          const SizedBox(height: 10),
          const _InfoCard(
            icon: Icons.mic_none_outlined,
            title: 'Głosowe dodanie wpisu',
            message:
                'Mikrofon uruchamia się wyłącznie po Twoim dotknięciu; Lullabay nie nasłuchuje w tle. '
                'Systemowa usługa Androida może przetwarzać dźwięk według własnych zasad. '
                'Tekst pojawi się jako edytowalny szkic. Wpis zapisze się dopiero po Twoim '
                'potwierdzeniu; rozpoznany tekst dołączysz jako notatkę tylko po zaznaczeniu tej opcji.',
          ),
          const SizedBox(height: 8),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              onPressed: _voiceEntryInProgress ? null : _startVoiceFeedingEntry,
              icon: _voiceEntryInProgress
                  ? const SizedBox.square(
                      dimension: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.mic_none_outlined),
              label: Text(
                _voiceEntryInProgress
                    ? 'Otwieram rozpoznawanie mowy…'
                    : 'Powiedz „zapisz karmienie”',
              ),
            ),
          ),
        ],
        if (_filter == CareEntryType.milkStorage) ...[
          const SizedBox(height: 10),
          const _InfoCard(
            icon: Icons.info_outline,
            title: 'Sam zapis, bez wyliczeń',
            message:
                'Możesz zapisać własną etykietę i miejsce przechowywania. '
                'Aplikacja nie zakłada warunków, nie oblicza terminu '
                'przydatności i nie ustawia przypomnień. W formularzu znajdziesz '
                'ogólne wskazówki bezpieczeństwa.',
          ),
        ],
        if (_filter == CareEntryType.solidFood) ...[
          const SizedBox(height: 10),
          const _InfoCard(
            icon: Icons.info_outline,
            title: 'Notatki bez diagnoz',
            message:
                'To osobisty dziennik wprowadzonych pokarmów i obserwacji. '
                'Formularz zawiera ogólne wskazówki, ale wpisy nie diagnozują '
                'alergii ani nie zastępują indywidualnych zaleceń.',
          ),
        ],
        if (_filter == null && latestFeeding != null) ...[
          const SizedBox(height: 10),
          _LatestFeedingCard(entry: latestFeeding),
        ],
        const SizedBox(height: 18),
        Text(
          'Rodzaj wpisu',
          style: LullabayTypography.bodyMedium.copyWith(
            color: context.lullabayColors.charcoal,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            FilterChip(
              label: const Text('Wszystkie'),
              selected: _filter == null,
              onSelected: (_) => setState(() => _filter = null),
              selectedColor: context.lullabayColors.mint,
              backgroundColor: context.lullabayColors.cream,
            ),
            for (final type in CareEntryType.values)
              FilterChip(
                label: Text(type.label),
                selected: _filter == type,
                onSelected: (_) => setState(() => _filter = type),
                selectedColor: context.lullabayColors.mint,
                backgroundColor: context.lullabayColors.cream,
              ),
          ],
        ),
        if (_filter == CareEntryType.measurement) ...[
          const SizedBox(height: 12),
          _MeasurementTrendCard(entries: _measurementSeries(entries)),
        ],
        const SizedBox(height: 20),
        Text(
          _filter == null ? 'Historia wpisów' : _filter!.label,
          style: LullabayTypography.displayLarge.copyWith(
            fontSize: 20,
            color: context.lullabayColors.leaf,
          ),
        ),
        const SizedBox(height: 10),
        if (visibleEntries.isEmpty)
          _EmptyCareLog(
            onAdd: _filter == null
                ? _chooseEntryType
                : () => _editEntry(type: _filter),
            isFiltered: _filter != null,
          )
        else
          for (final entry in visibleEntries)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: _CareEntryCard(
                entry: entry,
                onEdit: () => _editEntry(entry: entry),
                onDelete: () => _deleteEntry(entry),
              ),
            ),
      ],
    );
  }

  CareEntry? _latestFeeding(List<CareEntry> entries) {
    for (final entry in entries) {
      if (entry.type == CareEntryType.feeding) return entry;
    }
    return null;
  }

  List<CareEntry> _measurementSeries(List<CareEntry> entries) {
    final measurements =
        entries
            .where(
              (entry) =>
                  entry.type == CareEntryType.measurement &&
                  entry.amount != null,
            )
            .toList()
          ..sort((a, b) => a.startedAt.compareTo(b.startedAt));
    if (measurements.isEmpty) return const [];

    final newest = measurements.last;
    final sameSeries = measurements.where((entry) {
      final sameCustomName =
          newest.category != 'other' || entry.title == newest.title;
      return entry.category == newest.category &&
          entry.unit == newest.unit &&
          sameCustomName;
    }).toList();
    final firstVisible = math.max(0, sameSeries.length - 8).toInt();
    return sameSeries.sublist(firstVisible);
  }

  Future<void> _chooseEntryType() async {
    final selectedType = await showModalBottomSheet<CareEntryType>(
      context: context,
      backgroundColor: context.lullabayColors.cream,
      showDragHandle: true,
      sheetAnimationStyle: NightFeedingTheme.activeOf(context)
          ? AnimationStyle.noAnimation
          : null,
      builder: (sheetContext) => SafeArea(
        child: ListView(
          shrinkWrap: true,
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 20),
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(8, 4, 8, 12),
              child: Text(
                'Co chcesz zapisać?',
                style: LullabayTypography.displayLarge.copyWith(
                  fontSize: 20,
                  color: context.lullabayColors.charcoal,
                ),
              ),
            ),
            for (final type in CareEntryType.values)
              ListTile(
                leading: Icon(
                  _iconForType(type),
                  color: context.lullabayColors.clay,
                ),
                title: Text(type.label),
                onTap: () => Navigator.of(sheetContext).pop(type),
              ),
          ],
        ),
      ),
    );
    if (selectedType != null && mounted) {
      await _editEntry(type: selectedType);
    }
  }

  Future<void> _startVoiceFeedingEntry() async {
    if (!_supportsAndroidVoiceInput || _voiceEntryInProgress) return;
    setState(() => _voiceEntryInProgress = true);

    try {
      if (!_voicePrivacyNoticeShown) {
        final proceed = await showDialog<bool>(
          context: context,
          animationStyle: NightFeedingTheme.activeOf(context)
              ? AnimationStyle.noAnimation
              : null,
          builder: (dialogContext) => AlertDialog(
            title: const Text('Rozpoznawanie mowy Androida'),
            content: const Text(
              'Po wybraniu „Dalej” otworzy się systemowy ekran rozpoznawania mowy; '
              'jego dostawca może przetwarzać dźwięk według własnych zasad. '
              'Lullabay nie przechowuje nagrania. Rozpoznany tekst pokaże się w edytowalnym '
              'szkicu, a jako notatka zapisze się tylko wtedy, gdy zaznaczysz tę opcję '
              'i potwierdzisz wpis.',
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(dialogContext).pop(false),
                child: const Text('Anuluj'),
              ),
              FilledButton(
                onPressed: () => Navigator.of(dialogContext).pop(true),
                child: const Text('Dalej'),
              ),
            ],
          ),
        );
        if (!mounted || proceed != true) return;
        _voicePrivacyNoticeShown = true;
      }

      final alternatives = await const AndroidSpeechRecognitionService()
          .recognizeOnce();
      if (!mounted) return;
      if (alternatives == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Anulowano rozpoznawanie mowy. Nic nie zapisano.'),
          ),
        );
        return;
      }

      final transcript = alternatives.firstWhere(
        (alternative) => alternative.trim().isNotEmpty,
        orElse: () => '',
      );
      if (transcript.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Nie rozpoznano tekstu. Nic nie zapisano.'),
          ),
        );
        return;
      }

      // The allowlist is only a hint in the draft. Even unmatched speech is
      // shown verbatim so the user can review it and fill the feeding form.
      final matchedCommand = FeedingVoiceCommandParser.match([transcript]);
      final timestamp = DateTime.now();
      final draft = CareEntry(
        id: 'voice-${timestamp.microsecondsSinceEpoch}',
        type: CareEntryType.feeding,
        startedAt: timestamp,
      );
      await _editEntry(
        entry: draft,
        voiceTranscript: transcript,
        recognizedVoiceCommand: matchedCommand,
      );
    } on AndroidSpeechRecognitionException catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(error.userMessage)));
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Wystąpił błąd. Nic nie zapisano.')),
      );
    } finally {
      if (mounted) setState(() => _voiceEntryInProgress = false);
    }
  }

  Future<void> _undoVoiceFeedingEntry(String id) async {
    try {
      await ref.read(careEntriesProvider.notifier).delete(id);
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Wpis głosowy cofnięto.')));
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Nie udało się cofnąć wpisu.')),
      );
    }
  }

  Future<bool> _editEntry({
    CareEntry? entry,
    CareEntryType? type,
    String? voiceTranscript,
    String? recognizedVoiceCommand,
  }) async {
    final selectedType = entry?.type ?? type;
    if (selectedType == null) return false;
    try {
      await ref.read(careEntriesProvider.future);
    } catch (_) {
      // The editor can still be used; the save operation will retry storage.
    }
    if (!mounted) return false;
    final birthDate = ref.read(userProfileProvider).asData?.value?.birthDate;
    final contextLabel =
        selectedType == CareEntryType.feeding && birthDate != null
        ? PregnancyCalculator.fromBirthDate(birthDate).label
        : null;
    final result = await showDialog<CareEntry>(
      context: context,
      animationStyle: NightFeedingTheme.activeOf(context)
          ? AnimationStyle.noAnimation
          : null,
      builder: (dialogContext) => CareEntryEditorDialog(
        type: selectedType,
        initialEntry: entry,
        contextLabel: contextLabel,
        voiceTranscript: voiceTranscript,
        recognizedVoiceCommand: recognizedVoiceCommand,
      ),
    );
    if (result == null || !mounted) return false;

    try {
      await ref.read(careEntriesProvider.notifier).upsert(result);
      if (!mounted) return false;
      if (voiceTranscript != null) setState(() => _filter = null);
      var feedback = const GentleFeedbackPreference();
      try {
        feedback = await ref.read(gentleFeedbackPreferenceProvider.future);
      } catch (_) {
        // Preference storage must not obscure a successfully saved log entry.
      }
      if (!mounted) return false;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            feedback.confirmationForCareLog(
              voiceEntry: voiceTranscript != null,
            ),
          ),
          action: voiceTranscript == null
              ? null
              : SnackBarAction(
                  label: 'Cofnij',
                  onPressed: () => unawaited(_undoVoiceFeedingEntry(result.id)),
                ),
        ),
      );
      return true;
    } catch (_) {
      if (!mounted) return false;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Nie udało się zapisać wpisu.')),
      );
      return false;
    }
  }

  Future<void> _deleteEntry(CareEntry entry) async {
    final confirmed = await showDialog<bool>(
      context: context,
      animationStyle: NightFeedingTheme.activeOf(context)
          ? AnimationStyle.noAnimation
          : null,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Usunąć wpis?'),
        content: const Text('Wpis zostanie usunięty z tego urządzenia.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Anuluj'),
          ),
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(
              'Usuń',
              style: TextStyle(
                color: Theme.of(dialogContext).colorScheme.error,
              ),
            ),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    try {
      await ref.read(careEntriesProvider.notifier).delete(entry.id);
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Nie udało się usunąć wpisu.')),
      );
    }
  }

  Future<void> _deleteAll() async {
    final confirmed = await showDialog<bool>(
      context: context,
      animationStyle: NightFeedingTheme.activeOf(context)
          ? AnimationStyle.noAnimation
          : null,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Usunąć cały dziennik?'),
        content: const Text(
          'Wszystkie wpisy opieki zostaną trwale usunięte z tego urządzenia.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Anuluj'),
          ),
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(
              'Usuń wszystko',
              style: TextStyle(
                color: Theme.of(dialogContext).colorScheme.error,
              ),
            ),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    try {
      await ref.read(careEntriesProvider.notifier).deleteAll();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Dziennik opieki został wyczyszczony.')),
        );
      }
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Nie udało się wyczyścić dziennika.')),
      );
    }
  }
}

class _InfoCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final String message;

  const _InfoCard({
    required this.icon,
    required this.title,
    required this.message,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: context.lullabayColors.sage.withOpacity(0.28),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 20, color: context.lullabayColors.leaf),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: LullabayTypography.bodyMedium.copyWith(
                    color: context.lullabayColors.charcoal,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  message,
                  style: LullabayTypography.labelSmall.copyWith(
                    color: context.lullabayColors.mutedText,
                    height: 1.45,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _LatestFeedingCard extends StatelessWidget {
  final CareEntry entry;

  const _LatestFeedingCard({required this.entry});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: context.lullabayColors.cream,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: context.lullabayColors.sage.withOpacity(0.6)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.restaurant_outlined, color: context.lullabayColors.clay),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Ostatni zapis karmienia',
                  style: LullabayTypography.bodyMedium.copyWith(
                    color: context.lullabayColors.charcoal,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  '${_formatDateTime(entry.startedAt)} • ${_entrySummary(entry)}',
                  style: LullabayTypography.labelSmall.copyWith(
                    color: context.lullabayColors.mutedText,
                    height: 1.4,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _MeasurementTrendCard extends StatelessWidget {
  final List<CareEntry> entries;

  const _MeasurementTrendCard({required this.entries});

  @override
  Widget build(BuildContext context) {
    if (entries.isEmpty) return const SizedBox.shrink();
    final first = entries.first;
    final measurementName = first.category == 'other' && first.title != null
        ? first.title!
        : _categoryLabel(first.category ?? 'Pomiar');

    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: context.lullabayColors.cream,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: context.lullabayColors.sage.withOpacity(0.5)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Twoje pomiary: $measurementName',
            style: LullabayTypography.bodyMedium.copyWith(
              color: context.lullabayColors.charcoal,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Podgląd własnych wpisów — bez norm, ocen i diagnoz.',
            style: LullabayTypography.labelSmall.copyWith(
              color: context.lullabayColors.mutedText,
            ),
          ),
          const SizedBox(height: 8),
          Semantics(
            excludeSemantics: true,
            child: SizedBox(
              height: 112,
              width: double.infinity,
              child: CustomPaint(
                painter: _MeasurementTrendPainter(
                  entries: entries,
                  guideColor: context.lullabayColors.sage.withOpacity(0.7),
                  lineColor: context.lullabayColors.clay,
                  pointColor: context.lullabayColors.leaf,
                ),
              ),
            ),
          ),
          const SizedBox(height: 8),
          for (final entry in entries.reversed.take(5))
            Padding(
              padding: const EdgeInsets.only(bottom: 3),
              child: Text(
                '${_formatDateTime(entry.startedAt)} • ${_number(entry.amount!)} ${entry.unit ?? ''}'
                    .trim(),
                style: LullabayTypography.labelSmall.copyWith(
                  color: context.lullabayColors.mutedText,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _MeasurementTrendPainter extends CustomPainter {
  final List<CareEntry> entries;
  final Color guideColor;
  final Color lineColor;
  final Color pointColor;

  const _MeasurementTrendPainter({
    required this.entries,
    required this.guideColor,
    required this.lineColor,
    required this.pointColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (entries.isEmpty) return;
    const left = 10.0;
    const right = 10.0;
    const top = 12.0;
    const bottom = 12.0;
    final chartWidth = math.max(0.0, size.width - left - right).toDouble();
    final chartHeight = math.max(0.0, size.height - top - bottom).toDouble();
    final values = entries.map((entry) => entry.amount!).toList();
    final minimum = values.reduce((a, b) => a < b ? a : b);
    final maximum = values.reduce((a, b) => a > b ? a : b);
    final rawRange = maximum - minimum;
    final range = rawRange == 0
        ? math.max(maximum.abs() * 0.1, 1.0).toDouble()
        : rawRange;

    final guidePaint = Paint()
      ..color = guideColor
      ..strokeWidth = 1;
    final linePaint = Paint()
      ..color = lineColor
      ..strokeWidth = 2.5
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    final pointPaint = Paint()
      ..color = pointColor
      ..style = PaintingStyle.fill;

    final baseline = top + chartHeight;
    canvas.drawLine(
      Offset(left, baseline),
      Offset(left + chartWidth, baseline),
      guidePaint,
    );

    final points = <Offset>[];
    for (var index = 0; index < values.length; index++) {
      final x = values.length == 1
          ? left + chartWidth / 2
          : left + chartWidth * index / (values.length - 1);
      final normalized = rawRange == 0
          ? 0.5
          : (values[index] - minimum) / range;
      final y = top + chartHeight - normalized * chartHeight;
      points.add(Offset(x, y));
    }

    if (points.length > 1) {
      final path = Path()..moveTo(points.first.dx, points.first.dy);
      for (final point in points.skip(1)) {
        path.lineTo(point.dx, point.dy);
      }
      canvas.drawPath(path, linePaint);
    }
    for (final point in points) {
      canvas.drawCircle(point, 4, pointPaint);
    }
  }

  @override
  bool shouldRepaint(covariant _MeasurementTrendPainter oldDelegate) =>
      oldDelegate.entries != entries ||
      oldDelegate.entries.length != entries.length ||
      oldDelegate.guideColor != guideColor ||
      oldDelegate.lineColor != lineColor ||
      oldDelegate.pointColor != pointColor;
}

class _EmptyCareLog extends StatelessWidget {
  final VoidCallback onAdd;
  final bool isFiltered;

  const _EmptyCareLog({required this.onAdd, this.isFiltered = false});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        color: context.lullabayColors.cream,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(
        children: [
          Icon(
            Icons.edit_note_outlined,
            size: 38,
            color: context.lullabayColors.clay,
          ),
          const SizedBox(height: 10),
          Text(
            isFiltered ? 'Brak wpisów tego rodzaju' : 'Nie ma jeszcze wpisów',
            style: LullabayTypography.bodyMedium.copyWith(
              color: context.lullabayColors.charcoal,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 5),
          Text(
            isFiltered
                ? 'Możesz dodać pierwszy wpis tej kategorii albo wybrać inny filtr.'
                : 'Dodaj tylko te zapiski, które są dla Ciebie przydatne.',
            textAlign: TextAlign.center,
            style: LullabayTypography.labelSmall.copyWith(
              color: context.lullabayColors.mutedText,
            ),
          ),
          const SizedBox(height: 12),
          OutlinedButton.icon(
            onPressed: onAdd,
            icon: const Icon(Icons.add),
            label: Text(isFiltered ? 'Dodaj wpis' : 'Dodaj pierwszy wpis'),
          ),
        ],
      ),
    );
  }
}

class _CareEntryCard extends StatelessWidget {
  final CareEntry entry;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  const _CareEntryCard({
    required this.entry,
    required this.onEdit,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final summary = _entrySummary(entry);
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(15, 12, 8, 14),
      decoration: BoxDecoration(
        color: context.lullabayColors.cream,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: context.lullabayColors.sage.withOpacity(0.36),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                _iconForType(entry.type),
                color: context.lullabayColors.clay,
                size: 21,
              ),
              const SizedBox(width: 9),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      entry.type.label,
                      style: LullabayTypography.bodyMedium.copyWith(
                        color: context.lullabayColors.charcoal,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    Text(
                      _formatDateTime(entry.startedAt),
                      style: LullabayTypography.labelSmall.copyWith(
                        color: context.lullabayColors.leaf,
                      ),
                    ),
                  ],
                ),
              ),
              PopupMenuButton<String>(
                tooltip: 'Opcje wpisu',
                onSelected: (value) {
                  if (value == 'edit') onEdit();
                  if (value == 'delete') onDelete();
                },
                itemBuilder: (context) => const [
                  PopupMenuItem(value: 'edit', child: Text('Edytuj')),
                  PopupMenuItem(value: 'delete', child: Text('Usuń')),
                ],
              ),
            ],
          ),
          if (summary.isNotEmpty) ...[
            const SizedBox(height: 6),
            Padding(
              padding: const EdgeInsets.only(left: 30),
              child: Text(
                summary,
                style: LullabayTypography.labelSmall.copyWith(
                  color: context.lullabayColors.mutedText,
                  height: 1.4,
                ),
              ),
            ),
          ],
          if (entry.note != null && entry.note!.isNotEmpty) ...[
            const SizedBox(height: 6),
            Padding(
              padding: const EdgeInsets.only(left: 30),
              child: Text(
                entry.note!,
                style: LullabayTypography.labelSmall.copyWith(
                  color: context.lullabayColors.mutedText,
                  height: 1.4,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class CareEntryEditorDialog extends StatefulWidget {
  final CareEntryType type;
  final CareEntry? initialEntry;
  final String? contextLabel;
  final String? voiceTranscript;
  final String? recognizedVoiceCommand;

  const CareEntryEditorDialog({
    super.key,
    required this.type,
    this.initialEntry,
    this.contextLabel,
    this.voiceTranscript,
    this.recognizedVoiceCommand,
  });

  @override
  State<CareEntryEditorDialog> createState() => _CareEntryEditorDialogState();
}

class _CareEntryEditorDialogState extends State<CareEntryEditorDialog> {
  late final TextEditingController _titleController;
  late final TextEditingController _amountController;
  late final TextEditingController _unitController;
  late final TextEditingController _sourceController;
  late final TextEditingController _noteController;
  late final TextEditingController _storagePlaceController;
  late final TextEditingController _durationController;
  late final TextEditingController _voiceTranscriptController;
  late DateTime _startedAt;
  DateTime? _endedAt;
  late Set<String> _feedingMethods;
  late Set<String> _breastSides;
  late String? _category;
  late final Stopwatch _stopwatch;
  Timer? _ticker;
  bool _timerStarted = false;
  bool _timerRunning = false;
  bool _timerFinished = false;
  bool _durationEdited = false;
  bool _showManualDuration = false;
  bool _includeVoiceTranscriptAsNote = false;
  String? _validationMessage;

  @override
  void initState() {
    super.initState();
    final entry = widget.initialEntry;
    _startedAt = entry?.startedAt ?? DateTime.now();
    _endedAt = entry?.endedAt;
    _category = entry?.category;
    if (_category == null && widget.type == CareEntryType.diaper) {
      _category = 'wet';
    }
    if (_category == null && widget.type == CareEntryType.measurement) {
      _category = 'weight';
    }
    _feedingMethods = entry?.feedingMethods.toSet() ?? {'breastfeeding'};
    _breastSides = entry?.breastSides.toSet() ?? <String>{};
    _titleController = TextEditingController(text: entry?.title ?? '');
    _amountController = TextEditingController(
      text: entry?.amount == null ? '' : _number(entry!.amount!),
    );
    _unitController = TextEditingController(
      text: entry?.unit ?? _defaultUnit(widget.type, _category),
    );
    _sourceController = TextEditingController(text: entry?.source ?? '');
    _noteController = TextEditingController(text: entry?.note ?? '');
    _voiceTranscriptController = TextEditingController(
      text: widget.voiceTranscript ?? '',
    );
    _storagePlaceController = TextEditingController(
      text: widget.type == CareEntryType.milkStorage
          ? entry?.category ?? ''
          : '',
    );
    _durationController = TextEditingController(
      text: entry?.durationSeconds == null || widget.type == CareEntryType.sleep
          ? ''
          : (entry!.durationSeconds! / 60).toStringAsFixed(1),
    );
    _showManualDuration =
        widget.type == CareEntryType.feeding && entry?.durationSeconds != null;
    _stopwatch = Stopwatch();
  }

  @override
  void dispose() {
    _ticker?.cancel();
    _stopwatch.stop();
    _titleController.dispose();
    _amountController.dispose();
    _unitController.dispose();
    _sourceController.dispose();
    _noteController.dispose();
    _voiceTranscriptController.dispose();
    _storagePlaceController.dispose();
    _durationController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (widget.type == CareEntryType.feeding) {
      return Dialog.fullscreen(child: _buildFeedingPage());
    }
    return _buildStandardDialog();
  }

  Widget _buildStandardDialog() {
    return AlertDialog(
      title: Text(
        '${widget.initialEntry == null ? 'Dodaj' : 'Edytuj'} ${widget.type.label.toLowerCase()}',
      ),
      content: SizedBox(
        width: 480,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                widget.type == CareEntryType.soothing
                    ? 'Dodaj prywatną podpowiedź dla siebie — to nie gwarantuje, że sposób zadziała za każdym razem.'
                    : 'Wpis jest opcjonalny. Zapisz tylko to, co chcesz pamiętać.',
                style: LullabayTypography.labelSmall.copyWith(
                  color: context.lullabayColors.mutedText,
                  height: 1.4,
                ),
              ),
              if (_isB8HealthEntry) ...[
                const SizedBox(height: 10),
                Container(
                  padding: const EdgeInsets.all(11),
                  decoration: BoxDecoration(
                    color: context.lullabayColors.butter.withOpacity(0.55),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: context.lullabayColors.border),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(
                        Icons.info_outline_rounded,
                        size: 18,
                        color: context.lullabayColors.charcoal,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'Wpis trafia do obecnego lokalnego Dziennika; nie jest synchronizowany z chmurą ani osobno szyfrowany w spoczynku. Zapisz tylko informacje, które chcesz zachować.',
                          style: LullabayTypography.labelSmall.copyWith(
                            color: context.lullabayColors.charcoal,
                            height: 1.4,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
              const SizedBox(height: 14),
              _buildDateControls(),
              const SizedBox(height: 14),
              ..._buildTypeFields(),
              if (_sourceLabel != null) ...[
                const SizedBox(height: 12),
                TextField(
                  controller: _sourceController,
                  textCapitalization: TextCapitalization.sentences,
                  decoration: InputDecoration(
                    labelText: _sourceLabel,
                    filled: true,
                    fillColor: context.lullabayColors.sand,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),
              ],
              const SizedBox(height: 12),
              TextField(
                controller: _noteController,
                textCapitalization: TextCapitalization.sentences,
                minLines: 2,
                maxLines: 5,
                maxLength: _isB8HealthEntry ? 300 : 500,
                decoration: InputDecoration(
                  labelText: _noteLabel,
                  alignLabelWithHint: true,
                  filled: true,
                  fillColor: context.lullabayColors.sand,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ),
              if (widget.type == CareEntryType.milkStorage) ...[
                const SizedBox(height: 6),
                Text(
                  'Dziennik nie wylicza terminu przydatności ani nie zakłada warunków przechowywania. Ogólne wskazówki są w panelu powyżej; indywidualne okoliczności mogą wymagać innych zasad.',
                  style: LullabayTypography.labelSmall.copyWith(
                    color: context.lullabayColors.mutedText,
                    height: 1.4,
                  ),
                ),
              ],
              if (widget.type == CareEntryType.solidFood) ...[
                const SizedBox(height: 6),
                Text(
                  'Wpis nie rozpoznaje alergii ani nie zastępuje indywidualnych zaleceń specjalisty.',
                  style: LullabayTypography.labelSmall.copyWith(
                    color: context.lullabayColors.mutedText,
                    height: 1.4,
                  ),
                ),
              ],
              if (_validationMessage != null) ...[
                const SizedBox(height: 8),
                Text(
                  _validationMessage!,
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                ),
              ],
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Anuluj'),
        ),
        ElevatedButton(
          onPressed: _save,
          style: ElevatedButton.styleFrom(
            backgroundColor: context.lullabayColors.clay,
            foregroundColor: context.lullabayColors.cream,
          ),
          child: const Text('Zapisz'),
        ),
      ],
    );
  }

  Widget _buildFeedingPage() {
    final isNightFeedingMode = NightFeedingTheme.activeOf(context);
    final feedingButtonHeight = isNightFeedingMode ? 64.0 : 48.0;
    final isBreastfeeding = _feedingMethods.contains('breastfeeding');
    final hasBottleMethod = _feedingMethods.any(
      (method) => method != 'breastfeeding',
    );
    final elapsed = _stopwatch.elapsed;
    final progress = _timerStarted ? (elapsed.inSeconds % 3600) / 3600.0 : 0.0;

    return Scaffold(
      backgroundColor: context.lullabayColors.sand,
      appBar: AppBar(
        backgroundColor: context.lullabayColors.sand,
        foregroundColor: context.lullabayColors.charcoal,
        leading: IconButton(
          tooltip: widget.voiceTranscript != null ? 'Anuluj szkic' : 'Wstecz',
          onPressed: () => Navigator.of(context).pop(),
          icon: const Icon(Icons.arrow_back_rounded),
        ),
        titleSpacing: 0,
        title: Text(
          widget.voiceTranscript != null
              ? 'Sprawdź szkic karmienia'
              : widget.initialEntry == null
              ? 'Dodaj karmienie'
              : 'Edytuj karmienie',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: LullabayTypography.bodyMedium.copyWith(
            fontSize: 16,
            fontWeight: FontWeight.w600,
            color: context.lullabayColors.charcoal,
          ),
        ),
        actions: [
          if (widget.contextLabel != null)
            Container(
              margin: const EdgeInsets.symmetric(vertical: 11),
              padding: const EdgeInsets.symmetric(horizontal: 9),
              decoration: BoxDecoration(
                color: context.lullabayColors.mint,
                borderRadius: BorderRadius.circular(18),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  ClipOval(
                    child: Image.asset(
                      LullabayIllustrations.caregiverBaby,
                      width: 22,
                      height: 22,
                      fit: BoxFit.cover,
                      cacheWidth: 66,
                      excludeFromSemantics: true,
                      errorBuilder: (context, error, stackTrace) => Icon(
                        Icons.child_care,
                        size: 15,
                        color: context.lullabayColors.primaryDark,
                      ),
                    ),
                  ),
                  const SizedBox(width: 4),
                  Text(
                    widget.contextLabel!,
                    style: LullabayTypography.labelSmall.copyWith(
                      fontSize: 10,
                      color: context.lullabayColors.primaryDark,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
          IconButton(
            tooltip: 'Zmień datę i godzinę',
            onPressed: _pickStartDateTime,
            icon: const Icon(Icons.schedule_outlined),
          ),
        ],
      ),
      body: SafeArea(
        top: false,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 14),
          children: [
            if (widget.voiceTranscript != null) ...[
              _InfoCard(
                icon: widget.recognizedVoiceCommand == null
                    ? Icons.edit_note_outlined
                    : Icons.check_circle_outline,
                title: widget.recognizedVoiceCommand == null
                    ? 'Sprawdź rozpoznany tekst'
                    : 'Rozpoznano krótką komendę',
                message: widget.recognizedVoiceCommand == null
                    ? 'Tekst nie pasuje do jednej z czterech krótkich komend, ale nadal możesz go przejrzeć i poprawić. Aplikacja nie wyciąga szczegółów karmienia z wypowiedzi automatycznie.'
                    : 'Pasuje do „${widget.recognizedVoiceCommand}”. Zweryfikuj tekst i wybierz sposób karmienia poniżej. Nic nie zostanie zapisane, dopóki nie naciśniesz „Zapisz karmienie”.',
              ),
              const SizedBox(height: 12),
              TextField(
                key: const ValueKey('voice-transcript'),
                controller: _voiceTranscriptController,
                textCapitalization: TextCapitalization.sentences,
                minLines: 2,
                maxLines: 4,
                maxLength: 500,
                decoration: InputDecoration(
                  labelText: 'Rozpoznany tekst (możesz edytować)',
                  helperText:
                      'Domyślnie tekst nie jest zapisywany. Zaznacz niżej, jeśli chcesz dołączyć go jako notatkę.',
                  alignLabelWithHint: true,
                  filled: true,
                  fillColor: context.lullabayColors.cream,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ),
              CheckboxListTile(
                contentPadding: EdgeInsets.zero,
                controlAffinity: ListTileControlAffinity.leading,
                title: const Text('Dołącz tekst jako notatkę'),
                subtitle: const Text(
                  'Zostanie zapisany tylko po naciśnięciu „Zapisz karmienie”.',
                ),
                value: _includeVoiceTranscriptAsNote,
                onChanged: (value) => setState(
                  () => _includeVoiceTranscriptAsNote = value ?? false,
                ),
              ),
              if (_feedingMethods.isEmpty) ...[
                const SizedBox(height: 4),
                Text(
                  'Wybierz sposób karmienia — aplikacja nie rozpoznała go na podstawie wypowiedzi.',
                  style: LullabayTypography.labelSmall.copyWith(
                    color: context.lullabayColors.mutedText,
                  ),
                ),
              ],
              const SizedBox(height: 10),
            ],
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  _methodChip('breastfeeding', 'Pierś'),
                  const SizedBox(width: 6),
                  _methodChip('expressed_milk', 'Mleko odciągnięte'),
                  const SizedBox(width: 6),
                  _methodChip('formula', 'Mieszanka'),
                  const SizedBox(width: 6),
                  _methodChip('other', 'Inny typ'),
                ],
              ),
            ),
            if (isBreastfeeding) ...[
              const SizedBox(height: 16),
              Text(
                'Wybierz stronę:',
                style: LullabayTypography.bodyMedium.copyWith(
                  fontSize: 13,
                  color: context.lullabayColors.charcoal,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 6),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    _sideChip('left', 'Lewa'),
                    const SizedBox(width: 6),
                    _sideChip('right', 'Prawa'),
                    const SizedBox(width: 6),
                    _sideChip('both', 'Obie'),
                    const SizedBox(width: 6),
                    _sideChip('skip', 'Pomiń'),
                  ],
                ),
              ),
              const SizedBox(height: 8),
              Center(
                child: SizedBox.square(
                  dimension: isNightFeedingMode ? 218 : 202,
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      SizedBox.square(
                        dimension: isNightFeedingMode ? 210 : 194,
                        child: isNightFeedingMode
                            ? DecoratedBox(
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  border: Border.all(
                                    color: context.lullabayColors.sage
                                        .withOpacity(0.5),
                                    width: 9,
                                  ),
                                ),
                              )
                            : CircularProgressIndicator(
                                value: progress,
                                strokeWidth: 9,
                                backgroundColor: context.lullabayColors.sage
                                    .withOpacity(0.5),
                                valueColor: AlwaysStoppedAnimation(
                                  context.lullabayColors.primary,
                                ),
                              ),
                      ),
                      Semantics(
                        liveRegion: _timerRunning,
                        label:
                            'Czas karmienia ${_formatFeedingDuration(elapsed)}',
                        child: Text(
                          _formatFeedingDuration(elapsed),
                          style: LullabayTypography.displayLarge.copyWith(
                            fontSize: isNightFeedingMode ? 32 : 28,
                            fontWeight: FontWeight.w700,
                            color: context.lullabayColors.charcoal,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: _timerRunning
                          ? _pauseTimer
                          : _timerStarted && !_timerFinished
                          ? _resumeTimer
                          : _startTimer,
                      icon: Icon(
                        _timerRunning
                            ? Icons.pause_rounded
                            : Icons.play_arrow_rounded,
                        size: isNightFeedingMode ? 22 : 18,
                      ),
                      label: Text(
                        _timerRunning
                            ? 'Pauza'
                            : _timerStarted && !_timerFinished
                            ? 'Wznów'
                            : 'Start',
                      ),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: context.lullabayColors.primaryDark,
                        side: BorderSide(color: context.lullabayColors.border),
                        backgroundColor: context.lullabayColors.cream,
                        minimumSize: Size.fromHeight(feedingButtonHeight),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: _switchBreastSide,
                      icon: Icon(
                        Icons.swap_horiz_rounded,
                        size: isNightFeedingMode ? 22 : 18,
                      ),
                      label: const Text('Zmień stronę karmienia'),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: context.lullabayColors.primaryDark,
                        side: BorderSide(color: context.lullabayColors.border),
                        backgroundColor: context.lullabayColors.cream,
                        minimumSize: Size.fromHeight(feedingButtonHeight),
                      ),
                    ),
                  ),
                ],
              ),
              Align(
                alignment: Alignment.center,
                child: TextButton.icon(
                  onPressed: () => setState(
                    () => _showManualDuration = !_showManualDuration,
                  ),
                  icon: const Icon(Icons.edit_note_outlined, size: 18),
                  label: Text(
                    _showManualDuration
                        ? 'Ukryj ręczny czas'
                        : 'Wpisz czas ręcznie',
                  ),
                  style: TextButton.styleFrom(
                    foregroundColor: context.lullabayColors.primaryDark,
                    minimumSize: Size.fromHeight(feedingButtonHeight),
                  ),
                ),
              ),
              if (_showManualDuration) ...[
                const SizedBox(height: 2),
                _durationField(),
              ],
            ],
            if (hasBottleMethod) ...[
              const SizedBox(height: 12),
              _amountField(label: 'Ilość (opcjonalnie)', unit: 'ml'),
            ],
            if (_feedingMethods.contains('other')) ...[
              const SizedBox(height: 10),
              _titleField('Nazwa skonfigurowanego typu'),
            ],
            const SizedBox(height: 8),
            TextField(
              controller: _noteController,
              textCapitalization: TextCapitalization.sentences,
              minLines: 1,
              maxLines: 3,
              maxLength: 500,
              decoration: const InputDecoration(
                hintText: 'Notatka (opcjonalnie)',
                prefixIcon: Icon(Icons.edit_note_outlined),
              ),
            ),
            if (_validationMessage != null) ...[
              const SizedBox(height: 6),
              Text(
                _validationMessage!,
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
            ],
          ],
        ),
      ),
      bottomNavigationBar: SafeArea(
        top: false,
        child: Container(
          decoration: BoxDecoration(
            color: context.lullabayColors.cream,
            border: Border(
              top: BorderSide(color: context.lullabayColors.border, width: 0.7),
            ),
          ),
          padding: const EdgeInsets.fromLTRB(18, 9, 18, 3),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: isBreastfeeding && _timerStarted && !_timerFinished
                      ? _finishTimer
                      : _save,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: context.lullabayColors.primary,
                    foregroundColor: context.lullabayColors.cream,
                    minimumSize: Size.fromHeight(feedingButtonHeight),
                    textStyle: TextStyle(
                      fontSize: isNightFeedingMode ? 17 : 14,
                      fontWeight: FontWeight.w600,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(9),
                    ),
                  ),
                  child: Text(
                    isBreastfeeding && _timerStarted && !_timerFinished
                        ? 'Zakończ i podsumuj'
                        : 'Zapisz karmienie',
                  ),
                ),
              ),
              if (isBreastfeeding)
                TextButton(
                  onPressed: _saveWithoutTimer,
                  style: TextButton.styleFrom(
                    foregroundColor: context.lullabayColors.primaryDark,
                    minimumSize: const Size.fromHeight(48),
                  ),
                  child: const Text('Zapisz bez mierzenia czasu'),
                ),
            ],
          ),
        ),
      ),
    );
  }

  String _formatFeedingDuration(Duration duration) {
    final hours = duration.inHours;
    final minutes = duration.inMinutes.remainder(60);
    final seconds = duration.inSeconds.remainder(60);
    return '${hours.toString().padLeft(2, '0')}:'
        '${minutes.toString().padLeft(2, '0')}:'
        '${seconds.toString().padLeft(2, '0')}';
  }

  bool get _isB8HealthEntry => const {
    CareEntryType.healthVisit,
    CareEntryType.exam,
    CareEntryType.symptom,
    CareEntryType.medication,
  }.contains(widget.type);

  String get _noteLabel => switch (widget.type) {
    CareEntryType.healthVisit =>
      'Pytania lub prywatna notatka po wizycie (opcjonalnie)',
    CareEntryType.exam => 'Własna notatka o badaniu (opcjonalnie)',
    CareEntryType.symptom => 'Własna notatka o objawie (opcjonalnie)',
    CareEntryType.medication =>
      'Własna notatka do leku (opcjonalnie; bez zaleceń aplikacji)',
    CareEntryType.measurement => 'Notatka (opcjonalnie)',
    CareEntryType.solidFood => 'Własne obserwacje (opcjonalnie)',
    CareEntryType.soothing => 'Notatka dla siebie (opcjonalnie)',
    CareEntryType.feeding => 'Notatka (opcjonalnie)',
    CareEntryType.pumping => 'Notatka (opcjonalnie)',
    CareEntryType.milkStorage => 'Notatka o porcji (opcjonalnie)',
    CareEntryType.sleep => 'Notatka (opcjonalnie)',
    CareEntryType.diaper => 'Notatka (opcjonalnie)',
    CareEntryType.observation => 'Notatka (opcjonalnie)',
  };

  String? get _sourceLabel => switch (widget.type) {
    CareEntryType.healthVisit => 'Specjalista lub placówka (opcjonalnie)',
    CareEntryType.exam => 'Źródło, np. laboratorium (opcjonalnie)',
    CareEntryType.symptom => 'Kontekst lub źródło (opcjonalnie)',
    CareEntryType.medication => 'Źródło informacji o leku (opcjonalnie)',
    CareEntryType.measurement =>
      'Kto lub skąd wprowadzono wartość (opcjonalnie)',
    _ => null,
  };

  List<Widget> _buildTypeFields() {
    switch (widget.type) {
      case CareEntryType.feeding:
        return _feedingFields();
      case CareEntryType.pumping:
        return _pumpingFields();
      case CareEntryType.milkStorage:
        return _storageFields();
      case CareEntryType.sleep:
        return _sleepFields();
      case CareEntryType.diaper:
        return _diaperFields();
      case CareEntryType.observation:
        return _observationFields();
      case CareEntryType.healthVisit:
        return _healthVisitFields();
      case CareEntryType.exam:
        return _examFields();
      case CareEntryType.symptom:
        return _symptomFields();
      case CareEntryType.medication:
        return _medicationFields();
      case CareEntryType.measurement:
        return _measurementFields();
      case CareEntryType.soothing:
        return _soothingFields();
      case CareEntryType.solidFood:
        return _solidFoodFields();
    }
  }

  List<Widget> _feedingFields() => [
    Text(
      'Sposób karmienia (możesz zaznaczyć więcej niż jeden)',
      style: LullabayTypography.labelSmall.copyWith(
        color: context.lullabayColors.charcoal,
        fontWeight: FontWeight.w600,
      ),
    ),
    const SizedBox(height: 8),
    Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        _methodChip('breastfeeding', 'Piersią'),
        _methodChip('expressed_milk', 'Mleko odciągnięte'),
        _methodChip('formula', 'Mieszanka'),
        _methodChip('other', 'Inny typ'),
      ],
    ),
    if (_feedingMethods.contains('breastfeeding')) ...[
      const SizedBox(height: 12),
      Text(
        'Strona (opcjonalnie; możesz zmieniać podczas karmienia)',
        style: LullabayTypography.labelSmall.copyWith(
          color: context.lullabayColors.charcoal,
          fontWeight: FontWeight.w600,
        ),
      ),
      const SizedBox(height: 8),
      Wrap(
        spacing: 8,
        children: [
          _sideChip('left', 'Lewa'),
          _sideChip('right', 'Prawa'),
          _sideChip('both', 'Obie'),
          _sideChip('skip', 'Pomiń'),
        ],
      ),
      const SizedBox(height: 10),
      _timerPanel(
        description:
            'Timer jest opcjonalny. Zapisz karmienie także bez czasu i bez wskazania strony.',
      ),
      const SizedBox(height: 10),
      _durationField(),
      Align(
        alignment: Alignment.center,
        child: TextButton.icon(
          onPressed: _saveWithoutTimer,
          icon: const Icon(Icons.edit_note_outlined),
          label: const Text('Zapisz bez mierzenia czasu'),
        ),
      ),
    ],
    if (_feedingMethods.any((method) => method != 'breastfeeding')) ...[
      const SizedBox(height: 12),
      _amountField(label: 'Ilość (opcjonalnie)', unit: 'ml'),
    ],
    if (_feedingMethods.contains('other')) ...[
      const SizedBox(height: 12),
      _titleField('Nazwa skonfigurowanego typu'),
    ],
    const SizedBox(height: 4),
  ];

  List<Widget> _pumpingFields() => [
    Text(
      'Strona (opcjonalnie)',
      style: LullabayTypography.labelSmall.copyWith(
        color: context.lullabayColors.charcoal,
        fontWeight: FontWeight.w600,
      ),
    ),
    const SizedBox(height: 8),
    Wrap(
      spacing: 8,
      children: [
        _sideChip('left', 'Lewa'),
        _sideChip('right', 'Prawa'),
        _sideChip('both', 'Obie'),
        _sideChip('skip', 'Pomiń'),
      ],
    ),
    const SizedBox(height: 12),
    _amountField(label: 'Ilość (opcjonalnie)', unit: 'ml'),
  ];

  List<Widget> _storageFields() => [
    _titleField('Własna etykieta porcji (opcjonalnie)'),
    const SizedBox(height: 12),
    _amountField(label: 'Ilość (opcjonalnie)', unit: 'ml'),
    const SizedBox(height: 12),
    TextField(
      controller: _storagePlaceController,
      textCapitalization: TextCapitalization.sentences,
      decoration: InputDecoration(
        labelText: 'Miejsce lub warunki (opcjonalnie)',
        hintText: 'Wpisz własne określenie',
        filled: true,
        fillColor: context.lullabayColors.sand,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
      ),
    ),
    const _SafetyGuidanceCard(
      title: 'Bezpieczne przechowywanie mleka kobiecego',
      summary: 'Ogólne wskazówki dla zdrowych, donoszonych niemowląt.',
      points: [
        'Świeżo odciągnięty pokarm: do 4 godzin w temperaturze pokojowej do 25°C; do 4 dni w lodówce do 4°C.',
        'W zamrażarce w temperaturze −18°C lub niższej: najlepiej zużyć w ciągu 6 miesięcy; do 12 miesięcy jest akceptowalne.',
        'Po rozmrożeniu w lodówce zużyj w ciągu 24 godzin od całkowitego rozmrożenia. Po ogrzaniu lub osiągnięciu temperatury pokojowej — w ciągu 2 godzin.',
        'Niedokończoną butelkę wykorzystaj w ciągu 2 godzin od zakończenia karmienia. Rozmrożonego pokarmu nie zamrażaj ponownie i nie podgrzewaj w mikrofalówce.',
        'Używaj czystych, szczelnych pojemników przeznaczonych do kontaktu z żywnością; oznacz datę, przechowuj z tyłu chłodziarki i najpierw wykorzystuj najstarszą porcję.',
        'Wcześniactwo, choroba lub szczególne warunki mogą wymagać innych zasad — skonsultuj je z zespołem medycznym.',
      ],
    ),
  ];

  List<Widget> _sleepFields() => [
    Text(
      'Rodzaj snu (opcjonalnie)',
      style: LullabayTypography.labelSmall.copyWith(
        color: context.lullabayColors.charcoal,
        fontWeight: FontWeight.w600,
      ),
    ),
    const SizedBox(height: 8),
    Wrap(
      spacing: 8,
      children: [
        _categoryChip('nap', 'Drzemka'),
        _categoryChip('night', 'Sen nocny'),
        _categoryChip('other', 'Inny'),
      ],
    ),
    const SizedBox(height: 12),
    _timerPanel(
      description:
          'Możesz rozpocząć i zakończyć timer albo ręcznie poprawić początek i koniec zapisu.',
    ),
    if (!_timerRunning) ...[
      const SizedBox(height: 10),
      OutlinedButton.icon(
        onPressed: _pickEndDateTime,
        icon: const Icon(Icons.more_time),
        label: Text(
          _endedAt == null
              ? 'Ustaw koniec ręcznie (opcjonalnie)'
              : 'Koniec: ${_formatDateTime(_endedAt!)}',
        ),
      ),
    ],
    if (_endedAt != null && _endedAt!.isAfter(_startedAt)) ...[
      const SizedBox(height: 6),
      Text(
        'Czas zapisu: ${_formatDuration(Duration(seconds: _endedAt!.difference(_startedAt).inSeconds))}',
        style: LullabayTypography.labelSmall.copyWith(
          color: context.lullabayColors.mutedText,
        ),
      ),
    ],
  ];

  List<Widget> _diaperFields() => [
    Text(
      'Rodzaj (opcjonalnie)',
      style: LullabayTypography.labelSmall.copyWith(
        color: context.lullabayColors.charcoal,
        fontWeight: FontWeight.w600,
      ),
    ),
    const SizedBox(height: 8),
    Wrap(
      spacing: 8,
      children: [
        _categoryChip('wet', 'Mocz'),
        _categoryChip('stool', 'Stolec'),
        _categoryChip('both', 'Oba'),
        _categoryChip('other', 'Inne'),
      ],
    ),
    if (_category == 'other') ...[
      const SizedBox(height: 10),
      _titleField('Własna etykieta (opcjonalnie)'),
    ],
    const SizedBox(height: 4),
  ];

  List<Widget> _observationFields() => [
    _titleField('Co chcesz odnotować?'),
    const SizedBox(height: 6),
    Text(
      'To prywatny zapis. Aplikacja nie interpretuje go jako diagnozy.',
      style: LullabayTypography.labelSmall.copyWith(
        color: context.lullabayColors.mutedText,
      ),
    ),
  ];

  List<Widget> _healthVisitFields() => [
    _titleField('Wizyta lub własna etykieta'),
    const SizedBox(height: 6),
    Text(
      'Terminy i przypomnienia możesz też prowadzić w Kalendarzu.',
      style: LullabayTypography.labelSmall.copyWith(
        color: context.lullabayColors.mutedText,
      ),
    ),
  ];

  List<Widget> _examFields() => [
    _titleField('Nazwa badania lub własna etykieta'),
    const SizedBox(height: 6),
    Text(
      'Zapisujesz własny opis. Ten wycinek nie przechowuje załączników ani liczbowych wyników i niczego nie interpretuje.',
      style: LullabayTypography.labelSmall.copyWith(
        color: context.lullabayColors.mutedText,
        height: 1.4,
      ),
    ),
  ];

  List<Widget> _symptomFields() => [
    _titleField('Objaw — własne określenie'),
    const SizedBox(height: 6),
    Text(
      'Prywatny zapis bez oceny pilności, diagnozy ani podpowiedzi medycznej.',
      style: LullabayTypography.labelSmall.copyWith(
        color: context.lullabayColors.mutedText,
        height: 1.4,
      ),
    ),
  ];

  List<Widget> _medicationFields() => [
    _titleField('Nazwa leku — wpisana przez Ciebie'),
    const SizedBox(height: 6),
    Text(
      'Aplikacja nie dobiera ani nie weryfikuje dawkowania, interakcji lub bezpieczeństwa leku.',
      style: LullabayTypography.labelSmall.copyWith(
        color: context.lullabayColors.mutedText,
        height: 1.4,
      ),
    ),
  ];

  List<Widget> _measurementFields() => [
    Text(
      'Co mierzysz?',
      style: LullabayTypography.labelSmall.copyWith(
        color: context.lullabayColors.charcoal,
        fontWeight: FontWeight.w600,
      ),
    ),
    const SizedBox(height: 8),
    Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        _measurementChip('weight', 'Waga'),
        _measurementChip('length', 'Długość'),
        _measurementChip('head', 'Obwód głowy'),
        _measurementChip('temperature', 'Temperatura'),
        _measurementChip('other', 'Inne'),
      ],
    ),
    if (_category == 'other') ...[
      const SizedBox(height: 10),
      _titleField('Nazwa pomiaru'),
    ],
    const SizedBox(height: 10),
    Row(
      children: [
        Expanded(child: _amountField(label: 'Wartość', unit: null)),
        const SizedBox(width: 10),
        SizedBox(
          width: 92,
          child: TextField(
            controller: _unitController,
            textCapitalization: TextCapitalization.none,
            decoration: InputDecoration(
              labelText: 'Jednostka',
              filled: true,
              fillColor: context.lullabayColors.sand,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
          ),
        ),
      ],
    ),
  ];

  List<Widget> _soothingFields() => [
    _titleField('Czynność lub rytuał'),
    const SizedBox(height: 6),
    Text(
      'Osobista ściąga — nie jest gwarantowanym sposobem na uspokojenie każdego dziecka.',
      style: LullabayTypography.labelSmall.copyWith(
        color: context.lullabayColors.mutedText,
        height: 1.4,
      ),
    ),
  ];

  List<Widget> _solidFoodFields() => [
    _titleField('Wprowadzony pokarm'),
    const _SafetyGuidanceCard(
      title: 'Alergeny i bezpieczne podawanie',
      summary: 'Ogólne wskazówki — dostosuj je do dziecka i jego gotowości.',
      points: [
        'U zdrowego niemowlęcia nie trzeba celowo opóźniać alergenów. Wprowadzaj je po rozpoczęciu pokarmów uzupełniających i po poznaniu typowych pokarmów, w małej ilości i pojedynczo.',
        'Po tolerowaniu warto regularnie uwzględniać dany pokarm w diecie. Przy rozpoznanej alergii, egzemie lub alergiach w bliskiej rodzinie omów wprowadzanie z pediatrą; nie wprowadzaj diety eliminacyjnej na podstawie notatek.',
        'Podawaj jedzenie dziecku czuwającemu, stabilnie siedzącemu prosto i pod stałym nadzorem. Dopasuj konsystencję i kształt do jego umiejętności.',
        'Twarde i małe, okrągłe kawałki zwiększają ryzyko zadławienia. Winogrona i pomidorki koktajlowe pokrój wzdłuż na ćwiartki; twarde warzywa lub owoce zetrzyj, rozgnieć albo ugotuj do miękkości.',
        'Nie podawaj całych orzechów ani popcornu dzieciom poniżej 5 lat. Masła orzechowego nie podawaj samo na łyżce — wybierz gładką, rozrzedzoną konsystencję lub dodaj je do potrawy.',
      ],
    ),
  ];

  Widget _buildDateControls() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: double.infinity,
          child: OutlinedButton.icon(
            onPressed: _pickStartDateTime,
            icon: const Icon(Icons.schedule_outlined),
            label: Text('Data i godzina: ${_formatDateTime(_startedAt)}'),
          ),
        ),
      ],
    );
  }

  Widget _timerPanel({required String description}) {
    final elapsed = _stopwatch.elapsed;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: context.lullabayColors.sand,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: context.lullabayColors.sage.withOpacity(0.7)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            description,
            style: LullabayTypography.labelSmall.copyWith(
              color: context.lullabayColors.mutedText,
              height: 1.4,
            ),
          ),
          const SizedBox(height: 12),
          Center(
            child: Container(
              width: 184,
              height: 184,
              decoration: BoxDecoration(
                color: context.lullabayColors.cream,
                shape: BoxShape.circle,
                border: Border.all(
                  color: _timerRunning
                      ? context.lullabayColors.leaf
                      : context.lullabayColors.sage,
                  width: 8,
                ),
              ),
              alignment: Alignment.center,
              child: Semantics(
                liveRegion: _timerRunning,
                label: 'Czas zapisu ${_formatDuration(elapsed)}',
                child: Text(
                  _formatDuration(elapsed),
                  style: LullabayTypography.displayLarge.copyWith(
                    fontSize: 30,
                    color: context.lullabayColors.charcoal,
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 12),
          Wrap(
            alignment: WrapAlignment.center,
            spacing: 8,
            runSpacing: 8,
            children: [
              if (!_timerStarted || _timerFinished)
                OutlinedButton.icon(
                  onPressed: _startTimer,
                  icon: const Icon(Icons.play_arrow),
                  label: Text(_timerFinished ? 'Uruchom ponownie' : 'Start'),
                )
              else if (_timerRunning)
                OutlinedButton.icon(
                  onPressed: _pauseTimer,
                  icon: const Icon(Icons.pause),
                  label: const Text('Pauza'),
                )
              else
                OutlinedButton.icon(
                  onPressed: _resumeTimer,
                  icon: const Icon(Icons.play_arrow),
                  label: const Text('Wznów'),
                ),
              if (_timerStarted && !_timerFinished)
                ElevatedButton.icon(
                  onPressed: _finishTimer,
                  icon: const Icon(Icons.stop),
                  label: const Text('Zakończ i podsumuj'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: context.lullabayColors.clay,
                    foregroundColor: context.lullabayColors.cream,
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _durationField() {
    return TextField(
      controller: _durationController,
      enabled: !_timerRunning,
      keyboardType: const TextInputType.numberWithOptions(decimal: true),
      onChanged: (_) => _durationEdited = true,
      decoration: InputDecoration(
        labelText: 'Czas karmienia (min, opcjonalnie)',
        helperText: 'Możesz wpisać lub poprawić czas ręcznie.',
        filled: true,
        fillColor: context.lullabayColors.sand,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }

  Widget _amountField({required String label, required String? unit}) {
    return TextField(
      controller: _amountController,
      keyboardType: const TextInputType.numberWithOptions(decimal: true),
      decoration: InputDecoration(
        labelText: label,
        suffixText: unit,
        filled: true,
        fillColor: context.lullabayColors.sand,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }

  Widget _titleField(String label) {
    return TextField(
      controller: _titleController,
      textCapitalization: TextCapitalization.sentences,
      maxLength: 100,
      decoration: InputDecoration(
        labelText: label,
        filled: true,
        fillColor: context.lullabayColors.sand,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }

  Widget _methodChip(String value, String label) {
    final isNightFeedingMode = NightFeedingTheme.activeOf(context);
    return FilterChip(
      label: Text(label),
      selected: _feedingMethods.contains(value),
      onSelected: (selected) => setState(() {
        if (selected) {
          _feedingMethods.add(value);
        } else {
          _feedingMethods.remove(value);
        }
        if (value == 'breastfeeding' && !selected) {
          _stopwatch
            ..stop()
            ..reset();
          _ticker?.cancel();
          _timerStarted = false;
          _timerRunning = false;
          _timerFinished = false;
          _durationEdited = false;
          _durationController.clear();
          _breastSides.clear();
          _endedAt = null;
        }
      }),
      selectedColor: context.lullabayColors.mint,
      backgroundColor: context.lullabayColors.cream,
      visualDensity: isNightFeedingMode
          ? VisualDensity.comfortable
          : VisualDensity.standard,
      materialTapTargetSize: MaterialTapTargetSize.padded,
      padding: EdgeInsets.symmetric(
        horizontal: isNightFeedingMode ? 12 : 8,
        vertical: isNightFeedingMode ? 10 : 4,
      ),
    );
  }

  Widget _sideChip(String value, String label) {
    final isNightFeedingMode = NightFeedingTheme.activeOf(context);
    return ChoiceChip(
      label: Text(label),
      selected: value == 'skip'
          ? _breastSides.isEmpty
          : _breastSides.contains(value),
      onSelected: (selected) => setState(() {
        if (value == 'skip' || !selected) {
          _breastSides.clear();
        } else {
          _breastSides
            ..clear()
            ..add(value);
        }
      }),
      selectedColor: context.lullabayColors.mint,
      backgroundColor: context.lullabayColors.cream,
      visualDensity: isNightFeedingMode
          ? VisualDensity.comfortable
          : VisualDensity.standard,
      materialTapTargetSize: MaterialTapTargetSize.padded,
      padding: EdgeInsets.symmetric(
        horizontal: isNightFeedingMode ? 12 : 8,
        vertical: isNightFeedingMode ? 10 : 4,
      ),
    );
  }

  Widget _categoryChip(String value, String label) => ChoiceChip(
    label: Text(label),
    selected: _category == value,
    onSelected: (_) => setState(() => _category = value),
    selectedColor: context.lullabayColors.mint,
    backgroundColor: context.lullabayColors.cream,
  );

  Widget _measurementChip(String value, String label) => ChoiceChip(
    label: Text(label),
    selected: _category == value,
    onSelected: (_) => setState(() {
      _category = value;
      _unitController.text = _defaultUnit(widget.type, value);
    }),
    selectedColor: context.lullabayColors.mint,
    backgroundColor: context.lullabayColors.cream,
  );

  Future<void> _pickStartDateTime() async {
    final selected = await _pickDateTime(_startedAt);
    if (selected != null && mounted) setState(() => _startedAt = selected);
  }

  Future<void> _pickEndDateTime() async {
    final selected = await _pickDateTime(_endedAt ?? DateTime.now());
    if (selected != null && mounted) setState(() => _endedAt = selected);
  }

  Future<DateTime?> _pickDateTime(DateTime initial) async {
    final isNightFeedingMode = NightFeedingTheme.activeOf(context);
    final date = isNightFeedingMode
        ? await showDialog<DateTime>(
            context: context,
            animationStyle: AnimationStyle.noAnimation,
            builder: (_) => DatePickerDialog(
              initialDate: initial,
              firstDate: DateTime(2000),
              lastDate: DateTime(2100),
            ),
          )
        : await showDatePicker(
            context: context,
            initialDate: initial,
            firstDate: DateTime(2000),
            lastDate: DateTime(2100),
          );
    if (date == null || !mounted) return null;
    final initialTime = TimeOfDay.fromDateTime(initial);
    final time = isNightFeedingMode
        ? await showDialog<TimeOfDay>(
            context: context,
            animationStyle: AnimationStyle.noAnimation,
            builder: (_) => TimePickerDialog(initialTime: initialTime),
          )
        : await showTimePicker(context: context, initialTime: initialTime);
    if (time == null) return null;
    return DateTime(date.year, date.month, date.day, time.hour, time.minute);
  }

  void _startTimer() {
    setState(() {
      _stopwatch
        ..reset()
        ..start();
      _startedAt = DateTime.now();
      _endedAt = null;
      _timerStarted = true;
      _timerRunning = true;
      _timerFinished = false;
      _durationEdited = false;
      _durationController.clear();
    });
    _ticker?.cancel();
    _ticker = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() {});
    });
  }

  void _pauseTimer() {
    _stopwatch.stop();
    _ticker?.cancel();
    setState(() => _timerRunning = false);
  }

  void _switchBreastSide() {
    setState(() {
      final nextSide = _breastSides.contains('left') ? 'right' : 'left';
      _breastSides
        ..clear()
        ..add(nextSide);
    });
  }

  void _resumeTimer() {
    _stopwatch.start();
    setState(() {
      _timerRunning = true;
      _endedAt = null;
    });
    _ticker?.cancel();
    _ticker = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() {});
    });
  }

  void _finishTimer() {
    _stopwatch.stop();
    _ticker?.cancel();
    final minutes = _stopwatch.elapsed.inSeconds / 60;
    setState(() {
      _timerRunning = false;
      _timerFinished = true;
      _endedAt = DateTime.now();
      _durationController.text = minutes.toStringAsFixed(1);
      _durationEdited = false;
    });
  }

  void _saveWithoutTimer() {
    final wasTimerStarted = _timerStarted;
    final hasManualDuration = _durationEdited;
    _stopwatch
      ..stop()
      ..reset();
    _ticker?.cancel();
    setState(() {
      _timerStarted = false;
      _timerRunning = false;
      _timerFinished = false;
      if (wasTimerStarted && !hasManualDuration) {
        _durationController.clear();
      }
      _durationEdited = hasManualDuration;
      if (wasTimerStarted) _endedAt = null;
    });
    _save();
  }

  void _save() {
    final type = widget.type;
    final title = _titleController.text.trim();
    final endAt = _timerStarted && _endedAt == null ? DateTime.now() : _endedAt;
    final requiresTitle =
        type == CareEntryType.observation ||
        type == CareEntryType.healthVisit ||
        type == CareEntryType.exam ||
        type == CareEntryType.symptom ||
        type == CareEntryType.medication ||
        type == CareEntryType.solidFood ||
        type == CareEntryType.soothing ||
        (type == CareEntryType.feeding && _feedingMethods.contains('other')) ||
        (type == CareEntryType.measurement && _category == 'other');
    if (requiresTitle && title.isEmpty) {
      setState(() => _validationMessage = 'Dodaj krótką nazwę tego wpisu.');
      return;
    }
    if (type == CareEntryType.feeding && _feedingMethods.isEmpty) {
      setState(() => _validationMessage = 'Wybierz rodzaj karmienia.');
      return;
    }
    if (endAt != null && !endAt.isAfter(_startedAt)) {
      setState(
        () =>
            _validationMessage = 'Koniec zapisu musi być później niż początek.',
      );
      return;
    }
    if (type == CareEntryType.feeding &&
        _feedingMethods.contains('breastfeeding')) {
      final rawDuration = _durationController.text.trim().replaceAll(',', '.');
      final durationMinutes = rawDuration.isEmpty
          ? null
          : double.tryParse(rawDuration);
      if (rawDuration.isNotEmpty &&
          (durationMinutes == null ||
              !durationMinutes.isFinite ||
              durationMinutes < 0)) {
        setState(() => _validationMessage = 'Sprawdź wpisany czas karmienia.');
        return;
      }
    }

    final hasBottleMethod =
        type == CareEntryType.feeding &&
        _feedingMethods.any((method) => method != 'breastfeeding');
    final amountIsApplicable =
        !_isB8HealthEntry && (type != CareEntryType.feeding || hasBottleMethod);
    final rawAmount = amountIsApplicable
        ? _amountController.text.trim().replaceAll(',', '.')
        : '';
    final amount = rawAmount.isEmpty ? null : double.tryParse(rawAmount);
    if (rawAmount.isNotEmpty &&
        (amount == null || !amount.isFinite || amount < 0)) {
      setState(() => _validationMessage = 'Sprawdź wpisaną wartość.');
      return;
    }
    if (type == CareEntryType.measurement && amount == null) {
      setState(() => _validationMessage = 'Wpisz wartość pomiaru.');
      return;
    }
    if (type == CareEntryType.measurement &&
        _unitController.text.trim().isEmpty) {
      setState(() => _validationMessage = 'Wpisz jednostkę pomiaru.');
      return;
    }

    final durationSeconds = _durationSeconds();
    final storagePlace = _storagePlaceController.text.trim();
    var note = _emptyToNull(_noteController.text);
    if (widget.voiceTranscript != null && _includeVoiceTranscriptAsNote) {
      final transcript = _emptyToNull(_voiceTranscriptController.text);
      if (transcript != null) {
        final transcriptNote = 'Rozpoznany tekst: $transcript';
        note = note == null ? transcriptNote : '$transcriptNote\n$note';
      }
    }
    final entry = CareEntry(
      id:
          widget.initialEntry?.id ??
          DateTime.now().microsecondsSinceEpoch.toString(),
      type: type,
      startedAt: _startedAt,
      endedAt: endAt,
      durationSeconds: durationSeconds,
      feedingMethods: type == CareEntryType.feeding
          ? _feedingMethods.toList()
          : const [],
      breastSides:
          (type == CareEntryType.feeding || type == CareEntryType.pumping)
          ? _breastSides.toList()
          : const [],
      category: type == CareEntryType.milkStorage
          ? (storagePlace.isEmpty ? null : storagePlace)
          : _category,
      title: title.isEmpty ? null : title,
      amount: amount,
      unit: _unitForSave(amount),
      source: _emptyToNull(_sourceController.text),
      note: note,
    );
    Navigator.of(context).pop(entry);
  }

  int? _durationSeconds() {
    if (widget.type == CareEntryType.sleep) {
      if (_endedAt != null) {
        return _endedAt!.difference(_startedAt).inSeconds;
      }
      if (_timerStarted) return _stopwatch.elapsed.inSeconds;
      return widget.initialEntry?.durationSeconds;
    }
    if (widget.type == CareEntryType.feeding) {
      if (!_feedingMethods.contains('breastfeeding')) return null;
      if (_timerStarted && !_durationEdited) {
        return _stopwatch.elapsed.inSeconds;
      }
      final value = double.tryParse(
        _durationController.text.trim().replaceAll(',', '.'),
      );
      if (value != null && value >= 0) return (value * 60).round();
      return null;
    }
    return widget.initialEntry?.durationSeconds;
  }

  String? _unitForSave(double? amount) {
    if (amount == null) return null;
    if (widget.type == CareEntryType.measurement) {
      return _unitController.text.trim();
    }
    return 'ml';
  }

  String? _emptyToNull(String value) {
    final trimmed = value.trim();
    return trimmed.isEmpty ? null : trimmed;
  }
}

class _SafetyGuidanceCard extends StatelessWidget {
  final String title;
  final String summary;
  final List<String> points;

  const _SafetyGuidanceCard({
    required this.title,
    required this.summary,
    required this.points,
  });

  @override
  Widget build(BuildContext context) {
    final textStyle = LullabayTypography.labelSmall.copyWith(
      color: context.lullabayColors.mutedText,
      height: 1.4,
    );

    return Container(
      margin: const EdgeInsets.only(top: 12),
      decoration: BoxDecoration(
        color: context.lullabayColors.cream,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: context.lullabayColors.sage.withOpacity(0.65),
        ),
      ),
      child: Material(
        type: MaterialType.transparency,
        borderRadius: BorderRadius.circular(14),
        clipBehavior: Clip.antiAlias,
        child: Theme(
          data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
          child: ExpansionTile(
            leading: Icon(
              Icons.health_and_safety_outlined,
              color: context.lullabayColors.leaf,
            ),
            title: Text(
              title,
              style: LullabayTypography.bodyMedium.copyWith(
                color: context.lullabayColors.charcoal,
                fontWeight: FontWeight.w600,
              ),
            ),
            subtitle: Text(summary, style: textStyle),
            tilePadding: const EdgeInsets.symmetric(
              horizontal: 14,
              vertical: 4,
            ),
            childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
            expandedCrossAxisAlignment: CrossAxisAlignment.start,
            children: [
              for (final point in points)
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Padding(
                        padding: const EdgeInsets.only(top: 6),
                        child: Icon(
                          Icons.circle,
                          size: 5,
                          color: context.lullabayColors.leaf.withOpacity(0.85),
                        ),
                      ),
                      const SizedBox(width: 9),
                      Expanded(child: Text(point, style: textStyle)),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

IconData _iconForType(CareEntryType type) => switch (type) {
  CareEntryType.feeding => Icons.restaurant_outlined,
  CareEntryType.pumping => Icons.water_drop_outlined,
  CareEntryType.milkStorage => Icons.kitchen_outlined,
  CareEntryType.sleep => Icons.bedtime_outlined,
  CareEntryType.diaper => Icons.child_friendly_outlined,
  CareEntryType.observation => Icons.visibility_outlined,
  CareEntryType.healthVisit => Icons.medical_information_outlined,
  CareEntryType.exam => Icons.science_outlined,
  CareEntryType.symptom => Icons.healing_outlined,
  CareEntryType.medication => Icons.local_pharmacy_outlined,
  CareEntryType.measurement => Icons.monitor_weight_outlined,
  CareEntryType.soothing => Icons.favorite_border,
  CareEntryType.solidFood => Icons.lunch_dining_outlined,
};

String _entrySummary(CareEntry entry) {
  final parts = <String>[];
  if (entry.title != null) parts.add(entry.title!);
  if (entry.category != null) parts.add(_categoryLabel(entry.category!));

  if (entry.type == CareEntryType.feeding) {
    for (final method in entry.feedingMethods) {
      if (method == 'other' && entry.title != null) continue;
      parts.add(_feedingMethodLabel(method));
    }
    if (entry.breastSides.isNotEmpty) {
      parts.add('Strona: ${entry.breastSides.map(_sideLabel).join(', ')}');
    }
  }
  if (entry.type == CareEntryType.pumping && entry.breastSides.isNotEmpty) {
    parts.add('Strona: ${entry.breastSides.map(_sideLabel).join(', ')}');
  }
  if (entry.amount != null) {
    parts.add('${_number(entry.amount!)} ${entry.unit ?? ''}'.trim());
  }
  if (entry.durationSeconds != null) {
    parts.add(
      'Czas zapisu: ${_formatDuration(Duration(seconds: entry.durationSeconds!))}',
    );
  }
  if (entry.endedAt != null) {
    parts.add('Koniec: ${_formatDateTime(entry.endedAt!)}');
  }
  if (entry.source != null) parts.add(entry.source!);
  if (entry.type == CareEntryType.feeding && entry.feedingMethods.isEmpty) {
    if (parts.isEmpty) return 'Zapis karmienia — metoda niepodana';
    parts.insert(0, 'Metoda niepodana');
  }
  return parts.join(' • ');
}

String _categoryLabel(String category) => switch (category) {
  'nap' => 'Drzemka',
  'night' => 'Sen nocny',
  'wet' => 'Mocz',
  'stool' => 'Stolec',
  'both' => 'Mocz i stolec',
  'weight' => 'Waga',
  'length' => 'Długość',
  'head' => 'Obwód głowy',
  'temperature' => 'Temperatura',
  'other' => 'Inne',
  _ => category,
};

String _feedingMethodLabel(String method) => switch (method) {
  'breastfeeding' => 'Karmienie piersią',
  'expressed_milk' => 'Mleko odciągnięte',
  'formula' => 'Mieszanka',
  'other' => 'Inny typ karmienia',
  _ => method,
};

String _sideLabel(String side) => switch (side) {
  'left' => 'lewa',
  'right' => 'prawa',
  'both' => 'obie',
  _ => side,
};

String _defaultUnit(CareEntryType type, String? category) {
  if (type == CareEntryType.measurement) {
    return switch (category) {
      'weight' => 'g',
      'length' || 'head' => 'cm',
      'temperature' => '°C',
      _ => '',
    };
  }
  if (type == CareEntryType.feeding ||
      type == CareEntryType.pumping ||
      type == CareEntryType.milkStorage) {
    return 'ml';
  }
  return '';
}

String _number(double value) => value == value.roundToDouble()
    ? value.toStringAsFixed(0)
    : value.toString();

String _formatDuration(Duration duration) {
  final hours = duration.inHours;
  final minutes = duration.inMinutes.remainder(60);
  final seconds = duration.inSeconds.remainder(60);
  if (hours > 0) {
    return '${hours.toString().padLeft(2, '0')}:'
        '${minutes.toString().padLeft(2, '0')}:'
        '${seconds.toString().padLeft(2, '0')}';
  }
  return '${minutes.toString().padLeft(2, '0')}:'
      '${seconds.toString().padLeft(2, '0')}';
}

String _formatDateTime(DateTime value) =>
    '${value.day.toString().padLeft(2, '0')}.${value.month.toString().padLeft(2, '0')}.${value.year} '
    '${value.hour.toString().padLeft(2, '0')}:${value.minute.toString().padLeft(2, '0')}';
