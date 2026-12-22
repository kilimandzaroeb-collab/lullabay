import 'package:flutter/material.dart';

import 'package:lullabay/core/design/colors.dart';
import 'package:lullabay/core/design/typography.dart';
import 'package:lullabay/core/utils/profile_measurement_parser.dart';
import 'package:lullabay/data/models/user_profile.dart';

/// Formularz profilu użytkownika — współdzielony przez ekran startowy
/// (onboarding) i ekran edycji profilu.
///
/// Użytkownik deklaruje etap lub ogólne przeglądanie wiedzy, opcjonalne daty,
/// potrzeby oraz — opcjonalnie — wzrost i wagę dziecka po wizycie u ginekologa.
class ProfileForm extends StatefulWidget {
  /// Istniejący profil (edycja) — null przy pierwszym uzupełnieniu.
  final UserProfile? initialProfile;

  /// Etykieta przycisku zapisu.
  final String submitLabel;

  /// Wywoływane po poprawnym wypełnieniu formularza.
  final Future<void> Function(UserProfile profile) onSave;

  const ProfileForm({
    super.key,
    this.initialProfile,
    required this.submitLabel,
    required this.onSave,
  });

  @override
  State<ProfileForm> createState() => _ProfileFormState();
}

class _ProfileFormState extends State<ProfileForm> {
  late ProfileStatus _status;
  ProfileGender? _gender;
  ProfileRole? _role;
  DateTime? _dueDate;
  DateTime? _birthDate;
  late Set<String> _interests;
  late TextEditingController _lengthController;
  late TextEditingController _weightController;
  String? _lengthError;
  String? _weightError;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final p = widget.initialProfile;
    _status = p?.status ?? ProfileStatus.pregnancy;
    _gender = p?.gender;
    _role = p?.role;
    _dueDate = p?.dueDate;
    _birthDate = p?.birthDate;
    _interests = (p?.interests ?? []).toSet();
    _lengthController = TextEditingController(
      text: p?.babyLengthCm != null ? p!.babyLengthCm!.toStringAsFixed(1) : '',
    );
    _weightController = TextEditingController(
      text: p?.babyWeightG != null ? p!.babyWeightG!.toStringAsFixed(0) : '',
    );
  }

  @override
  void dispose() {
    _lengthController.dispose();
    _weightController.dispose();
    super.dispose();
  }

  void _selectStatus(ProfileStatus status) {
    setState(() {
      _status = status;
      if ((status == ProfileStatus.pregnancy ||
              status == ProfileStatus.planning) &&
          _role == ProfileRole.father) {
        _role = ProfileRole.expectantFather;
      } else if (status == ProfileStatus.baby &&
          _role == ProfileRole.expectantFather) {
        _role = ProfileRole.father;
      } else if (!availableRolesFor(status).contains(_role)) {
        _role = null;
      }
    });
  }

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
    if (picked != null) {
      setState(() {
        if (isDueDate) {
          _dueDate = picked;
        } else {
          _birthDate = picked;
        }
      });
    }
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  Future<void> _submit() async {
    if (_status != ProfileStatus.knowledge) {
      if (_role == null || !availableRolesFor(_status).contains(_role)) {
        _showMessage('Wybierz rolę lub „Wolę nie określać”.');
        return;
      }
      if (_status == ProfileStatus.pregnancy && _dueDate == null) {
        _showMessage('Wybierz przewidywany termin porodu, aby kontynuować.');
        return;
      }
      if (_status == ProfileStatus.baby && _birthDate == null) {
        _showMessage('Wybierz datę urodzenia dziecka, aby kontynuować.');
        return;
      }
    }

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
      return;
    }

    setState(() => _saving = true);
    final profile = UserProfile(
      status: _status,
      gender: _gender,
      role: _status == ProfileStatus.knowledge ? null : _role,
      dueDate: _status == ProfileStatus.pregnancy ? _dueDate : null,
      birthDate: _status == ProfileStatus.baby ? _birthDate : null,
      interests: _interests.toList(),
      babyLengthCm: _status == ProfileStatus.pregnancy
          ? ProfileMeasurementParser.parse(_lengthController.text)
          : null,
      babyWeightG: _status == ProfileStatus.pregnancy
          ? ProfileMeasurementParser.parse(_weightController.text)
          : null,
      updatedAt: DateTime.now(),
    );
    try {
      await widget.onSave(profile);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // --- Status ---
        _FormSection(
          title: 'Wybierz etap lub tryb korzystania',
          description: 'Możesz zmienić ten wybór w każdej chwili.',
          child: LayoutBuilder(
            builder: (context, constraints) {
              final cardWidth = (constraints.maxWidth - 12) / 2;
              return Wrap(
                spacing: 12,
                runSpacing: 12,
                children: [
                  _StatusCard(
                    width: cardWidth,
                    icon: Icons.favorite_border,
                    label: 'Planuję dziecko',
                    selected: _status == ProfileStatus.planning,
                    onTap: () => _selectStatus(ProfileStatus.planning),
                  ),
                  _StatusCard(
                    width: cardWidth,
                    icon: Icons.pregnant_woman,
                    label: 'Jestem w ciąży',
                    selected: _status == ProfileStatus.pregnancy,
                    onTap: () => _selectStatus(ProfileStatus.pregnancy),
                  ),
                  _StatusCard(
                    width: cardWidth,
                    icon: Icons.baby_changing_station,
                    label: 'Rodzic / opiekun',
                    selected: _status == ProfileStatus.baby,
                    onTap: () => _selectStatus(ProfileStatus.baby),
                  ),
                  _StatusCard(
                    width: cardWidth,
                    icon: Icons.menu_book_outlined,
                    label: 'Tylko szukam wiedzy',
                    selected: _status == ProfileStatus.knowledge,
                    onTap: () => _selectStatus(ProfileStatus.knowledge),
                  ),
                ],
              );
            },
          ),
        ),
        const SizedBox(height: 14),
        _FormSection(
          title: 'Płeć / perspektywa treści (opcjonalnie)',
          description:
              'Opcjonalnie wybierz perspektywę kobiety lub mężczyzny — pomoże to '
              'dobrać materiały m.in. o wsparciu partnerki i roli ojca. Nie określa '
              'to, kto jest w ciąży ani Twojej roli. Możesz wybrać „Inna” lub '
              '„Wolę nie podawać”, albo pominąć to pytanie.',
          child: Wrap(
            spacing: 8,
            runSpacing: 8,
            children: ProfileGender.values.map((gender) {
              final selected = _gender == gender;
              return ChoiceChip(
                label: Text(gender.label),
                selected: selected,
                onSelected: (value) =>
                    setState(() => _gender = value ? gender : null),
                selectedColor: LullabayColors.mint,
                backgroundColor: LullabayColors.cream,
                labelStyle: LullabayTypography.labelSmall.copyWith(
                  color: selected
                      ? LullabayColors.leaf
                      : LullabayColors.charcoal,
                ),
              );
            }).toList(),
          ),
        ),
        if (_status != ProfileStatus.knowledge) ...[
          const SizedBox(height: 14),
          _FormSection(
            title: 'Kim jesteś na tym etapie?',
            description:
                'Rola pomaga dopasować język i podpowiedzi. Możesz wybrać '
                '„Wolę nie określać”.',
            child: Wrap(
              spacing: 8,
              runSpacing: 8,
              children: availableRolesFor(_status).map((role) {
                final selected = _role == role;
                return ChoiceChip(
                  label: Text(role.label),
                  selected: selected,
                  onSelected: (_) => setState(() => _role = role),
                  selectedColor: LullabayColors.mint,
                  backgroundColor: LullabayColors.cream,
                  labelStyle: LullabayTypography.labelSmall.copyWith(
                    color: selected
                        ? LullabayColors.leaf
                        : LullabayColors.charcoal,
                  ),
                );
              }).toList(),
            ),
          ),
        ],
        const SizedBox(height: 14),

        // --- Data ---
        if (_status == ProfileStatus.pregnancy) ...[
          _FormSection(
            title: 'Przewidywany termin porodu',
            description: 'Ta data pomaga dopasować materiały do etapu ciąży.',
            child: _DateField(
              label: 'Termin porodu',
              value: _dueDate,
              onTap: () => _pickDate(isDueDate: true),
            ),
          ),
          const SizedBox(height: 14),
          _FormSection(
            title: 'Wzrost i waga dziecka (opcjonalnie)',
            description: 'Po wizycie u ginekologa możesz nadpisać wartości średnie.',
            child: Row(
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
                      fillColor: LullabayColors.sand,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide: const BorderSide(color: LullabayColors.border),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide: const BorderSide(color: LullabayColors.border),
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
                      fillColor: LullabayColors.sand,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide: const BorderSide(color: LullabayColors.border),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide: const BorderSide(color: LullabayColors.border),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
        ],
        if (_status == ProfileStatus.baby) ...[
          _FormSection(
            title: 'Data urodzenia dziecka',
            description: 'Wiek dziecka pomoże uporządkować materiały w czasie.',
            child: _DateField(
              label: 'Data urodzenia dziecka',
              value: _birthDate,
              onTap: () => _pickDate(isDueDate: false),
            ),
          ),
          const SizedBox(height: 14),
        ],

        // --- Zainteresowania ---
        _FormSection(
          title: 'Co Cię interesuje?',
          description: 'Na tej podstawie dobierzemy materiały z literatury.',
          child: Wrap(
            spacing: 8,
            runSpacing: 8,
            children: availableInterests.map((interest) {
              final selected = _interests.contains(interest);
              return ChoiceChip(
                label: Text(interest),
                selected: selected,
                onSelected: (value) => setState(() {
                  if (value) {
                    _interests.add(interest);
                  } else {
                    _interests.remove(interest);
                  }
                }),
                selectedColor: LullabayColors.mint,
                backgroundColor: LullabayColors.cream,
                labelStyle: LullabayTypography.labelSmall.copyWith(
                  color: selected
                      ? LullabayColors.leaf
                      : LullabayColors.charcoal,
                ),
              );
            }).toList(),
          ),
        ),
        const SizedBox(height: 18),

        // --- Zapis ---
        SizedBox(
          width: double.infinity,
          child: ElevatedButton(
            onPressed: _saving ? null : _submit,
            style: ElevatedButton.styleFrom(
              backgroundColor: LullabayColors.primary,
              foregroundColor: LullabayColors.cream,
              minimumSize: const Size.fromHeight(52),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
            ),
            child: _saving
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: LullabayColors.cream,
                    ),
                  )
                : Text(widget.submitLabel),
          ),
        ),
      ],
    );
  }
}

