import 'package:flutter/material.dart';

import 'package:lullabay/core/design/colors.dart';
import 'package:lullabay/core/design/typography.dart';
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
    final picked = await showDatePicker(
      context: context,
      initialDate: current ?? today,
      firstDate: isDueDate
          ? today
          : today.subtract(const Duration(days: 730)),
      lastDate: isDueDate
          ? today.add(const Duration(days: 300))
          : today,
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

  double? _parseDouble(String text) {
    final normalized = text.trim().replaceAll(',', '.');
    if (normalized.isEmpty) return null;
    return double.tryParse(normalized);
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

    setState(() => _saving = true);
    final profile = UserProfile(
      status: _status,
      gender: _gender,
      role: _status == ProfileStatus.knowledge ? null : _role,
      dueDate: _status == ProfileStatus.pregnancy ? _dueDate : null,
      birthDate: _status == ProfileStatus.baby ? _birthDate : null,
      interests: _interests.toList(),
      babyLengthCm: _status == ProfileStatus.pregnancy
          ? _parseDouble(_lengthController.text)
          : null,
      babyWeightG: _status == ProfileStatus.pregnancy
          ? _parseDouble(_weightController.text)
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
        Text(
          'Wybierz etap lub tryb korzystania',
          style: LullabayTypography.displayLarge.copyWith(
            fontSize: 20,
            color: LullabayColors.charcoal,
          ),
        ),
        const SizedBox(height: 12),
        LayoutBuilder(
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
        const SizedBox(height: 24),
        Text(
          'Płeć / perspektywa treści (opcjonalnie)',
          style: LullabayTypography.displayLarge.copyWith(
            fontSize: 20,
            color: LullabayColors.charcoal,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          'Opcjonalnie wybierz perspektywę kobiety lub mężczyzny — pomoże to '
          'dobrać materiały m.in. o wsparciu partnerki i roli ojca. Nie określa '
          'to, kto jest w ciąży ani Twojej roli. Możesz wybrać „Inna” lub '
          '„Wolę nie podawać”, albo pominąć to pytanie.',
          style: LullabayTypography.labelSmall.copyWith(
            color: LullabayColors.charcoal.withOpacity(0.6),
            height: 1.45,
          ),
        ),
        const SizedBox(height: 12),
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
              selectedColor: LullabayColors.sage.withOpacity(0.5),
              backgroundColor: LullabayColors.cream,
              labelStyle: LullabayTypography.labelSmall.copyWith(
                color: selected ? LullabayColors.leaf : LullabayColors.charcoal,
              ),
            );
          }).toList(),
        ),
        if (_status != ProfileStatus.knowledge) ...[
          const SizedBox(height: 24),
          Text(
            'Kim jesteś na tym etapie?',
            style: LullabayTypography.displayLarge.copyWith(
              fontSize: 20,
              color: LullabayColors.charcoal,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Rola pomaga dopasować język i podpowiedzi. Jeśli nie chcesz jej określać, wybierz „Wolę nie określać”.',
            style: LullabayTypography.labelSmall.copyWith(
              color: LullabayColors.charcoal.withOpacity(0.6),
            ),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: availableRolesFor(_status).map((role) {
              final selected = _role == role;
              return ChoiceChip(
                label: Text(role.label),
                selected: selected,
                onSelected: (_) => setState(() => _role = role),
                selectedColor: LullabayColors.sage.withOpacity(0.5),
                backgroundColor: LullabayColors.cream,
                labelStyle: LullabayTypography.labelSmall.copyWith(
                  color: selected ? LullabayColors.leaf : LullabayColors.charcoal,
                ),
              );
            }).toList(),
          ),
        ],
        const SizedBox(height: 28),

        // --- Data ---
        if (_status == ProfileStatus.pregnancy) ...[
          _DateField(
            label: 'Przewidywany termin porodu',
            value: _dueDate,
            onTap: () => _pickDate(isDueDate: true),
          ),
          const SizedBox(height: 24),
          Text(
            'Wzrost i waga dziecka (opcjonalnie)',
            style: LullabayTypography.displayLarge.copyWith(
              fontSize: 18,
              color: LullabayColors.charcoal,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Po wizycie u ginekologa — nadpiszą wartości średnie.',
            style: LullabayTypography.labelSmall.copyWith(
              color: LullabayColors.charcoal.withOpacity(0.6),
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _lengthController,
                  keyboardType:
                      const TextInputType.numberWithOptions(decimal: true),
                  decoration: InputDecoration(
                    labelText: 'Wzrost (cm)',
                    filled: true,
                    fillColor: LullabayColors.cream,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: BorderSide(
                        color: LullabayColors.clay.withOpacity(0.3),
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: TextField(
                  controller: _weightController,
                  keyboardType: TextInputType.number,
                  decoration: InputDecoration(
                    labelText: 'Waga (g)',
                    filled: true,
                    fillColor: LullabayColors.cream,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: BorderSide(
                        color: LullabayColors.clay.withOpacity(0.3),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 28),
        ],
        if (_status == ProfileStatus.baby) ...[
          _DateField(
            label: 'Data urodzenia dziecka',
            value: _birthDate,
            onTap: () => _pickDate(isDueDate: false),
          ),
          const SizedBox(height: 28),
        ],

        // --- Zainteresowania ---
        Text(
          'Co Cię interesuje?',
          style: LullabayTypography.displayLarge.copyWith(
            fontSize: 20,
            color: LullabayColors.charcoal,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          'Na tej podstawie dobierzemy materiały z literatury.',
          style: LullabayTypography.labelSmall.copyWith(
            color: LullabayColors.charcoal.withOpacity(0.6),
          ),
        ),
        const SizedBox(height: 12),
        Wrap(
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
              selectedColor: LullabayColors.sage.withOpacity(0.5),
              backgroundColor: LullabayColors.cream,
              labelStyle: LullabayTypography.labelSmall.copyWith(
                color: selected
                    ? LullabayColors.leaf
                    : LullabayColors.charcoal.withOpacity(0.7),
              ),
              side: BorderSide(
                color: selected
                    ? LullabayColors.leaf
                    : LullabayColors.clay.withOpacity(0.3),
              ),
            );
          }).toList(),
        ),
        const SizedBox(height: 36),

        // --- Zapis ---
        SizedBox(
          width: double.infinity,
          child: ElevatedButton(
            onPressed: _saving ? null : _submit,
            style: ElevatedButton.styleFrom(
              backgroundColor: LullabayColors.clay,
              foregroundColor: LullabayColors.cream,
              padding: const EdgeInsets.symmetric(vertical: 18),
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
        borderRadius: BorderRadius.circular(18),
        child: Container(
          constraints: const BoxConstraints(minHeight: 104),
          padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 10),
          decoration: BoxDecoration(
            color: selected
                ? LullabayColors.sage.withOpacity(0.35)
                : LullabayColors.cream,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: selected
                  ? LullabayColors.leaf
                  : LullabayColors.clay.withOpacity(0.25),
              width: selected ? 2 : 1,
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
                      : LullabayColors.charcoal.withOpacity(0.7),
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
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 18),
        decoration: BoxDecoration(
          color: LullabayColors.cream,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: LullabayColors.clay.withOpacity(0.25)),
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
                      color: LullabayColors.charcoal.withOpacity(0.6),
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
                            color: LullabayColors.charcoal.withOpacity(0.5),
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
