import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:lullabay/core/design/colors.dart';
import 'package:lullabay/core/design/illustrations.dart';
import 'package:lullabay/core/design/typography.dart';
import 'package:lullabay/core/providers/profile_providers.dart';
import 'package:lullabay/core/utils/profile_measurement_parser.dart';
import 'package:lullabay/data/models/onboarding_quick_preset.dart';
import 'package:lullabay/data/models/user_profile.dart';

/// Pięcioetapowy onboarding. Profil i ustawienia są zapisywane lokalnie.
/// Rola i data są wymagane dla wybranych etapów; tryb wiedzy ogólnej ich nie wymaga.
class OnboardingScreen extends ConsumerStatefulWidget {
  const OnboardingScreen({super.key});

  @override
  ConsumerState<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends ConsumerState<OnboardingScreen> {
  static const int _stepCount = 5;

  int _step = 0;
  OnboardingQuickPreset? _quickPreset;
  ProfileStatus? _status;
  ProfileGender? _gender;
  ProfileRole? _role;
  DateTime? _dueDate;
  DateTime? _birthDate;
  final Set<String> _interests = <String>{};
  late final TextEditingController _lengthController;
  late final TextEditingController _weightController;
  String? _lengthError;
  String? _weightError;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _lengthController = TextEditingController();
    _weightController = TextEditingController();
  }

  @override
  void dispose() {
    _lengthController.dispose();
    _weightController.dispose();
    super.dispose();
  }

  Future<void> _next() async {
    if (_saving) return;
    if (_step == 1 && _status == null) {
      _showMessage('Wybierz etap albo „Tylko szukam wiedzy”.');
      return;
    }
    if (_step == 2 && !_validateDetails()) return;
    if (_step == _stepCount - 1) {
      await _saveProfile(skipDetails: false);
      return;
    }
    setState(() => _step++);
  }

  void _previous() {
    if (_step == 0 || _saving) return;
    setState(() => _step--);
  }

  Future<void> _skipDetails() async {
    if (_saving) return;
    // Skipping the personal details starts in the general-knowledge mode,
    // rather than saving an incomplete pregnancy or child stage.
    await _saveProfile(
      status: ProfileStatus.knowledge,
      skipDetails: true,
    );
  }

  Future<void> _skipOnboarding() async {
    if (_saving) return;
    await _saveProfile(
      status: ProfileStatus.knowledge,
      skipDetails: true,
    );
  }

  Future<void> _primaryAction() async {
    final preset = _quickPreset;
    if (_step == 0 && preset != null) {
      await _saveQuickPreset(preset);
      return;
    }
    await _next();
  }

  Future<void> _saveQuickPreset(OnboardingQuickPreset preset) async {
    if (_saving) return;
    await _persistProfile(preset.toProfile(updatedAt: DateTime.now()));
  }

  Future<void> _continueFullFlow() async {
    if (_saving) return;
    final preset = _quickPreset;
    if (preset != null) {
      setState(() {
        _interests
          ..clear()
          ..addAll(preset.interests);
      });
    }
    await _next();
  }

  Future<void> _saveProfile({
    ProfileStatus? status,
    required bool skipDetails,
  }) async {
    final selectedStatus = status ?? _status ?? ProfileStatus.knowledge;
    final profile = UserProfile(
      status: selectedStatus,
      gender: skipDetails ? null : _gender,
      role: skipDetails || selectedStatus.isGeneralMode ? null : _role,
      dueDate: !skipDetails && selectedStatus == ProfileStatus.pregnancy
          ? _dueDate
          : null,
      birthDate: !skipDetails && selectedStatus == ProfileStatus.baby
          ? _birthDate
          : null,
      interests: skipDetails ? const [] : _interests.toList(),
      babyLengthCm: !skipDetails && selectedStatus == ProfileStatus.pregnancy
          ? ProfileMeasurementParser.parse(_lengthController.text)
          : null,
      babyWeightG: !skipDetails && selectedStatus == ProfileStatus.pregnancy
          ? ProfileMeasurementParser.parse(_weightController.text)
          : null,
      updatedAt: DateTime.now(),
    );

    await _persistProfile(profile);
  }

