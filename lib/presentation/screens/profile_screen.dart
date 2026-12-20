import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:lullabay/core/design/colors.dart';
import 'package:lullabay/core/design/typography.dart';
import 'package:lullabay/core/providers/profile_providers.dart';
import 'package:lullabay/presentation/widgets/profile_form.dart';

/// Ekran edycji profilu — użytkownik może w każdej chwili zmienić
/// swoje dane i potrzeby. Zmiany zapisywane lokalnie (offline).
class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profileAsync = ref.watch(userProfileProvider);
    return Scaffold(
      backgroundColor: LullabayColors.sand,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: LullabayColors.clay),
          onPressed: () => context.pop(),
        ),
        title: Text(
          'Mój profil',
          style: LullabayTypography.displayLarge.copyWith(
            fontSize: 22,
            color: LullabayColors.charcoal,
          ),
        ),
      ),
      body: profileAsync.when(
        data: (profile) => SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ProfileForm(
                initialProfile: profile,
                submitLabel: 'Zapisz zmiany',
                onSave: (updated) async {
                  await ref.read(userProfileProvider.notifier).save(updated);
                  if (context.mounted) context.pop();
                },
              ),
              const SizedBox(height: 24),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  onPressed: () => _confirmDelete(context, ref),
                  icon: const Icon(Icons.delete_outline, color: Colors.red),
                  label: const Text(
                    'Usuń profil i zacznij od nowa',
                    style: TextStyle(color: Colors.red),
                  ),
                  style: OutlinedButton.styleFrom(
                    side: const BorderSide(color: Colors.red),
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 32),
            ],
          ),
        ),
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => const Center(
          child: Text('Nie udało się wczytać profilu.'),
        ),
      ),
    );
  }

  Future<void> _confirmDelete(BuildContext context, WidgetRef ref) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Usunąć profil?'),
        content: const Text(
          'Dane profilu (etap, daty i zainteresowania) zostaną usunięte z urządzenia, '
          'a aplikacja wróci do onboardingu. Wydarzenia kalendarza, wpisy dziennika '
          'opieki oraz ulubione materiały pozostaną na tym urządzeniu.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Anuluj'),
          ),
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Usuń', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
    if (confirmed != true || !context.mounted) return;
    await ref.read(userProfileProvider.notifier).clear();
    if (context.mounted) context.go('/onboarding');
  }
}
