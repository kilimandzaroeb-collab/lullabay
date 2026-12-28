import 'dart:async';
import 'dart:math';
import 'dart:ui' show Offset, Rect;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:share_plus/share_plus.dart' show ShareResultStatus;

import '../../core/design/colors.dart';
import '../../core/design/typography.dart';
import '../../core/providers/calendar_providers.dart';
import '../../data/models/time_capsule_letter.dart';
import '../../data/repositories/time_capsule_letter_repository.dart';
import '../../data/services/calendar_notification_service.dart';
import '../../data/services/time_capsule_letter_export_service.dart';

class TimeCapsuleScreen extends ConsumerStatefulWidget {
  final TimeCapsuleLetterRepository? repository;
  final TimeCapsuleLetterExportService? exportService;
  final CalendarNotificationService? notificationService;

  const TimeCapsuleScreen({
    super.key,
    this.repository,
    this.exportService,
    this.notificationService,
  });

  @override
  ConsumerState<TimeCapsuleScreen> createState() => _TimeCapsuleScreenState();
}

class _TimeCapsuleScreenState extends ConsumerState<TimeCapsuleScreen> {
  late final TimeCapsuleLetterRepository _repository;
  late final TimeCapsuleLetterExportService _exportService;
  late final CalendarNotificationService _notificationService;

  final _titleController = TextEditingController();
  final _recipientController = TextEditingController();
  final _bodyController = TextEditingController();
  final _random = Random.secure();

  List<TimeCapsuleLetter> _letters = const [];
  bool _isLoading = true;
  bool _loadFailed = false;
  bool _formOpen = false;
  bool _isSaving = false;
  bool _formReminderEnabled = false;
  bool? _notificationsAllowed;
  TimeCapsuleLetter? _editingLetter;
  String? _notice;
  DateTime _readAt = _defaultReadAt(1);
  int? _selectedTermYears = 1;

  bool get _canUseLocalReminder =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  bool get _canSaveLetter {
    final validReadAt = _editingLetter == null
        ? _readAt.isAfter(DateTime.now())
        : _readAt.isAfter(_editingLetter!.createdAt);
    return _titleController.text.trim().isNotEmpty &&
        _bodyController.text.trim().isNotEmpty &&
        validReadAt &&
        !_isSaving;
  }

  static DateTime _defaultReadAt(int years) {
    final now = DateTime.now();
    final date = _addYearsClamped(now, years);
    return DateTime(date.year, date.month, date.day, 9);
  }

  static DateTime _addYearsClamped(DateTime value, int years) {
    final year = value.year + years;
    final lastDayOfMonth = DateTime(year, value.month + 1, 0).day;
    final day = min(value.day, lastDayOfMonth);
    return DateTime(year, value.month, day, value.hour, value.minute);
  }

  @override
  void initState() {
    super.initState();
    _repository = widget.repository ?? TimeCapsuleLetterRepository();
    _exportService = widget.exportService ?? TimeCapsuleLetterExportService();
    _notificationService =
        widget.notificationService ??
        ref.read(calendarNotificationServiceProvider);
    if (_repository.isSupported) {
      unawaited(_loadLetters());
    } else {
      _isLoading = false;
    }
  }

  @override
  void dispose() {
    _titleController.dispose();
    _recipientController.dispose();
    _bodyController.dispose();
    super.dispose();
  }

  Future<void> _loadLetters() async {
    if (!mounted) return;
    setState(() {
      _isLoading = true;
      _loadFailed = false;
      _notice = null;
    });
    try {
      final letters = await _repository.list();
      var reminderSyncFailed = false;
      if (_canUseLocalReminder) {
        for (final letter in letters.where((entry) => entry.reminderEnabled)) {
          try {
            final didSchedule = await _notificationService
                .synchronizeTimeCapsuleReminder(
                  letterId: letter.id,
                  readAt: letter.readAt,
                  enabled: true,
                );
            if (letter.readAt.isAfter(DateTime.now()) && !didSchedule) {
              reminderSyncFailed = true;
            }
          } catch (_) {
            reminderSyncFailed = true;
          }
        }
      }
      if (!mounted) return;
      setState(() {
        _letters = letters;
        _isLoading = false;
        if (reminderSyncFailed) {
          _notice =
              'Nie udało się odświeżyć jednego z lokalnych przypomnień. Listy pozostają zapisane.';
        }
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _loadFailed = true;
        _isLoading = false;
      });
    }
  }

