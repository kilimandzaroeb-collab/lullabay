import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:lullabay/core/design/colors.dart';
import 'package:lullabay/core/design/typography.dart';
import 'package:lullabay/core/providers/c8_video_providers.dart';
import 'package:lullabay/core/providers/night_feeding_provider.dart';
import 'package:lullabay/data/models/c8_video_project.dart';
import 'package:lullabay/presentation/widgets/retry_error_state.dart';

/// Local Android-only C8 project: capture, sequence preview, film draft, delete.
class C8VideoYearScreen extends ConsumerStatefulWidget {
  const C8VideoYearScreen({super.key});

  @override
  ConsumerState<C8VideoYearScreen> createState() => _C8VideoYearScreenState();
}

class _C8VideoYearScreenState extends ConsumerState<C8VideoYearScreen> {
  bool _preparingFilm = false;
  bool _deletingProject = false;

  bool get _androidSupported =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  @override
  Widget build(BuildContext context) {
    final palette = context.lullabayColors;
    final now = ref.watch(localClockProvider).asData?.value ?? DateTime.now();
    final projectAsync = ref.watch(c8VideoProjectProvider);

    return Scaffold(
      backgroundColor: palette.sand,
      appBar: AppBar(title: const Text('Film roku')),
      body: SafeArea(
        child: !_androidSupported
            ? const _UnsupportedPlatform()
            : projectAsync.when(
                data: (project) => _ProjectContent(
                  project: project,
                  now: now,
                  preparingFilm: _preparingFilm,
                  deletingProject: _deletingProject,
                  onRecord: () => _record(context),
                  onSequencePreview: () =>
                      _showSequence(context, project.clips),
                  onFilmPreview: project.filmDraft == null
                      ? null
                      : () => _showFilmPreview(context, project.filmDraft!),
                  onCreateFilm: project.clips.isEmpty || _preparingFilm
                      ? null
                      : () => _createFilm(context),
                  onDeleteClip: (clip) => _deleteClip(context, clip),
                  onDeleteFilm: () => _deleteFilmDraft(context),
                  onDeleteProject: _deletingProject
                      ? null
                      : () => _deleteProject(context),
                ),
                loading: () => const Center(child: CircularProgressIndicator()),
                error: (_, _) => RetryErrorState(
                  title: 'Nie udało się wczytać lokalnego projektu',
                  message: 'Spróbuj ponownie. Pliki pozostają na urządzeniu.',
                  onRetry: () => ref.invalidate(c8VideoProjectProvider),
                ),
              ),
      ),
    );
  }

  Future<void> _record(BuildContext context) async {
    final result = await context.push<bool>('/film-roku/nagraj');
    if (!mounted) return;
    if (result == true) {
      ref.invalidate(c8VideoProjectProvider);
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Klip zapisano lokalnie.')));
    }
  }

  void _showSequence(BuildContext context, List<C8VideoClip> clips) {
    if (clips.isEmpty) return;
    context.push<List<C8VideoClip>>('/film-roku/sekwencja', extra: clips);
  }

  void _showFilmPreview(BuildContext context, C8VideoFilmDraft draft) {
    context.push<C8VideoFilmDraft>('/film-roku/podglad', extra: draft);
  }

  Future<void> _createFilm(BuildContext context) async {
    if (_preparingFilm) return;
    setState(() => _preparingFilm = true);
    try {
      final draft = await ref
          .read(c8VideoProjectServiceProvider)
          .createFilm(now: DateTime.now());
      if (!mounted) return;
      ref.invalidate(c8VideoProjectProvider);
      context.push<C8VideoFilmDraft>('/film-roku/podglad', extra: draft);
    } catch (_) {
      if (mounted) {
        _showError('Nie udało się przygotować filmu. Spróbuj ponownie.');
      }
    } finally {
      if (mounted) setState(() => _preparingFilm = false);
    }
  }