class _FormSection extends StatelessWidget {
  final String title;
  final String? description;
  final Widget child;

  const _FormSection({
    required this.title,
    this.description,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: LullabayColors.cream,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: LullabayColors.sage.withOpacity(0.36)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: LullabayTypography.displayLarge.copyWith(
              fontSize: 17,
              height: 1.2,
              color: LullabayColors.charcoal,
            ),
          ),
          if (description != null) ...[
            const SizedBox(height: 5),
            Text(
              description!,
              style: LullabayTypography.labelSmall.copyWith(
                color: LullabayColors.mutedText,
                height: 1.4,
              ),
            ),
          ],
          const SizedBox(height: 12),
          child,
        ],
      ),
    );
  }
}

/// Karta wyboru kontekstu profilu.
class _StatusCard extends StatelessWidget {
  final double width;
  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _StatusCard({
    required this.width,
    required this.icon,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: width,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          constraints: const BoxConstraints(minHeight: 98),
          padding: const EdgeInsets.symmetric(vertical: 13, horizontal: 10),
          decoration: BoxDecoration(
            color: selected
                ? LullabayColors.mint.withOpacity(0.8)
                : LullabayColors.sand,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: selected ? LullabayColors.primary : LullabayColors.border,
              width: selected ? 1.5 : 1,
            ),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                icon,
                size: 28,
                color: selected ? LullabayColors.leaf : LullabayColors.clay,
              ),
              const SizedBox(height: 6),
              Text(
                label,
                style: LullabayTypography.labelSmall.copyWith(
                  fontSize: 12,
                  color: selected
                      ? LullabayColors.leaf
                      : LullabayColors.mutedText,
                  fontWeight: FontWeight.w600,
                ),
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Pole wyboru daty (termin porodu / data urodzenia).
class _DateField extends StatelessWidget {
  final String label;
  final DateTime? value;
  final VoidCallback onTap;

  const _DateField({
    required this.label,
    required this.value,
    required this.onTap,
  });

  String _format(DateTime d) =>
      '${d.day.toString().padLeft(2, '0')}.${d.month.toString().padLeft(2, '0')}.${d.year}';

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
        decoration: BoxDecoration(
          color: LullabayColors.sand,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: LullabayColors.border),
        ),
        child: Row(
          children: [
            const Icon(Icons.event, color: LullabayColors.clay),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    label,
                    style: LullabayTypography.labelSmall.copyWith(
                      color: LullabayColors.mutedText,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    value != null ? _format(value!) : 'Wybierz datę',
                    style: value != null
                        ? LullabayTypography.bodyMedium.copyWith(
                            color: LullabayColors.charcoal,
                            fontWeight: FontWeight.w600,
                          )
                        : LullabayTypography.labelSmall.copyWith(
                            color: LullabayColors.mutedText,
                          ),
                  ),
                ],
              ),
            ),
            const Icon(Icons.arrow_drop_down, color: LullabayColors.clay),
          ],
        ),
      ),
    );
  }
}