  void _showMessage(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  String _newId() =>
      '${DateTime.now().microsecondsSinceEpoch}_${_random.nextInt(1 << 32)}';

  void _openNewForm() {
    _titleController.clear();
    _recipientController.clear();
    _bodyController.clear();
    setState(() {
      _editingLetter = null;
      _formOpen = true;
      _notice = null;
      _readAt = _defaultReadAt(1);
      _selectedTermYears = 1;
      _formReminderEnabled = false;
      _notificationsAllowed = null;
    });
  }

  void _editLetter(TimeCapsuleLetter letter) {
    _titleController.text = letter.title;
    _recipientController.text = letter.recipientLabel ?? '';
    _bodyController.text = letter.body;
    setState(() {
      _editingLetter = letter;
      _formOpen = true;
      _notice = null;
      _readAt = letter.readAt.toLocal();
      _selectedTermYears = null;
      _formReminderEnabled =
          letter.reminderEnabled && letter.readAt.isAfter(DateTime.now());
      _notificationsAllowed = null;
    });
  }

  void _cancelForm() {
    _titleController.clear();
    _recipientController.clear();
    _bodyController.clear();
    setState(() {
      _editingLetter = null;
      _formOpen = false;
      _formReminderEnabled = false;
      _notificationsAllowed = null;
    });
  }

  Future<void> _onFormReminderChanged(bool enabled) async {
    if (!enabled) {
      setState(() => _formReminderEnabled = false);
      return;
    }

    var allowed = false;
    try {
      allowed = await _notificationService.requestPermission();
    } catch (_) {
      // A permission/plugin issue never blocks saving the letter locally.
    }
    if (!mounted) return;
    setState(() {
      _formReminderEnabled = true;
      _notificationsAllowed = allowed;
    });
    if (!allowed) {
      _showMessage(
        'List można zapisać bez powiadomienia. Android nie pokaże go bez zgody.',
      );
    }
  }

  Future<void> _onSavedReminderChanged(
    TimeCapsuleLetter letter,
    bool enabled,
  ) async {
    if (!_canUseLocalReminder || _isSaving) return;
    if (enabled && !letter.readAt.isAfter(DateTime.now())) {
      _showMessage(
        'Termin już minął — dla tego listu nie planujemy powiadomienia.',
      );
      return;
    }

    var allowed = !enabled;
    if (enabled) {
      try {
        allowed = await _notificationService.requestPermission();
      } catch (_) {
        allowed = false;
      }
      if (!mounted) return;
      _notificationsAllowed = allowed;
    }

    final updated = letter.copyWith(reminderEnabled: enabled);
    try {
      await _repository.update(updated);
      if (mounted) {
        setState(() {
          _letters = _letters
              .map((entry) => entry.id == updated.id ? updated : entry)
              .toList();
        });
      }
      final didSchedule = await _notificationService
          .synchronizeTimeCapsuleReminder(
            letterId: updated.id,
            readAt: updated.readAt,
            enabled: enabled,
          );
      if (enabled && (!allowed || !didSchedule)) {
        _showMessage(
          'Przypomnienie zapisano jako preferencję, ale Android nie może go pokazać bez zgody.',
        );
      }
    } catch (_) {
      _showMessage(
        'List pozostał zapisany. Nie udało się zaktualizować przypomnienia.',
      );
      if (mounted) unawaited(_loadLetters());
    }
  }

  Future<void> _saveLetter() async {
    if (!_canSaveLetter || !_repository.isSupported) return;
    FocusScope.of(context).unfocus();
    final existing = _editingLetter;
    final now = DateTime.now();
    final validReadAt = existing == null
        ? _readAt.isAfter(now)
        : _readAt.isAfter(existing.createdAt);
    if (!validReadAt) {
      _showMessage(
        existing == null
            ? 'Wybierz termin w przyszłości.'
            : 'Termin musi przypadać po utworzeniu listu.',
      );
      return;
    }

    final reminderEnabled = _canUseLocalReminder
        ? _formReminderEnabled && _readAt.isAfter(now)
        : (existing?.reminderEnabled ?? false);
    final letter = TimeCapsuleLetter(
      id: existing?.id ?? _newId(),
      title: _titleController.text.trim(),
      body: _bodyController.text.trim(),
      recipientLabel: _emptyToNull(_recipientController.text),
      createdAt: existing?.createdAt ?? now,
      readAt: _readAt,
      reminderEnabled: reminderEnabled,
    );
    final wasEditing = existing != null;
    final permissionMissing =
        letter.reminderEnabled && _notificationsAllowed == false;
    setState(() {
      _isSaving = true;
      _notice = null;
    });

    var saved = false;
    var reminderFailed = false;
    var reminderPermissionMissing = permissionMissing;
    try {
      if (existing == null) {
        await _repository.add(letter);
      } else {
        await _repository.update(letter);
      }
      saved = true;
      if (_canUseLocalReminder &&
          (existing != null || letter.reminderEnabled)) {
        try {
          final didSchedule = await _notificationService
              .synchronizeTimeCapsuleReminder(
                letterId: letter.id,
                readAt: letter.readAt,
                enabled: letter.reminderEnabled,
              );
          if (letter.reminderEnabled && !didSchedule) {
            reminderPermissionMissing = true;
          }
        } catch (_) {
          reminderFailed = true;
        }
      }
      final letters = await _repository.list();
      if (!mounted) return;
      setState(() {
        _letters = letters;
        _isLoading = false;
        _formOpen = false;
        _isSaving = false;
        _editingLetter = null;
        _formReminderEnabled = false;
        _notificationsAllowed = null;
        _selectedTermYears = 1;
        _readAt = _defaultReadAt(1);
        _notice = reminderFailed
            ? 'List zapisano lokalnie, ale nie udało się zaktualizować powiadomienia.'
            : reminderPermissionMissing
            ? 'List zapisano lokalnie. Android nie może pokazać przypomnienia bez zgody.'
            : null;
      });
      _titleController.clear();
      _recipientController.clear();
      _bodyController.clear();
      _showMessage(
        reminderFailed
            ? 'List zapisany. Przypomnienie może wymagać ponownego włączenia.'
            : reminderPermissionMissing
            ? 'List zapisany bez działającego powiadomienia — zgoda Androida jest wyłączona.'
            : wasEditing
            ? 'Zmiany listu zapisano na tym urządzeniu.'
            : 'List zapisano na tym urządzeniu.',
      );
    } catch (_) {
      if (mounted) {
        setState(() {
          _isSaving = false;
          if (saved) {
            _formOpen = false;
            _editingLetter = null;
            _notice =
                'List zapisano, ale nie udało się odświeżyć skrzynki. Spróbuj ponownie ją wczytać.';
          } else {
            _notice = wasEditing
                ? 'Nie udało się zaktualizować listu. Twoje zmiany nadal są w formularzu.'
                : 'Nie udało się zapisać listu. Sprawdź dostępne miejsce i spróbuj ponownie.';
          }
        });
        if (saved) unawaited(_loadLetters());
      }
    } finally {
      if (mounted && _isSaving) setState(() => _isSaving = false);
    }
  }

  Future<void> _chooseReadDate() async {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final createdAt = _editingLetter?.createdAt.toLocal();
    final firstDate = createdAt == null
        ? today
        : DateTime(createdAt.year, createdAt.month, createdAt.day);
    final initialDate = DateTime(_readAt.year, _readAt.month, _readAt.day);
    final selected = await showDatePicker(
      context: context,
      initialDate: initialDate,
      firstDate: firstDate,
      lastDate: DateTime(now.year + 100, 12, 31),
    );
    if (selected == null || !mounted) return;
    final readAt = DateTime(
      selected.year,
      selected.month,
      selected.day,
      _readAt.hour,
      _readAt.minute,
    );
    setState(() {
      _readAt = readAt;
      _selectedTermYears = null;
      if (!readAt.isAfter(DateTime.now())) _formReminderEnabled = false;
    });
  }

  Future<void> _chooseReadTime() async {
    final selected = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(_readAt),
    );
    if (selected == null || !mounted) return;
    final readAt = DateTime(
      _readAt.year,
      _readAt.month,
      _readAt.day,
      selected.hour,
      selected.minute,
    );
    setState(() {
      _readAt = readAt;
      if (!readAt.isAfter(DateTime.now())) _formReminderEnabled = false;
    });
  }