  Future<void> _deleteClip(BuildContext context, C8VideoClip clip) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Usunąć klip?'),
        content: Text(
          'Klip z ${_formatLocalDate(clip.localDateKey)} zostanie usunięty z urządzenia. '
          'Możesz wtedy nagrać ponownie w tym dniu. Szkic filmu też zostanie usunięty, '
          'bo może zawierać ten klip.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Anuluj'),
          ),
          FilledButton.tonal(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Usuń klip'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    try {
      await ref.read(c8VideoProjectRepositoryProvider).deleteClip(clip.id);
      if (mounted) ref.invalidate(c8VideoProjectProvider);
    } catch (_) {
      if (mounted) {
        ref.invalidate(c8VideoProjectProvider);
        _showError(
          'Nie udało się usunąć klipu. Odśwież projekt i spróbuj ponownie.',
        );
      }
    }
  }

  Future<void> _deleteFilmDraft(BuildContext context) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Usunąć szkic filmu?'),
        content: const Text(
          'Usuwasz tylko scalony film. Zapisane klipy pozostaną na urządzeniu; automatyczny szkic nie wróci dla obecnego zestawu. Dodanie nowego klipu ponownie pozwoli przygotować szkic po pierwszych urodzinach.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Anuluj'),
          ),
          FilledButton.tonal(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Usuń szkic'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    try {
      await ref.read(c8VideoProjectRepositoryProvider).deleteFilmDraft();
      if (mounted) ref.invalidate(c8VideoProjectProvider);
    } catch (_) {
      if (mounted) {
        ref.invalidate(c8VideoProjectProvider);
        _showError(
          'Nie udało się usunąć szkicu. Odśwież projekt i spróbuj ponownie.',
        );
      }
    }
  }

  Future<void> _deleteProject(BuildContext context) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Usunąć cały projekt?'),
        content: const Text(
          'Usuniemy wszystkie klipy, scalony szkic filmu i lokalny spis projektu. '
          'Ta czynność jest nieodwracalna.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Anuluj'),
          ),
          FilledButton.tonal(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Usuń cały projekt'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    setState(() => _deletingProject = true);
    try {
      await ref.read(c8VideoProjectRepositoryProvider).deleteProject();
      if (mounted) ref.invalidate(c8VideoProjectProvider);
    } catch (_) {
      if (mounted) {
        ref.invalidate(c8VideoProjectProvider);
        _showError('Nie udało się usunąć całego projektu. Spróbuj ponownie.');
      }
    } finally {
      if (mounted) setState(() => _deletingProject = false);
    }
  }

  void _showError(String message) {
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }
}

class _ProjectContent extends StatelessWidget {
  final C8VideoProject project;
  final DateTime now;
  final bool preparingFilm;
  final bool deletingProject;
  final VoidCallback onRecord;
  final VoidCallback onSequencePreview;
  final VoidCallback? onFilmPreview;
  final VoidCallback? onCreateFilm;
  final ValueChanged<C8VideoClip> onDeleteClip;
  final VoidCallback onDeleteFilm;
  final VoidCallback? onDeleteProject;

  const _ProjectContent({
    required this.project,
    required this.now,
    required this.preparingFilm,
    required this.deletingProject,
    required this.onRecord,
    required this.onSequencePreview,
    required this.onFilmPreview,
    required this.onCreateFilm,
    required this.onDeleteClip,
    required this.onDeleteFilm,
    required this.onDeleteProject,
  });

