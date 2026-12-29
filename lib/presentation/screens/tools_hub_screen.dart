import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import 'package:lullabay/core/design/colors.dart';
import 'package:lullabay/core/design/typography.dart';
import 'package:lullabay/presentation/widgets/route_back_button.dart';

class ToolsHubScreen extends StatelessWidget {
  const ToolsHubScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final palette = context.lullabayColors;
    return Scaffold(
      backgroundColor: palette.sand,
      appBar: AppBar(
        automaticallyImplyLeading: false,
        leading: const RouteBackButton(fallbackLocation: '/profil'),
        title: Text(
          'Narzędzia',
          style: LullabayTypography.displayLarge.copyWith(
            fontSize: 22,
            color: palette.charcoal,
          ),
        ),
        backgroundColor: palette.sand,
        foregroundColor: palette.clay,
      ),
      body: SafeArea(
        top: false,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 28),
          children: [
            Text(
              'Dodatkowe funkcje do wspomnień, rozmów i odpoczynku. Wybierasz samodzielnie, z których chcesz korzystać.',
              style: LullabayTypography.bodyMedium.copyWith(
                color: palette.mutedText,
                height: 1.4,
              ),
            ),
            const SizedBox(height: 18),
            _ToolGroup(
              title: 'Wspomnienia',
              description: 'Zapisuj ważne chwile na swój sposób.',
              items: [
                _ToolItem(
                  icon: Icons.record_voice_over_rounded,
                  title: 'Bajka głosem rodzica',
                  description:
                      'Nagrania są lokalne; odsłuch i usunięcie w aplikacji, eksport osobno.',
                  onTap: () => context.push('/bajki-glos-rodzica'),
                ),
                _ToolItem(
                  icon: Icons.mark_email_unread_outlined,
                  title: 'Skrzynka czasu',
                  description:
                      'List zapisuje się lokalnie. Przypomnienie nie oznacza doręczenia.',
                  onTap: () => context.push('/skrzynka-czasu'),
                ),
                _ToolItem(
                  icon: Icons.photo_album_outlined,
                  title: 'Album wspomnień',
                  description:
                      'Lokalne zdjęcia i wpisy z Dziennika; sprawdzisz PDF przed osobnym udostępnieniem.',
                  onTap: () => context.push('/album-wspomnien'),
                ),
                _ToolItem(
                  icon: Icons.movie_creation_outlined,
                  title: 'Film roku',
                  description:
                      'Ręczne klipy do 1 s z dźwiękiem; podgląd lokalny, udostępnienie po sprawdzeniu.',
                  availability: 'Obecnie na Androidzie',
                  onTap: () => context.push('/film-roku'),
                ),
              ],
            ),
            const SizedBox(height: 14),
            _ToolGroup(
              title: 'Wsparcie',
              description: 'Przygotuj spokojny punkt wyjścia do rozmowy.',
              items: [
                _ToolItem(
                  icon: Icons.forum_outlined,
                  title: 'Karta do rozmowy',
                  description:
                      'Edytuj 3 slajdy przed udostępnieniem; profil i Dziennik nie są dołączane.',
                  onTap: () => context.push('/karta-wsparcia'),
                ),
              ],
            ),
            const SizedBox(height: 14),
            _ToolGroup(
              title: 'Odpoczynek',
              description:
                  'Opcjonalne dźwięki z ograniczonym czasem odtwarzania.',
              items: [
                _ToolItem(
                  icon: Icons.graphic_eq_rounded,
                  title: 'Dźwięki tła',
                  description:
                      'Lokalne, syntetyczne szumy z timerem i stopniowym wyciszeniem; bez obietnic dotyczących snu.',
                  availability: 'Obecnie na Androidzie',
                  onTap: () => context.push('/dzwieki-tla'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _ToolGroup extends StatelessWidget {
  final String title;
  final String description;
  final List<_ToolItem> items;

  const _ToolGroup({
    required this.title,
    required this.description,
    required this.items,
  });

  @override
  Widget build(BuildContext context) {
    final palette = context.lullabayColors;
    return Container(
      decoration: BoxDecoration(
        color: palette.cream,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: palette.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: LullabayTypography.displayLarge.copyWith(
                    fontSize: 18,
                    color: palette.leaf,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  description,
                  style: LullabayTypography.labelSmall.copyWith(
                    color: palette.mutedText,
                    height: 1.35,
                  ),
                ),
              ],
            ),
          ),
          for (var index = 0; index < items.length; index++) ...[
            if (index > 0)
              Divider(
                height: 1,
                indent: 16,
                endIndent: 16,
                color: palette.border,
              ),
            items[index],
          ],
          const SizedBox(height: 4),
        ],
      ),
    );
  }
}

class _ToolItem extends StatelessWidget {
  final IconData icon;
  final String title;
  final String description;
  final String? availability;
  final VoidCallback onTap;

  const _ToolItem({
    required this.icon,
    required this.title,
    required this.description,
    required this.onTap,
    this.availability,
  });

  @override
  Widget build(BuildContext context) {
    final palette = context.lullabayColors;
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 2),
      minVerticalPadding: 8,
      leading: Container(
        width: 42,
        height: 42,
        decoration: BoxDecoration(
          color: palette.sage.withOpacity(0.3),
          borderRadius: BorderRadius.circular(13),
        ),
        alignment: Alignment.center,
        child: Icon(icon, color: palette.primaryDark, size: 22),
      ),
      title: Text(
        title,
        style: LullabayTypography.bodyMedium.copyWith(
          color: palette.charcoal,
          fontWeight: FontWeight.w600,
        ),
      ),
      subtitle: Padding(
        padding: const EdgeInsets.only(top: 2),
        child: Text(
          availability == null ? description : '$description $availability.',
          style: LullabayTypography.labelSmall.copyWith(
            color: palette.mutedText,
            height: 1.35,
          ),
        ),
      ),
      trailing: Icon(Icons.chevron_right_rounded, color: palette.mutedText),
      onTap: onTap,
    );
  }
}