  void _selectTerm(int years) {
    final target = _addYearsClamped(DateTime.now(), years);
    setState(() {
      _readAt = DateTime(
        target.year,
        target.month,
        target.day,
        _readAt.hour,
        _readAt.minute,
      );
      _selectedTermYears = years;
    });
  }

  Future<void> _previewLetter(TimeCapsuleLetter letter) async {
    await showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(letter.title),
        content: SizedBox(
          width: 520,
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text('Do odczytania: ${_formatDateTime(letter.readAt)}'),
                if (_hasRecipient(letter)) ...[
                  const SizedBox(height: 4),
                  Text('Etykieta adresata: ${letter.recipientLabel}'),
                ],
                const SizedBox(height: 16),
                SelectableText(letter.body),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text('Zamknij'),
          ),
        ],
      ),
    );
  }

  Future<void> _exportLetter(TimeCapsuleLetter letter) async {
    final shouldExport = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Udostępnić kopię listu?'),
        content: const Text(
          'Otworzy się systemowy arkusz. Dopiero wybór aplikacji lub odbiorcy przekazuje tekst poza Lullabay. Odbiorca może go dalej zapisać albo wysłać.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Anuluj'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Otwórz arkusz'),
          ),
        ],
      ),
    );
    if (shouldExport != true) return;

    try {
      Rect? origin;
      final renderObject = context.findRenderObject();
      if (renderObject is RenderBox && renderObject.hasSize) {
        origin = renderObject.localToGlobal(Offset.zero) & renderObject.size;
      }
      final result = await _exportService.share(
        letter,
        sharePositionOrigin: origin,
      );
      if (!mounted) return;
      _showMessage(switch (result) {
        ShareResultStatus.dismissed =>
          'Udostępnianie anulowano. Niczego nie wysłano.',
        ShareResultStatus.unavailable =>
          'System nie zgłosił wyniku udostępniania. Sprawdź wybraną aplikację.',
        ShareResultStatus.success =>
          'Systemowy arkusz udostępniania został zamknięty.',
      });
    } catch (_) {
      _showMessage('Nie udało się otworzyć udostępniania tego listu.');
    }
  }

  Future<void> _deleteLetter(TimeCapsuleLetter letter) async {
    final shouldDelete = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Usunąć list?'),
        content: const Text(
          'Treść i etykieta adresata zostaną usunięte z tego urządzenia. Tej czynności nie można cofnąć.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Anuluj'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Usuń list'),
          ),
        ],
      ),
    );
    if (shouldDelete != true) return;

    try {
      await _repository.delete(letter.id);
    } catch (_) {
      _showMessage('Nie udało się usunąć listu. Spróbuj ponownie.');
      return;
    }
    if (!mounted) return;

    final wasEditing = _editingLetter?.id == letter.id;
    if (wasEditing) {
      _titleController.clear();
      _recipientController.clear();
      _bodyController.clear();
    }
    setState(() {
      _letters.removeWhere((entry) => entry.id == letter.id);
      if (wasEditing) {
        _editingLetter = null;
        _formOpen = false;
        _formReminderEnabled = false;
      }
    });

    var reminderCancelFailed = false;
    try {
      await _notificationService.cancelTimeCapsuleReminder(letter.id);
    } catch (_) {
      reminderCancelFailed = true;
    }
    _showMessage(
      reminderCancelFailed
          ? 'List usunięto. Nie udało się anulować lokalnego powiadomienia; może pojawić się ogólny komunikat.'
          : 'List i jego lokalne przypomnienie zostały usunięte.',
    );
  }

  String? _emptyToNull(String value) {
    final trimmed = value.trim();
    return trimmed.isEmpty ? null : trimmed;
  }

  bool _hasRecipient(TimeCapsuleLetter letter) =>
      letter.recipientLabel?.trim().isNotEmpty ?? false;

  String _formatDateTime(DateTime value) {
    final local = value.toLocal();
    final day = local.day.toString().padLeft(2, '0');
    final month = local.month.toString().padLeft(2, '0');
    final hour = local.hour.toString().padLeft(2, '0');
    final minute = local.minute.toString().padLeft(2, '0');
    return '$day.$month.${local.year}, $hour:$minute';
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.lullabayColors;
    return Scaffold(
      backgroundColor: palette.sand,
      appBar: AppBar(
        title: const Text('Skrzynka czasu'),
        backgroundColor: palette.sand,
        foregroundColor: palette.charcoal,
        elevation: 0,
      ),
      body: SafeArea(
        child: !_repository.isSupported
            ? _unsupportedContent()
            : _supportedContent(),
      ),
    );
  }

  Widget _unsupportedContent() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: _noticeCard(
          icon: Icons.lock_outline_rounded,
          title: 'Skrzynka czasu nie jest dostępna w przeglądarce',
          message:
              'Ten wycinek zapisuje listy w prywatnym katalogu aplikacji. W przeglądarce nie zapisujemy ich w tymczasowym magazynie.',
        ),
      ),
    );
  }

  Widget _supportedContent() {
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _privacyCard(),
          if (_notice != null) ...[
            const SizedBox(height: 12),
            _noticeCard(
              icon: Icons.info_outline_rounded,
              title: 'Informacja',
              message: _notice!,
            ),
          ],
          const SizedBox(height: 18),
          if (_formOpen) _letterForm() else _newLetterButton(),
          const SizedBox(height: 24),
          _lettersSection(),
        ],
      ),
    );
  }

  Widget _privacyCard() {
    final palette = context.lullabayColors;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: palette.mint,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: palette.sage.withOpacity(0.65)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.lock_outline_rounded, color: palette.primaryDark),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  'Listy pozostają na tym urządzeniu',
                  style: LullabayTypography.bodyMedium.copyWith(
                    fontWeight: FontWeight.w700,
                    color: palette.charcoal,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            'Listy są zapisywane lokalnie jako JSON w prywatnym katalogu aplikacji; ta funkcja nie szyfruje ich. Etykieta adresata jest tylko opisem — nie dodajemy kontaktu ani nie wysyłamy listu. Nie ma automatycznego doręczenia ani gwarancji, że lokalne przypomnienie zadziała.',
            style: LullabayTypography.bodyMedium.copyWith(
              color: palette.charcoal,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            _canUseLocalReminder
                ? 'Przypomnienie jest opcjonalne, ogólne i bez treści listu. Eksport wymaga osobnego wyboru w systemowym arkuszu.'
                : 'Lokalne powiadomienia listów są obecnie dostępne tylko na Androidzie. Eksport wymaga osobnego wyboru w systemowym arkuszu.',
            style: LullabayTypography.labelSmall.copyWith(
              color: palette.mutedText,
            ),
          ),
        ],
      ),
    );
  }

  Widget _newLetterButton() {
    return SizedBox(
      width: double.infinity,
      child: FilledButton.icon(
        onPressed: _openNewForm,
        icon: const Icon(Icons.edit_note_rounded),
        label: const Text('Napisz nowy list'),
      ),
    );
  }

  Widget _letterForm() {
    final palette = context.lullabayColors;
    return _sectionCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            _editingLetter == null
                ? 'Napisz list do przyszłości'
                : 'Edytuj list do przyszłości',
            style: LullabayTypography.displayLarge.copyWith(
              fontSize: 21,
              color: palette.charcoal,
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _titleController,
            maxLength: 100,
            textCapitalization: TextCapitalization.sentences,
            onChanged: (_) => setState(() {}),
            decoration: const InputDecoration(
              labelText: 'Tytuł',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 6),
          TextField(
            controller: _recipientController,
            maxLength: 100,
            textCapitalization: TextCapitalization.words,
            decoration: const InputDecoration(
              labelText: 'Adresat (opcjonalna etykieta)',
              helperText: 'To tylko opis. Nie wysyłamy listu tej osobie.',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 6),
          TextField(
            controller: _bodyController,
            minLines: 7,
            maxLines: 14,
            keyboardType: TextInputType.multiline,
            textCapitalization: TextCapitalization.sentences,
            onChanged: (_) => setState(() {}),
            decoration: const InputDecoration(
              labelText: 'Treść listu',
              alignLabelWithHint: true,
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 14),
          Text(
            'Termin odczytania',
            style: LullabayTypography.bodyMedium.copyWith(
              fontWeight: FontWeight.w700,
              color: palette.charcoal,
            ),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final years in [1, 5, 18])
                ChoiceChip(
                  label: Text(years == 1 ? 'Za rok' : 'Za $years lat'),
                  selected: _selectedTermYears == years,
                  onSelected: _isSaving ? null : (_) => _selectTerm(years),
                ),
            ],
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              OutlinedButton.icon(
                onPressed: _isSaving ? null : _chooseReadDate,
                icon: const Icon(Icons.calendar_month_outlined),
                label: Text(_formatDateTime(_readAt).split(',').first),
              ),
              OutlinedButton.icon(
                onPressed: _isSaving ? null : _chooseReadTime,
                icon: const Icon(Icons.schedule_rounded),
                label: Text(TimeOfDay.fromDateTime(_readAt).format(context)),
              ),
            ],
          ),
          Text(
            'Wybrano: ${_formatDateTime(_readAt)}',
            style: LullabayTypography.labelSmall.copyWith(
              color: palette.mutedText,
            ),
          ),
          const SizedBox(height: 8),
          if (_canUseLocalReminder)
            Material(
              color: palette.cream,
              child: SwitchListTile.adaptive(
                contentPadding: EdgeInsets.zero,
                value: _formReminderEnabled,
                onChanged: _isSaving || !_readAt.isAfter(DateTime.now())
                    ? null
                    : _onFormReminderChanged,
                title: const Text('Ustaw lokalne przypomnienie'),
                subtitle: Text(
                  !_readAt.isAfter(DateTime.now())
                      ? 'Termin minął lub przypada teraz — przypomnienie nie jest planowane.'
                      : _notificationsAllowed == false
                      ? 'List zostanie zapisany, ale Android nie pokaże przypomnienia bez zgody.'
                      : _notificationsAllowed == true
                      ? 'Jedno ciche, ogólne powiadomienie — bez tytułu i treści listu.'
                      : 'Przy włączeniu Android może poprosić o zgodę.',
                ),
              ),
            )
          else
            Text(
              'Na tym urządzeniu nie planujemy powiadomień dla listów. Treść nadal zapisuje się lokalnie.',
              style: LullabayTypography.labelSmall.copyWith(
                color: palette.mutedText,
              ),
            ),
          const SizedBox(height: 6),
          Text(
            'Lokalne powiadomienie może być opóźnione lub nie pojawić się. Nie jest to doręczenie listu.',
            style: LullabayTypography.labelSmall.copyWith(
              color: palette.mutedText,
            ),
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: FilledButton.icon(
                  onPressed: _canSaveLetter ? _saveLetter : null,
                  icon: _isSaving
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.save_outlined),
                  label: Text(
                    _isSaving
                        ? 'Zapisuję…'
                        : _editingLetter == null
                        ? 'Zapisz list'
                        : 'Zapisz zmiany',
                  ),
                ),
              ),
              const SizedBox(width: 8),
              TextButton(
                onPressed: _isSaving ? null : _cancelForm,
                child: const Text('Anuluj'),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _lettersSection() {
    final palette = context.lullabayColors;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Zapisane listy',
          style: LullabayTypography.displayLarge.copyWith(
            fontSize: 21,
            color: palette.charcoal,
          ),
        ),
        const SizedBox(height: 10),
        if (_isLoading)
          const Center(
            child: Padding(
              padding: EdgeInsets.all(20),
              child: CircularProgressIndicator(),
            ),
          )
        else if (_loadFailed)
          _sectionCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Nie udało się wczytać danych. Nie nadpisaliśmy lokalnego indeksu.',
                ),
                const SizedBox(height: 8),
                TextButton.icon(
                  onPressed: _loadLetters,
                  icon: const Icon(Icons.refresh_rounded),
                  label: const Text('Spróbuj ponownie'),
                ),
              ],
            ),
          )
        else if (_letters.isEmpty)
          _sectionCard(
            child: Text(
              'Nie masz jeszcze listów. Możesz wybrać termin za rok, za pięć lub za osiemnaście lat albo wskazać własną datę.',
              style: LullabayTypography.bodyMedium.copyWith(
                color: palette.mutedText,
              ),
            ),
          )
        else
          ..._letters.map(_letterCard),
      ],
    );
  }

  Widget _letterCard(TimeCapsuleLetter letter) {
    final palette = context.lullabayColors;
    final isPast = !letter.readAt.isAfter(DateTime.now());
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: _sectionCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    letter.title,
                    style: LullabayTypography.bodyMedium.copyWith(
                      color: palette.charcoal,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                IconButton(
                  tooltip: 'Usuń list',
                  onPressed: () => _deleteLetter(letter),
                  icon: const Icon(Icons.delete_outline_rounded),
                ),
              ],
            ),
            Text(
              'Do odczytania: ${_formatDateTime(letter.readAt)}',
              style: LullabayTypography.labelSmall.copyWith(
                color: palette.mutedText,
              ),
            ),
            if (_hasRecipient(letter)) ...[
              const SizedBox(height: 4),
              Text(
                'Etykieta adresata: ${letter.recipientLabel}',
                style: LullabayTypography.labelSmall.copyWith(
                  color: palette.mutedText,
                ),
              ),
            ],
            const SizedBox(height: 8),
            Text(
              letter.body,
              maxLines: 3,
              overflow: TextOverflow.ellipsis,
              style: LullabayTypography.bodyMedium.copyWith(
                color: palette.charcoal,
              ),
            ),
            if (_canUseLocalReminder) ...[
              const SizedBox(height: 8),
              Material(
                color: palette.cream,
                child: SwitchListTile.adaptive(
                  contentPadding: EdgeInsets.zero,
                  value: letter.reminderEnabled,
                  onChanged: isPast
                      ? null
                      : (value) => _onSavedReminderChanged(letter, value),
                  title: const Text('Lokalne przypomnienie'),
                  subtitle: Text(
                    isPast
                        ? 'Termin minął; przypomnienia nie są już planowane.'
                        : letter.reminderEnabled
                        ? 'Ogólne powiadomienie bez treści listu. Android może je opóźnić.'
                        : 'Wyłączone. Włączenie może wymagać zgody Androida.',
                  ),
                ),
              ),
            ] else if (letter.reminderEnabled) ...[
              const SizedBox(height: 8),
              Text(
                'W tym zapisie zaznaczono przypomnienie, ale ta platforma go nie obsługuje.',
                style: LullabayTypography.labelSmall.copyWith(
                  color: palette.mutedText,
                ),
              ),
            ],
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                OutlinedButton.icon(
                  onPressed: () => _editLetter(letter),
                  icon: const Icon(Icons.edit_outlined),
                  label: const Text('Edytuj'),
                ),
                OutlinedButton.icon(
                  onPressed: () => _previewLetter(letter),
                  icon: const Icon(Icons.visibility_outlined),
                  label: const Text('Podgląd'),
                ),
                OutlinedButton.icon(
                  onPressed: () => _exportLetter(letter),
                  icon: const Icon(Icons.ios_share_rounded),
                  label: const Text('Eksportuj'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _sectionCard({required Widget child}) {
    final palette = context.lullabayColors;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: palette.cream,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: palette.border),
      ),
      child: child,
    );
  }

  Widget _noticeCard({
    required IconData icon,
    required String title,
    required String message,
  }) {
    final palette = context.lullabayColors;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: palette.cream,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: palette.border),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 30, color: palette.primaryDark),
          const SizedBox(height: 10),
          Text(
            title,
            textAlign: TextAlign.center,
            style: LullabayTypography.bodyMedium.copyWith(
              color: palette.charcoal,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            message,
            textAlign: TextAlign.center,
            style: LullabayTypography.bodyMedium.copyWith(
              color: palette.mutedText,
            ),
          ),
        ],
      ),
    );
  }
}