  @override
  Widget build(BuildContext context) {
    final palette = context.lullabayColors;
    final todayKey = _localDateKey(now);
    final alreadyRecordedToday = project.hasClipForLocalDate(todayKey);

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
      children: [
        Text(
          'Jedna sekunda dziennie',
          style: LullabayTypography.displayLarge.copyWith(
            fontSize: 25,
            color: palette.leaf,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          'Nagrywaj klipy ręcznie, z dźwiękiem. Każdy może trwać najwyżej 1 sekundę, a na każdy lokalny dzień przypada maksymalnie jeden klip. Nie wysyłamy przypomnień ani nie wymagamy codziennych nagrań.',
          style: LullabayTypography.bodyMedium.copyWith(
            color: palette.mutedText,
          ),
        ),
        const SizedBox(height: 16),
        _InfoCard(
          icon: Icons.lock_outline_rounded,
          title: 'Tylko na tym urządzeniu',
          body:
              'Klipy i szkic filmu są przechowywane lokalnie. Aplikacja nie wysyła ich na serwer ani nie synchronizuje. Aparat i mikrofon uruchamiają się dopiero po Twoim działaniu i systemowej zgodzie.',
        ),
        const SizedBox(height: 12),
        _InfoCard(
          icon: Icons.people_outline_rounded,
          title: 'Sprawdź kadr i dźwięk',
          body:
              'Nagrywaj tylko wtedy, gdy masz zgodę osób widocznych lub słyszalnych. Unikaj ujawniania prywatnych danych. Nie używamy lokalizacji.',
        ),
        const SizedBox(height: 18),
        if (alreadyRecordedToday)
          _InfoCard(
            icon: Icons.check_circle_outline_rounded,
            title: 'Dzisiejszy klip jest zapisany',
            body: 'Jeśli go usuniesz, możesz nagrać ponownie w tym dniu.',
          )
        else
          FilledButton.icon(
            onPressed: onRecord,
            icon: const Icon(Icons.videocam_outlined),
            label: const Text('Nagraj dzisiejszy klip'),
          ),
        const SizedBox(height: 22),
        if (project.clips.isEmpty)
          _EmptyProjectCard()
        else ...[
          _ProjectSummaryCard(project: project),
          const SizedBox(height: 12),
          OutlinedButton.icon(
            onPressed: onSequencePreview,
            icon: const Icon(Icons.playlist_play_rounded),
            label: const Text('Obejrzyj sekwencję klipów'),
          ),
          const SizedBox(height: 8),
          FilledButton.icon(
            onPressed: onCreateFilm,
            icon: preparingFilm
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.movie_creation_outlined),
            label: Text(
              preparingFilm ? 'Tworzę lokalny szkic…' : 'Połącz klipy w film',
            ),
          ),
          if (preparingFilm) ...[
            const SizedBox(height: 8),
            Text(
              'Scalanie może chwilę potrwać. Plik pozostaje lokalny; nic nie jest udostępniane automatycznie.',
              style: LullabayTypography.labelSmall.copyWith(
                color: palette.mutedText,
              ),
            ),
          ],
          const SizedBox(height: 18),
          _ClipList(project: project, onDeleteClip: onDeleteClip),
          if (project.filmDraft != null) ...[
            const SizedBox(height: 16),
            _FilmDraftCard(
              draft: project.filmDraft!,
              onPreview: onFilmPreview,
              onDelete: onDeleteFilm,
            ),
          ],
          const SizedBox(height: 16),
          OutlinedButton.icon(
            onPressed: deletingProject ? null : onDeleteProject,
            icon: deletingProject
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.delete_sweep_outlined),
            label: Text(
              deletingProject ? 'Usuwam projekt…' : 'Usuń cały projekt lokalny',
            ),
          ),
        ],
      ],
    );
  }
}

class _InfoCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final String body;

  const _InfoCard({
    required this.icon,
    required this.title,
    required this.body,
  });

  @override
  Widget build(BuildContext context) {
    final palette = context.lullabayColors;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: palette.cream,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: palette.sage.withOpacity(0.35)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: palette.primaryDark),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: LullabayTypography.bodyMedium.copyWith(
                    fontWeight: FontWeight.w700,
                    color: palette.charcoal,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  body,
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
    );
  }
}

class _EmptyProjectCard extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final palette = context.lullabayColors;
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: palette.cream,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: palette.border),
      ),
      child: Column(
        children: [
          Icon(
            Icons.movie_filter_outlined,
            size: 34,
            color: palette.primaryDark,
          ),
          const SizedBox(height: 10),
          Text(
            'Jeszcze nie ma klipów',
            style: LullabayTypography.bodyMedium.copyWith(
              fontWeight: FontWeight.w700,
              color: palette.charcoal,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Kiedy zechcesz, możesz nagrać krótki klip. Pominięte dni nie są oznaczane ani przypominane.',
            textAlign: TextAlign.center,
            style: LullabayTypography.labelSmall.copyWith(
              color: palette.mutedText,
              height: 1.45,
            ),
          ),
        ],
      ),
    );
  }
}

class _ProjectSummaryCard extends StatelessWidget {
  final C8VideoProject project;
  const _ProjectSummaryCard({required this.project});