  Future<void> _persistProfile(UserProfile profile) async {
    setState(() => _saving = true);
    try {
      await ref.read(userProfileProvider.notifier).save(profile);
      if (!mounted) return;
      final savedProfile = ref.read(userProfileProvider).asData?.value;
      if (savedProfile == null) {
        setState(() => _saving = false);
        _showMessage('Nie udało się zapisać profilu. Spróbuj ponownie.');
        return;
      }
      context.go('/');
    } catch (_) {
      if (!mounted) return;
      setState(() => _saving = false);
      _showMessage('Nie udało się zapisać profilu. Spróbuj ponownie.');
    }
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  bool _validateDetails() {
    final status = _status;
    if (status == null) {
      _showMessage('Wybierz etap albo „Tylko szukam wiedzy”.');
      return false;
    }
    if (status.isGeneralMode) return true;

    if (_role == null || !availableRolesFor(status).contains(_role)) {
      _showMessage('Wybierz rolę lub „Wolę nie określać”.');
      return false;
    }
    if (status == ProfileStatus.pregnancy && _dueDate == null) {
      _showMessage('Wybierz przewidywany termin porodu, aby dopasować etap.');
      return false;
    }
    if (status == ProfileStatus.baby && _birthDate == null) {
      _showMessage('Wybierz datę urodzenia dziecka, aby dopasować etap.');
      return false;
    }
    if (status == ProfileStatus.pregnancy) {
      final lengthError = ProfileMeasurementParser.validationError(
        _lengthController.text,
        label: 'Wzrost',
      );
      final weightError = ProfileMeasurementParser.validationError(
        _weightController.text,
        label: 'Waga',
      );
      setState(() {
        _lengthError = lengthError;
        _weightError = weightError;
      });
      if (lengthError != null || weightError != null) {
        _showMessage('Sprawdź wpisane pomiary.');
        return false;
      }
    }
    return true;
  }

  String _formatDate(DateTime date) =>
      '${date.day.toString().padLeft(2, '0')}.${date.month.toString().padLeft(2, '0')}.${date.year}';

  Future<void> _pickDate({required bool isDueDate}) async {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final current = isDueDate ? _dueDate : _birthDate;
    final firstDate = isDueDate
        ? today.subtract(const Duration(days: 300))
        : today.subtract(const Duration(days: 730));
    final lastDate = isDueDate ? today.add(const Duration(days: 300)) : today;
    final candidate = current == null ? today : DateUtils.dateOnly(current);
    final initialDate = candidate.isBefore(firstDate)
        ? firstDate
        : candidate.isAfter(lastDate)
            ? lastDate
            : candidate;
    final picked = await showDatePicker(
      context: context,
      initialDate: initialDate,
      firstDate: firstDate,
      lastDate: lastDate,
    );
    if (picked == null || !mounted) return;
    setState(() {
      if (isDueDate) {
        _dueDate = picked;
      } else {
        _birthDate = picked;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return PopScope<Object?>(
      canPop: _step == 0 && !_saving,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && !_saving && _step > 0) _previous();
      },
      child: Scaffold(
        backgroundColor: context.lullabayColors.sand,
        body: SafeArea(
          child: Column(
            children: [
              _buildProgressHeader(),
              Expanded(
                child: AnimatedSwitcher(
                  duration: MediaQuery.disableAnimationsOf(context)
                      ? Duration.zero
                      : const Duration(milliseconds: 220),
                  child: KeyedSubtree(
                    key: ValueKey(_step),
                    child: _buildStepContent(),
                  ),
                ),
              ),
              _buildBottomActions(),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildProgressHeader() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(6, 0, 14, 4),
      child: Row(
        children: [
          IconButton(
            tooltip: 'Wstecz',
            onPressed: _step == 0 || _saving ? null : _previous,
            icon: Icon(Icons.arrow_back, color: context.lullabayColors.charcoal),
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Text(
                      'Krok ${_step + 1} z $_stepCount',
                      style: LullabayTypography.labelSmall.copyWith(
                        fontSize: 12,
                        color: context.lullabayColors.mutedText,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const Spacer(),
                    TextButton(
                      onPressed: _saving ? null : _skipOnboarding,
                      style: TextButton.styleFrom(
                        foregroundColor: context.lullabayColors.leaf,
                        padding: const EdgeInsets.symmetric(horizontal: 6),
                        minimumSize: const Size(48, 48),
                      ),
                      child: const Text('Pomiń'),
                    ),
                  ],
                ),
                Row(
                  children: [
                    for (var index = 0; index < _stepCount; index++) ...[
                      if (index > 0) const SizedBox(width: 5),
                      Expanded(
                        child: AnimatedContainer(
                          duration: MediaQuery.disableAnimationsOf(context)
                              ? Duration.zero
                              : const Duration(milliseconds: 180),
                          height: 4,
                          decoration: BoxDecoration(
                            color: index <= _step
                                ? context.lullabayColors.leaf
                                : context.lullabayColors.sage.withOpacity(0.42),
                            borderRadius: BorderRadius.circular(8),
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStepContent() {
    switch (_step) {
      case 0:
        return _buildWelcomeStep();
      case 1:
        return _buildStageStep();
      case 2:
        return _buildDetailsStep();
      case 3:
        return _buildInterestsStep();
      case 4:
      default:
        return _buildReviewStep();
    }
  }

  Widget _page(List<Widget> children) {
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(22, 14, 22, 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: children,
      ),
    );
  }

  Widget _buildWelcomeStep() {
    return _page([
      Center(
        child: Container(
          width: 76,
          height: 76,
          decoration: BoxDecoration(
            color: context.lullabayColors.sage.withOpacity(0.32),
            shape: BoxShape.circle,
          ),
          child: Icon(
            Icons.spa_outlined,
            color: context.lullabayColors.leaf,
            size: 38,
          ),
        ),
      ),
      const SizedBox(height: 24),
      Text(
        'Witaj w Lullabay',
        style: LullabayTypography.displayLarge.copyWith(
          fontSize: 30,
          color: context.lullabayColors.clay,
        ),
      ),
      const SizedBox(height: 8),
      Text(
        'Spokojny przewodnik po wiedzy o ciąży, rodzicielstwie i codziennej opiece — w Twoim tempie.',
        style: LullabayTypography.bodyMedium.copyWith(
          color: context.lullabayColors.mutedText,
          height: 1.5,
        ),
      ),
      const SizedBox(height: 20),
      _InfoPanel(
        icon: Icons.phone_iphone,
        title: 'Bez konta i lokalnie',
        description:
            'Profil i ustawienia zostają na tym urządzeniu. Możesz je zmienić lub usunąć w każdej chwili.',
      ),
      const SizedBox(height: 12),
      _InfoPanel(
        icon: Icons.menu_book_outlined,
        title: 'Wybierasz, co jest dla Ciebie ważne',
        description:
            'Personalizacja pomaga znaleźć materiały, ale cały katalog Wiedza pozostaje dostępny.',
      ),
      const SizedBox(height: 22),
      Text(
        'Szybki start (opcjonalnie)',
        style: LullabayTypography.bodyMedium.copyWith(
          color: context.lullabayColors.charcoal,
          fontWeight: FontWeight.w700,
        ),
      ),
      const SizedBox(height: 5),
      Text(
        'Wybierz zestaw tematów i rozpocznij bez wypełniania profilu etapowego.',
        style: LullabayTypography.labelSmall.copyWith(
          color: context.lullabayColors.mutedText,
          height: 1.4,
        ),
      ),
      const SizedBox(height: 10),
      Wrap(
        spacing: 8,
        runSpacing: 8,
        children: OnboardingQuickPreset.values.map((preset) {
          final selected = _quickPreset == preset;
          return ChoiceChip(
            label: Text(preset.label),
            selected: selected,
            onSelected: _saving
                ? null
                : (value) => setState(() {
                    _quickPreset = value ? preset : null;
                  }),
            selectedColor: context.lullabayColors.sage.withOpacity(0.45),
            backgroundColor: context.lullabayColors.cream,
            side: BorderSide(
              color: selected
                  ? context.lullabayColors.leaf
                  : context.lullabayColors.clay.withOpacity(0.25),
            ),
          );
        }).toList(),
      ),
      if (_quickPreset != null) ...[
        const SizedBox(height: 10),
        _InfoPanel(
          icon: Icons.tune,
          title: _quickPreset!.label,
          description:
              '${_quickPreset!.description} Zapisze tylko wybrane tematy. Etap, rola, płeć/perspektywa, daty i pomiary pozostaną puste. Ten skrót nie prosi o uprawnienia ani nie włącza powiadomień, synchronizacji czy udostępniania; wybór zmienisz później w profilu. W pełnym onboardingu tematy będą wstępnie zaznaczone.',
        ),
      ],
    ]);
  }

  Widget _buildStageStep() {
    return _page([
      const SizedBox(height: 8),
      Center(
        child: Column(
          children: [
            Text(
              'Wybierz etap,\nna którym jesteś',
              textAlign: TextAlign.center,
              style: LullabayTypography.displayLarge.copyWith(
                fontSize: 23,
                height: 1.15,
                color: context.lullabayColors.charcoal,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Dzięki temu dopasujemy porady i kalendarz do Twoich potrzeb.',
              textAlign: TextAlign.center,
              style: LullabayTypography.bodyMedium.copyWith(
                fontSize: 13,
                color: context.lullabayColors.mutedText,
                height: 1.4,
              ),
            ),
          ],
        ),
      ),
      const SizedBox(height: 20),
      _StageChoiceCard(
        icon: Icons.eco_outlined,
        imageAsset: LullabayIllustrations.seedling,
        label: 'Planuję dziecko',
        selected: _status == ProfileStatus.planning,
        onTap: () => setState(() {
          _status = ProfileStatus.planning;
          _normalizeRole();
        }),
      ),
      const SizedBox(height: 9),
      _StageChoiceCard(
        icon: Icons.pregnant_woman,
        imageAsset: LullabayIllustrations.pregnancy,
        label: 'Jestem w ciąży',
        selected: _status == ProfileStatus.pregnancy,
        onTap: () => setState(() {
          _status = ProfileStatus.pregnancy;
          _normalizeRole();
        }),
      ),
      const SizedBox(height: 9),
      _StageChoiceCard(
        icon: Icons.baby_changing_station,
        imageAsset: LullabayIllustrations.caregiverBaby,
        label: 'Jestem rodzicem / opiekunem',
        selected: _status == ProfileStatus.baby,
        onTap: () => setState(() {
          _status = ProfileStatus.baby;
          _normalizeRole();
        }),
      ),
      const SizedBox(height: 9),
      _StageChoiceCard(
        icon: Icons.menu_book_outlined,
        imageAsset: LullabayIllustrations.openBook,
        label: 'Tylko szukam wiedzy',
        selected: _status == ProfileStatus.knowledge,
        onTap: () => setState(() {
          _status = ProfileStatus.knowledge;
          _normalizeRole();
        }),
      ),
    ]);
  }

  void _normalizeRole() {
    final currentStatus = _status;
    if (currentStatus == null ||
        !availableRolesFor(currentStatus).contains(_role)) {
      _role = null;
    }
  }

  Widget _buildDetailsStep() {
    final status = _status ?? ProfileStatus.knowledge;
    return _page([
      Text(
        'Dopasuj podpowiedzi',
        style: LullabayTypography.displayLarge.copyWith(
          fontSize: 27,
          color: context.lullabayColors.charcoal,
        ),
      ),
      const SizedBox(height: 8),
      Text(
        status == ProfileStatus.knowledge
            ? 'W trybie wiedzy ogólnej nie potrzebujemy roli ani dat. Perspektywa i zainteresowania są opcjonalne.'
            : status == ProfileStatus.planning
                ? 'Wybierz rolę; na etapie planowania daty nie są potrzebne. Perspektywa i zainteresowania pozostają opcjonalne.'
                : 'Wybierz rolę i datę, aby dopasować etap. Perspektywa, zainteresowania i pomiary pozostają opcjonalne.',
        style: LullabayTypography.bodyMedium.copyWith(
          color: context.lullabayColors.mutedText,
          height: 1.45,
        ),
      ),
      const SizedBox(height: 20),
      Text(
        'Perspektywa treści (opcjonalnie)',
        style: LullabayTypography.bodyMedium.copyWith(
          fontWeight: FontWeight.w700,
        ),
      ),
      const SizedBox(height: 4),
      Text(
        'Nie określa Twojej roli ani tego, kto jest w ciąży.',
        style: LullabayTypography.labelSmall.copyWith(
          color: context.lullabayColors.mutedText,
        ),
      ),
      const SizedBox(height: 8),
      Wrap(
        spacing: 8,
        runSpacing: 8,
        children: ProfileGender.values.map((gender) {
          final selected = _gender == gender;
          return ChoiceChip(
            label: Text(gender.label),
            selected: selected,
            onSelected: (value) =>
                setState(() => _gender = value ? gender : null),
            selectedColor: context.lullabayColors.sage.withOpacity(0.45),
            backgroundColor: context.lullabayColors.cream,
            side: BorderSide(
              color: selected
                  ? context.lullabayColors.leaf
                  : context.lullabayColors.clay.withOpacity(0.25),
            ),
            labelStyle: LullabayTypography.labelSmall.copyWith(
              color: selected ? context.lullabayColors.leaf : context.lullabayColors.charcoal,
              fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
            ),
          );
        }).toList(),
      ),
      const SizedBox(height: 18),
      if (!status.isGeneralMode) ...[
        Text(
          'Kim jesteś na tym etapie?',
          style: LullabayTypography.bodyMedium.copyWith(
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          'Wybierz rolę albo „Wolę nie określać”.',
          style: LullabayTypography.labelSmall.copyWith(
            color: context.lullabayColors.mutedText,
          ),
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: availableRolesFor(status).map((role) {
            final selected = _role == role;
            return ChoiceChip(
              label: Text(role.label),
              selected: selected,
              onSelected: (value) =>
                  setState(() => _role = value ? role : null),
              selectedColor: context.lullabayColors.sage.withOpacity(0.45),
              backgroundColor: context.lullabayColors.cream,
              side: BorderSide(
                color: selected
                    ? context.lullabayColors.leaf
                    : context.lullabayColors.clay.withOpacity(0.25),
              ),
              labelStyle: LullabayTypography.labelSmall.copyWith(
                color: selected ? context.lullabayColors.leaf : context.lullabayColors.charcoal,
              ),
            );
          }).toList(),
        ),
        const SizedBox(height: 18),
      ] else ...[
        _InfoPanel(
          icon: Icons.menu_book_outlined,
          title: 'Bez dat i roli',
          description:
              'W trybie wiedzy ogólnej nie musisz podawać informacji o etapie ani o sobie.',
        ),
        const SizedBox(height: 18),
      ],
      if (status == ProfileStatus.pregnancy) ...[
        _DateSelector(
          label: 'Przewidywany termin porodu',
          value: _dueDate,
          formatDate: _formatDate,
          onTap: () => _pickDate(isDueDate: true),
        ),
        const SizedBox(height: 6),
        Text(
          'Termin pozwala dopasować widok do tygodnia ciąży.',
          style: LullabayTypography.labelSmall.copyWith(
            fontSize: 12,
            color: context.lullabayColors.mutedText,
          ),
        ),
        const SizedBox(height: 8),
        ExpansionTile(
          tilePadding: const EdgeInsets.symmetric(horizontal: 12),
          childrenPadding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
          backgroundColor: context.lullabayColors.cream,
          collapsedBackgroundColor: context.lullabayColors.cream,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          collapsedShape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          title: const Text('Pomiary z wizyty (opcjonalnie)'),
          subtitle: const Text('Możesz uzupełnić wzrost i wagę dziecka'),
          children: [
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _lengthController,
                    keyboardType:
                        const TextInputType.numberWithOptions(decimal: true),
                    onChanged: (value) {
                      if (_lengthError != null) {
                        setState(() {
                          _lengthError = ProfileMeasurementParser.validationError(
                            value,
                            label: 'Wzrost',
                          );
                        });
                      }
                    },
                    decoration: InputDecoration(
                      labelText: 'Wzrost (cm)',
                      errorText: _lengthError,
                      filled: true,
                      fillColor: context.lullabayColors.sand,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: TextField(
                    controller: _weightController,
                    keyboardType: TextInputType.number,
                    onChanged: (value) {
                      if (_weightError != null) {
                        setState(() {
                          _weightError = ProfileMeasurementParser.validationError(
                            value,
                            label: 'Waga',
                          );
                        });
                      }
                    },
                    decoration: InputDecoration(
                      labelText: 'Waga (g)',
                      errorText: _weightError,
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
          ],
        ),
        const SizedBox(height: 18),
      ],
      if (status == ProfileStatus.baby) ...[
        _DateSelector(
          label: 'Data urodzenia dziecka',
          value: _birthDate,
          formatDate: _formatDate,
          onTap: () => _pickDate(isDueDate: false),
        ),
        const SizedBox(height: 6),
        Text(
          'Data pozwala dopasować widok do wieku dziecka.',
          style: LullabayTypography.labelSmall.copyWith(
            fontSize: 12,
            color: context.lullabayColors.mutedText,
          ),
        ),
        const SizedBox(height: 18),
      ],
      if (status == ProfileStatus.planning) ...[
        _InfoPanel(
          icon: Icons.favorite_border,
          title: 'Daty nie są potrzebne',
          description:
              'Możesz od razu przejść do tematów, które są dla Ciebie ważne.',
        ),
        const SizedBox(height: 18),
      ],
    ]);
  }

  Widget _buildInterestsStep() {
    return _page([
      Text(
        'Co Cię interesuje?',
        style: LullabayTypography.displayLarge.copyWith(
          fontSize: 27,
          color: context.lullabayColors.charcoal,
        ),
      ),
      const SizedBox(height: 8),
      Text(
        'Wybierz dowolną liczbę tematów lub pomiń ten krok. Wybór pomaga w podpowiedziach, ale nie ogranicza katalogu Wiedza.',
        style: LullabayTypography.bodyMedium.copyWith(
          color: context.lullabayColors.mutedText,
          height: 1.45,
        ),
      ),
      const SizedBox(height: 20),
      Wrap(
        spacing: 8,
        runSpacing: 8,
        children: availableInterests.map((interest) {
          final selected = _interests.contains(interest);
          return FilterChip(
            label: Text(interest),
            selected: selected,
            onSelected: (value) => setState(() {
              if (value) {
                _interests.add(interest);
              } else {
                _interests.remove(interest);
              }
            }),
            selectedColor: context.lullabayColors.sage.withOpacity(0.45),
            backgroundColor: context.lullabayColors.cream,
            side: BorderSide(
              color: selected
                  ? context.lullabayColors.leaf
                  : context.lullabayColors.clay.withOpacity(0.25),
            ),
            labelStyle: LullabayTypography.labelSmall.copyWith(
              color: selected ? context.lullabayColors.leaf : context.lullabayColors.charcoal,
            ),
          );
        }).toList(),
      ),
    ]);
  }

  Widget _buildReviewStep() {
    final status = _status ?? ProfileStatus.knowledge;
    final detailSummary = switch (status) {
      ProfileStatus.pregnancy => 'Termin porodu: ${_formatDate(_dueDate!)}',
      ProfileStatus.baby => 'Data urodzenia: ${_formatDate(_birthDate!)}',
      ProfileStatus.planning => 'Etap przygotowań — daty nie są potrzebne.',
      ProfileStatus.knowledge =>
        'Bez dat i roli. Cały katalog Wiedza pozostaje dostępny.',
      ProfileStatus.paused =>
        'Treści etapowe są wstrzymane; ustawienia można zmienić później.',
    };

    return _page([
      Center(
        child: Container(
          width: 68,
          height: 68,
          decoration: BoxDecoration(
            color: context.lullabayColors.sage.withOpacity(0.32),
            shape: BoxShape.circle,
          ),
          child: Icon(
            Icons.check_rounded,
            color: context.lullabayColors.leaf,
            size: 34,
          ),
        ),
      ),
      const SizedBox(height: 18),
      Text(
        'Gotowe na spokojny start',
        style: LullabayTypography.displayLarge.copyWith(
          fontSize: 27,
          color: context.lullabayColors.charcoal,
        ),
      ),
      const SizedBox(height: 8),
      Text(
        'Podsumowanie możesz zmienić później w profilu. Nie ma obowiązkowych zadań ani harmonogramu.',
        style: LullabayTypography.bodyMedium.copyWith(
          color: context.lullabayColors.mutedText,
          height: 1.45,
        ),
      ),
      const SizedBox(height: 18),
      _InfoPanel(
        icon: _statusIcon(status),
        title: status.label,
        description: detailSummary,
      ),
      if (!status.isGeneralMode && _role != null) ...[
        const SizedBox(height: 10),
        _InfoPanel(
          icon: Icons.person_outline,
          title: 'Twoja rola',
          description: _role!.label,
        ),
      ],
      if (_interests.isNotEmpty) ...[
        const SizedBox(height: 10),
        _InfoPanel(
          icon: Icons.tune,
          title: 'Wybrane tematy',
          description: _interests.join(' • '),
        ),
      ],
      const SizedBox(height: 14),
      Text(
        'Profil zapisujemy lokalnie na tym urządzeniu. Nie musisz zakładać konta.',
        style: LullabayTypography.labelSmall.copyWith(
          color: context.lullabayColors.mutedText,
          height: 1.45,
        ),
      ),
    ]);
  }

  IconData _statusIcon(ProfileStatus status) {
    switch (status) {
      case ProfileStatus.planning:
        return Icons.eco_outlined;
      case ProfileStatus.pregnancy:
        return Icons.pregnant_woman;
      case ProfileStatus.baby:
        return Icons.baby_changing_station;
      case ProfileStatus.knowledge:
        return Icons.menu_book_outlined;
      case ProfileStatus.paused:
        return Icons.pause_circle_outline;
    }
  }

  Widget _buildBottomActions() {
    final canContinue = _step != 1 || _status != null;
    final label = _step == 0
        ? (_quickPreset == null
            ? 'Dopasuj aplikację do siebie'
            : 'Rozpocznij z tym zestawem')
        : _step == _stepCount - 1
            ? 'Rozpocznij'
            : 'Dalej';

    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 6, 24, 12),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: _saving || !canContinue ? null : _primaryAction,
              style: ElevatedButton.styleFrom(
                backgroundColor: context.lullabayColors.leaf,
                foregroundColor: context.lullabayColors.cream,
                minimumSize: const Size.fromHeight(52),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(15),
                ),
              ),
              child: _saving
                  ?  SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: context.lullabayColors.cream,
                      ),
                    )
                  : Text(label),
            ),
          ),
          if (_step == 0 && _quickPreset != null)
            TextButton(
              onPressed: _saving ? null : _continueFullFlow,
              style: TextButton.styleFrom(
                foregroundColor: context.lullabayColors.leaf,
                minimumSize: const Size.fromHeight(44),
              ),
              child: const Text('Dopasuj krok po kroku'),
            ),
          if (_step == 0)
            TextButton.icon(
              onPressed: _saving
                  ? null
                  : () => context.push('/pokaz', extra: '/onboarding'),
              icon: const Icon(Icons.visibility_outlined),
              label: const Text('Zobacz pokaz dla bliskiej osoby'),
              style: TextButton.styleFrom(
                foregroundColor: context.lullabayColors.leaf,
                minimumSize: const Size.fromHeight(48),
              ),
            ),
          if (_step == 1)
            TextButton(
              onPressed: _saving ? null : _skipDetails,
              style: TextButton.styleFrom(
                foregroundColor: context.lullabayColors.leaf,
                minimumSize: const Size.fromHeight(48),
              ),
              child: const Text('Wprowadź dane później'),
            ),
        ],
      ),
    );
  }
}

class _StageChoiceCard extends StatelessWidget {
  final IconData icon;
  final String imageAsset;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _StageChoiceCard({
    required this.icon,
    required this.imageAsset,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: selected,
      label: label,
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(12),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(12),
          child: Container(
            constraints: const BoxConstraints(minHeight: 58),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: selected ? context.lullabayColors.mint : context.lullabayColors.cream,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: selected ? context.lullabayColors.primary : context.lullabayColors.border,
                width: selected ? 1.5 : 1,
              ),
            ),
            child: Row(
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: selected
                        ? context.lullabayColors.cream.withOpacity(0.8)
                        : context.lullabayColors.sand,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  alignment: Alignment.center,
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(9),
                    child: Image.asset(
                      imageAsset,
                      width: 40,
                      height: 40,
                      fit: BoxFit.cover,
                      cacheWidth: 120,
                      excludeFromSemantics: true,
                      errorBuilder: (context, error, stackTrace) => Icon(
                        icon,
                        size: 23,
                        color: context.lullabayColors.primaryDark,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    label,
                    style: LullabayTypography.bodyMedium.copyWith(
                      fontSize: 13,
                      color: context.lullabayColors.charcoal,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                if (selected)
                  Icon(
                    Icons.check_circle_rounded,
                    size: 20,
                    color: context.lullabayColors.primaryDark,
                  )
                else
                  const SizedBox(width: 20),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _DateSelector extends StatelessWidget {
  final String label;
  final DateTime? value;
  final String Function(DateTime date) formatDate;
  final VoidCallback onTap;

  const _DateSelector({
    required this.label,
    required this.value,
    required this.formatDate,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: context.lullabayColors.cream,
      borderRadius: BorderRadius.circular(15),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(15),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(15),
            border: Border.all(color: context.lullabayColors.clay.withOpacity(0.24)),
          ),
          child: Row(
            children: [
              Icon(Icons.event_outlined, color: context.lullabayColors.clay),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      label,
                      style: LullabayTypography.labelSmall.copyWith(
                        fontSize: 12,
                        color: context.lullabayColors.mutedText,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      value == null ? 'Wybierz datę' : formatDate(value!),
                      style: LullabayTypography.bodyMedium.copyWith(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
              Icon(Icons.chevron_right, color: context.lullabayColors.clay),
            ],
          ),
        ),
      ),
    );
  }
}

class _InfoPanel extends StatelessWidget {
  final IconData icon;
  final String title;
  final String description;

  const _InfoPanel({
    required this.icon,
    required this.title,
    required this.description,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: context.lullabayColors.cream,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: context.lullabayColors.sage.withOpacity(0.42)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: context.lullabayColors.leaf, size: 22),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: LullabayTypography.bodyMedium.copyWith(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  description,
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