  @override
  Widget build(BuildContext context) {
    final palette = context.lullabayColors;
    final bytes = project.totalStorageBytes;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: palette.cream,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: palette.border),
      ),
      child: Row(
        children: [
          Icon(Icons.video_library_outlined, color: palette.primaryDark),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              '${project.clips.length} ${_clipCountLabel(project.clips.length)} · ${_formatBytes(bytes)} na urządzeniu',
              style: LullabayTypography.bodyMedium.copyWith(
                color: palette.charcoal,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ClipList extends StatelessWidget {
  final C8VideoProject project;
  final ValueChanged<C8VideoClip> onDeleteClip;

  const _ClipList({required this.project, required this.onDeleteClip});

  @override
  Widget build(BuildContext context) {
    final palette = context.lullabayColors;
    return Container(
      decoration: BoxDecoration(
        color: palette.cream,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: palette.border),
      ),
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 4),
            child: Align(
              alignment: Alignment.centerLeft,
              child: Text(
                'Klipy w kolejności nagrania',
                style: LullabayTypography.bodyMedium.copyWith(
                  fontWeight: FontWeight.w700,
                  color: palette.charcoal,
                ),
              ),
            ),
          ),
          for (var index = 0; index < project.clips.length; index++) ...[
            if (index > 0) Divider(height: 1, color: palette.border),
            ListTile(
              leading: CircleAvatar(
                radius: 17,
                backgroundColor: palette.sage.withOpacity(0.35),
                child: Text('${index + 1}'),
              ),
              title: Text(_formatLocalDate(project.clips[index].localDateKey)),
              subtitle: Text(
                '${project.clips[index].durationMilliseconds} ms · ${_formatBytes(project.clips[index].sizeBytes)}',
              ),
              trailing: IconButton(
                tooltip: 'Usuń klip',
                onPressed: () => onDeleteClip(project.clips[index]),
                icon: const Icon(Icons.delete_outline_rounded),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _FilmDraftCard extends StatelessWidget {
  final C8VideoFilmDraft draft;
  final VoidCallback? onPreview;
  final VoidCallback onDelete;

  const _FilmDraftCard({
    required this.draft,
    required this.onPreview,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final palette = context.lullabayColors;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: palette.cream,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: palette.sage.withOpacity(0.45)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Lokalny szkic filmu',
            style: LullabayTypography.bodyMedium.copyWith(
              fontWeight: FontWeight.w700,
              color: palette.leaf,
            ),
          ),
          const SizedBox(height: 5),
          Text(
            'Utworzono ${_formatDateTime(draft.createdAt)} · ${draft.sourceClipIds.length} klipów · ${_formatBytes(draft.sizeBytes)}',
            style: LullabayTypography.labelSmall.copyWith(
              color: palette.mutedText,
            ),
          ),
          const SizedBox(height: 12),
          FilledButton.icon(
            onPressed: onPreview,
            icon: const Icon(Icons.play_circle_outline_rounded),
            label: const Text('Obejrzyj film przed udostępnieniem'),
          ),
          TextButton.icon(
            onPressed: onDelete,
            icon: const Icon(Icons.delete_outline_rounded),
            label: const Text('Usuń szkic filmu'),
          ),
        ],
      ),
    );
  }
}

class _UnsupportedPlatform extends StatelessWidget {
  const _UnsupportedPlatform();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Text(
          'Nagrywanie, lokalny projekt i łączenie filmów są obecnie obsługiwane tylko na Androidzie.',
          textAlign: TextAlign.center,
        ),
      ),
    );
  }
}

String _localDateKey(DateTime value) {
  final local = value.toLocal();
  return '${local.year.toString().padLeft(4, '0')}-${local.month.toString().padLeft(2, '0')}-${local.day.toString().padLeft(2, '0')}';
}

String _formatLocalDate(String key) {
  final parts = key.split('-');
  if (parts.length != 3) return key;
  return '${parts[2]}.${parts[1]}.${parts[0]}';
}

String _formatDateTime(DateTime value) {
  final local = value.toLocal();
  return '${_formatLocalDate('${local.year.toString().padLeft(4, '0')}-${local.month.toString().padLeft(2, '0')}-${local.day.toString().padLeft(2, '0')}')} ${local.hour.toString().padLeft(2, '0')}:${local.minute.toString().padLeft(2, '0')}';
}

String _formatBytes(int value) {
  if (value < 1024 * 1024) return '${(value / 1024).toStringAsFixed(0)} KB';
  return '${(value / (1024 * 1024)).toStringAsFixed(1)} MB';
}

String _clipCountLabel(int count) {
  if (count == 1) return 'klip';
  if (count % 10 >= 2 &&
      count % 10 <= 4 &&
      (count % 100 < 12 || count % 100 > 14)) {
    return 'klipy';
  }
  return 'klipów';
}
