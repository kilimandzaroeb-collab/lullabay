import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:latlong2/latlong.dart';
import 'package:package_info_plus/package_info_plus.dart';

import 'package:lullabay/core/design/colors.dart';
import 'package:lullabay/core/design/typography.dart';
import 'package:lullabay/core/providers/c11_memory_place_provider.dart';
import 'package:lullabay/core/providers/c11_tile_provider.dart';
import 'package:lullabay/core/services/c11_one_time_location_service.dart';
import 'package:lullabay/data/models/c11_memory_place.dart';
import 'package:lullabay/data/services/c11_memory_place_export_service.dart';
import 'package:lullabay/domain/use_cases/c11_memory_place_export.dart';
import 'package:lullabay/presentation/widgets/route_back_button.dart';

/// Android-first private memory map. The online OSM layer is not constructed
/// until the user has seen its network disclosure and explicitly enabled it.
class C11MemoryMapScreen extends ConsumerStatefulWidget {
  const C11MemoryMapScreen({super.key});

  @override
  ConsumerState<C11MemoryMapScreen> createState() => _C11MemoryMapScreenState();
}

class _C11MemoryMapScreenState extends ConsumerState<C11MemoryMapScreen> {
  static const _polandCenter = LatLng(52.0, 19.0);
  static const _fallbackPackageName = 'com.example.lullabay';

  final MapController _mapController = MapController();
  TileProvider? _tileProvider;
  String _tileUserAgentPackageName = _fallbackPackageName;

  bool _mapEnabled = false;
  bool _enablingMap = false;
  bool _mapReady = false;
  bool _gettingLocation = false;
  bool _saving = false;
  bool _openSettingsOffered = false;
  LatLng? _draftPoint;
  double? _draftAccuracyMeters;
  String? _message;

  bool get _androidSupported =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  @override
  void dispose() {
    _mapController.dispose();
    super.dispose();
  }

  Future<void> _enableMap() async {
    if (_mapEnabled || _enablingMap) return;
    setState(() => _enablingMap = true);

    var packageName = _fallbackPackageName;
    var version = '0.0.1';
    try {
      final packageInfo = await PackageInfo.fromPlatform();
      if (packageInfo.packageName.trim().isNotEmpty) {
        packageName = packageInfo.packageName;
      }
      if (packageInfo.version.trim().isNotEmpty) {
        version = packageInfo.version;
      }
    } catch (_) {
      // Keep an identifiable fallback if platform package metadata is absent.
    }
    if (!mounted) return;

    final tileProvider = ref.read(c11TileProviderFactoryProvider)(
      packageName: packageName,
      version: version,
    );
    setState(() {
      _tileUserAgentPackageName = packageName;
      _tileProvider = tileProvider;
      _mapEnabled = true;
      _enablingMap = false;
    });
  }

  Future<void> _captureCurrentLocation() async {
    if (!_mapEnabled || _gettingLocation || !_androidSupported) return;
    setState(() {
      _gettingLocation = true;
      _openSettingsOffered = false;
      _message = null;
    });

    try {
      final fix = await ref
          .read(c11OneTimeLocationServiceProvider)
          .getCurrentPosition();
      if (!mounted) return;
      final point = LatLng(fix.latitude, fix.longitude);
      setState(() {
        _draftPoint = point;
        _draftAccuracyMeters = fix.accuracyMeters;
        _gettingLocation = false;
        _message = _locationFixMessage(fix.accuracyMeters);
      });
      if (_mapReady) _mapController.move(point, 15);
    } on C11LocationException catch (error) {
      if (!mounted) return;
      setState(() {
        _gettingLocation = false;
        _openSettingsOffered =
            error.failure == C11LocationFailure.permissionDeniedForever;
        _message = _locationFailureMessage(error.failure);
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _gettingLocation = false;
        _message =
            'Nie udało się odczytać lokalizacji. Możesz wskazać punkt ręcznie na mapie.';
      });
    }
  }

  String _locationFailureMessage(
    C11LocationFailure failure,
  ) => switch (failure) {
    C11LocationFailure.serviceDisabled =>
      'Usługi lokalizacji są wyłączone. Włącz je albo wskaż pinezkę ręcznie.',
    C11LocationFailure.permissionDenied =>
      'Brak zgody na lokalizację. Możesz nadal wskazać pinezkę ręcznie.',
    C11LocationFailure.permissionDeniedForever =>
      'Uprawnienie jest wyłączone w ustawieniach. Możesz zmienić je tam albo wskazać pinezkę ręcznie.',
    C11LocationFailure.timedOut =>
      'Nie udało się ustalić lokalizacji w 20 sekund. Spróbuj ponownie albo wskaż punkt ręcznie.',
    C11LocationFailure.unavailable =>
      'Lokalizacja jest chwilowo niedostępna. Możesz wskazać pinezkę ręcznie.',
  };

  String _locationFixMessage(double? accuracyMeters) {
    if (accuracyMeters == null || accuracyMeters <= 0) {
      return 'Ustawiono roboczą pinezkę z lokalizacji urządzenia. Nie zapisze się, dopóki nie dodasz wspomnienia.';
    }
    return 'Ustawiono roboczą pinezkę; urządzenie podaje dokładność około ${accuracyMeters.round()} m. Możesz ją poprawić na mapie.';
  }

  void _selectManualPoint(LatLng point) {
    setState(() {
      _draftPoint = point;
      _draftAccuracyMeters = null;
      _message =
          'Wybrano roboczą pinezkę. Wspomnienie zapisze się dopiero po potwierdzeniu formularza.';
    });
  }

  Future<void> _openAppSettings() async {
    await ref.read(c11OneTimeLocationServiceProvider).openAppSettings();
  }

  Future<void> _addMemory() async {
    final point = _draftPoint;
    if (point == null || _saving) return;
    final input = await showDialog<_C11MemoryInput>(
      context: context,
      builder: (_) => _C11AddMemoryDialog(initialDate: DateTime.now()),
    );
    if (input == null || !mounted) return;

    final now = DateTime.now();
    final place = C11MemoryPlace(
      id: now.microsecondsSinceEpoch.toString(),
      kind: input.kind,
      title: input.title.trim(),
      eventDate: input.eventDate,
      latitude: point.latitude,
      longitude: point.longitude,
      createdAt: now,
    );
    setState(() {
      _saving = true;
      _message = null;
    });
    try {
      await ref.read(c11MemoryPlacesProvider.notifier).add(place);
      if (!mounted) return;
      setState(() {
        _saving = false;
        _draftPoint = null;
        _draftAccuracyMeters = null;
        _message = 'Wspomnienie zapisano lokalnie na tym urządzeniu.';
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _message = 'Nie udało się zapisać wspomnienia. Spróbuj ponownie.';
      });
    }
  }

  Future<void> _deleteMemory(C11MemoryPlace place) async {
    final shouldDelete = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Usunąć wspomnienie?'),
        content: Text(
          '„${place.title}” i zapisane przy nim współrzędne zostaną usunięte z tego urządzenia.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Anuluj'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Usuń'),
          ),
        ],
      ),
    );
    if (shouldDelete != true || !mounted) return;
    try {
      await ref.read(c11MemoryPlacesProvider.notifier).delete(place.id);
      if (!mounted) return;
      setState(() => _message = 'Usunięto wspomnienie i jego współrzędne.');
    } catch (_) {
      if (!mounted) return;
      setState(() => _message = 'Nie udało się usunąć wspomnienia.');
    }
  }

  Future<void> _previewAndShare(List<C11MemoryPlace> places) async {
    final request = await showDialog<_C11ExportRequest>(
      context: context,
      builder: (_) => _C11ExportPreviewDialog(places: places),
    );
    if (request == null || !mounted) return;

    final selectedPlaces = places
        .where((place) => request.selectedIds.contains(place.id))
        .toList(growable: false);
    final text = C11MemoryPlaceExportFormatter.buildText(
      places: selectedPlaces,
      includeApproximateCoordinates: request.includeApproximateCoordinates,
    );
    if (text.isEmpty) return;

    try {
      await C11MemoryPlaceExportService().sharePreview(text);
    } catch (_) {
      if (!mounted) return;
      setState(
        () => _message = 'Nie udało się otworzyć systemowego udostępniania.',
      );
    }
  }

  LatLng _initialCenter(List<C11MemoryPlace> places) {
    final draft = _draftPoint;
    if (draft != null) return draft;
    if (places.isNotEmpty) {
      return LatLng(places.last.latitude, places.last.longitude);
    }
    return _polandCenter;
  }

  double _initialZoom(List<C11MemoryPlace> places) => _draftPoint != null
      ? 15
      : places.isEmpty
      ? 6
      : 12;

  String _dateLabel(DateTime value) {
    final local = value.toLocal();
    return '${local.day.toString().padLeft(2, '0')}.'
        '${local.month.toString().padLeft(2, '0')}.'
        '${local.year}';
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.lullabayColors;

    if (!_androidSupported) {
      return Scaffold(
        backgroundColor: palette.sand,
        appBar: AppBar(
          automaticallyImplyLeading: false,
          leading: const RouteBackButton(fallbackLocation: '/opieka'),
          title: const Text('Mapa wspomnień'),
        ),
        body: const SafeArea(
          child: Center(
            child: Padding(
              padding: EdgeInsets.all(24),
              child: Text(
                'Pierwsza wersja mapy wspomnień jest dostępna tylko na Androidzie.',
                textAlign: TextAlign.center,
              ),
            ),
          ),
        ),
      );
    }

    final placesAsync = ref.watch(c11MemoryPlacesProvider);
    return Scaffold(
      backgroundColor: palette.sand,
      appBar: AppBar(
        automaticallyImplyLeading: false,
        leading: const RouteBackButton(fallbackLocation: '/opieka'),
        title: const Text('Mapa wspomnień'),
      ),
      body: SafeArea(
        child: placesAsync.when(
          data: (places) => _buildContent(context, places),
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (error, stackTrace) => Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.error_outline),
                  const SizedBox(height: 8),
                  const Text('Nie udało się wczytać lokalnych wspomnień.'),
                  TextButton(
                    onPressed: () => ref.invalidate(c11MemoryPlacesProvider),
                    child: const Text('Spróbuj ponownie'),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildContent(BuildContext context, List<C11MemoryPlace> places) {
    final palette = context.lullabayColors;
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
      children: [
        _PrivacyNotice(palette: palette),
        const SizedBox(height: 12),
        if (!_mapEnabled)
          _MapEnableCard(
            palette: palette,
            isLoading: _enablingMap,
            onEnable: _enableMap,
          )
        else ...[
          ClipRRect(
            borderRadius: BorderRadius.circular(18),
            child: SizedBox(
              height: 340,
              child: FlutterMap(
                mapController: _mapController,
                options: MapOptions(
                  initialCenter: _initialCenter(places),
                  initialZoom: _initialZoom(places),
                  minZoom: 5,
                  maxZoom: 18,
                  onMapReady: () => _mapReady = true,
                  onTap: (_, point) => _selectManualPoint(point),
                ),
                children: [
                  TileLayer(
                    urlTemplate:
                        'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                    tileProvider: _tileProvider!,
                    userAgentPackageName: _tileUserAgentPackageName,
                    minZoom: 5,
                    maxZoom: 18,
                    maxNativeZoom: 19,
                    panBuffer: 0,
                  ),
                  MarkerLayer(
                    markers: [
                      for (final place in places)
                        Marker(
                          point: LatLng(place.latitude, place.longitude),
                          width: 42,
                          height: 48,
                          child: Tooltip(
                            message: '${place.kind.label}: ${place.title}',
                            child: Icon(
                              Icons.location_on,
                              size: 42,
                              color: palette.primaryDark,
                            ),
                          ),
                        ),
                      if (_draftPoint case final draft?)
                        Marker(
                          point: draft,
                          width: 46,
                          height: 52,
                          child: Icon(
                            Icons.add_location_alt,
                            size: 44,
                            color: palette.clay,
                          ),
                        ),
                    ],
                  ),
                  SimpleAttributionLayer.singleLink(
                    text: '© OpenStreetMap contributors',
                    showFlutterMapPrefix: false,
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Dotknij mapy, aby ustawić roboczą pinezkę. Nie zapisze się, dopóki nie potwierdzisz formularza.',
            style: LullabayTypography.labelSmall.copyWith(
              color: palette.mutedText,
            ),
          ),
          const SizedBox(height: 8),
          OutlinedButton.icon(
            onPressed: _gettingLocation ? null : _captureCurrentLocation,
            icon: _gettingLocation
                ? const SizedBox.square(
                    dimension: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.my_location),
            label: Text(
              _gettingLocation
                  ? 'Ustalam lokalizację…'
                  : 'Użyj bieżącej lokalizacji raz',
            ),
          ),
          if (_openSettingsOffered) ...[
            const SizedBox(height: 4),
            TextButton.icon(
              onPressed: _openAppSettings,
              icon: const Icon(Icons.settings_outlined),
              label: const Text('Otwórz ustawienia uprawnień'),
            ),
          ],
          if (_draftPoint != null) ...[
            const SizedBox(height: 8),
            Text(
              _draftAccuracyMeters == null
                  ? 'Wybrany punkt jest roboczy.'
                  : 'Punkt roboczy z urządzenia · dokładność około ${_draftAccuracyMeters!.round()} m.',
              style: LullabayTypography.labelSmall.copyWith(
                color: palette.mutedText,
              ),
            ),
            const SizedBox(height: 8),
            FilledButton.icon(
              onPressed: _saving ? null : _addMemory,
              icon: _saving
                  ? const SizedBox.square(
                      dimension: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.add_location_alt),
              label: Text(
                _saving ? 'Zapisuję…' : 'Dodaj wspomnienie w tym punkcie',
              ),
            ),
          ],
        ],
        if (_message != null) ...[
          const SizedBox(height: 8),
          _MessageCard(palette: palette, message: _message!),
        ],
        const SizedBox(height: 22),
        Row(
          children: [
            Expanded(
              child: Text(
                'Zapisane wspomnienia',
                style: LullabayTypography.displayLarge.copyWith(
                  fontSize: 20,
                  color: palette.leaf,
                ),
              ),
            ),
            if (places.isNotEmpty)
              IconButton(
                tooltip: 'Podgląd bezpiecznego eksportu',
                onPressed: () => _previewAndShare(places),
                icon: const Icon(Icons.ios_share_outlined),
              ),
          ],
        ),
        const SizedBox(height: 8),
        if (places.isEmpty)
          Text(
            'Nie ma jeszcze wspomnień. Włącz mapę online, wskaż pinezkę i potwierdź jej nazwę oraz datę.',
            style: LullabayTypography.bodyMedium.copyWith(
              color: palette.mutedText,
            ),
          )
        else
          for (final place in places)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: _MemoryPlaceCard(
                place: place,
                dateLabel: _dateLabel(place.eventDate),
                palette: palette,
                onDelete: () => _deleteMemory(place),
              ),
            ),
        if (places.isNotEmpty) ...[
          const SizedBox(height: 4),
          Text(
            'Eksport otwiera podgląd. Nie udostępniamy tytułów ani dokładnych współrzędnych. Możesz wybrać wpisy i osobno dołączyć przybliżony obszar.',
            style: LullabayTypography.labelSmall.copyWith(
              color: palette.mutedText,
              height: 1.4,
            ),
          ),
        ],
      ],
    );
  }
}

class _PrivacyNotice extends StatelessWidget {
  final LullabayPalette palette;

  const _PrivacyNotice({required this.palette});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: palette.cream,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: palette.sage.withOpacity(0.5)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.privacy_tip_outlined, color: palette.primaryDark),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Prywatność lokalizacji',
                  style: LullabayTypography.bodyMedium.copyWith(
                    color: palette.charcoal,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 7),
          Text(
            'Dokładne współrzędne zapisujemy w prywatnym katalogu aplikacji na tym urządzeniu; aplikacja nie szyfruje ich dodatkowo. Nie wysyłamy ich do geokodera ani na własny serwer. Lokalizację urządzenia odczytujemy tylko po dotknięciu przycisku, a zapis wymaga Twojego potwierdzenia.',
            style: LullabayTypography.labelSmall.copyWith(
              color: palette.mutedText,
              height: 1.45,
            ),
          ),
          const SizedBox(height: 7),
          Text(
            'Mapa używa internetowych kafelków OpenStreetMap. Po ich włączeniu dostawca widzi żądania kafelków i adres IP; obszar oraz poziom zbliżenia mogą ujawnić przybliżone położenie. Oglądane kafelki są buforowane zgodnie z nagłówkami serwera (docelowy limit 32 MB); nie ma pobierania z wyprzedzeniem ani trybu map offline. Nie ma śledzenia w tle.',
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

class _MapEnableCard extends StatelessWidget {
  final LullabayPalette palette;
  final bool isLoading;
  final VoidCallback onEnable;

  const _MapEnableCard({
    required this.palette,
    required this.isLoading,
    required this.onEnable,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: palette.cream,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: palette.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Mapa online jest wyłączona',
            style: LullabayTypography.bodyMedium.copyWith(
              color: palette.charcoal,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 5),
          Text(
            'Dopiero po Twoim dotknięciu pobierzemy kafelki widocznego obszaru. Oglądane kafelki są buforowane zgodnie z nagłówkami serwera (docelowy limit 32 MB). Nie pobieramy ich z wyprzedzeniem i nie oferujemy trybu offline.',
            style: LullabayTypography.labelSmall.copyWith(
              color: palette.mutedText,
              height: 1.4,
            ),
          ),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              onPressed: isLoading ? null : onEnable,
              icon: isLoading
                  ? const SizedBox.square(
                      dimension: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.map_outlined),
              label: Text(
                isLoading ? 'Przygotowuję mapę…' : 'Wczytaj mapę OpenStreetMap',
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _MessageCard extends StatelessWidget {
  final LullabayPalette palette;
  final String message;

  const _MessageCard({required this.palette, required this.message});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: palette.midnight,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Text(
        message,
        style: LullabayTypography.labelSmall.copyWith(
          color: palette.mutedText,
          height: 1.4,
        ),
      ),
    );
  }
}

class _MemoryPlaceCard extends StatelessWidget {
  final C11MemoryPlace place;
  final String dateLabel;
  final LullabayPalette palette;
  final VoidCallback onDelete;

  const _MemoryPlaceCard({
    required this.place,
    required this.dateLabel,
    required this.palette,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: palette.cream,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: palette.border),
      ),
      child: ListTile(
        leading: Icon(Icons.place_outlined, color: palette.primaryDark),
        title: Text(place.title),
        subtitle: Text('${place.kind.label} · $dateLabel'),
        trailing: IconButton(
          tooltip: 'Usuń wspomnienie',
          onPressed: onDelete,
          icon: const Icon(Icons.delete_outline),
        ),
      ),
    );
  }
}

class _C11MemoryInput {
  final C11MemoryPlaceKind kind;
  final String title;
  final DateTime eventDate;

  const _C11MemoryInput({
    required this.kind,
    required this.title,
    required this.eventDate,
  });
}

class _C11AddMemoryDialog extends StatefulWidget {
  final DateTime initialDate;

  const _C11AddMemoryDialog({required this.initialDate});

  @override
  State<_C11AddMemoryDialog> createState() => _C11AddMemoryDialogState();
}

class _C11AddMemoryDialogState extends State<_C11AddMemoryDialog> {
  late final TextEditingController _titleController;
  late C11MemoryPlaceKind _kind;
  late DateTime _eventDate;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _titleController = TextEditingController();
    _kind = C11MemoryPlaceKind.other;
    _eventDate = widget.initialDate;
  }

  @override
  void dispose() {
    _titleController.dispose();
    super.dispose();
  }

  Future<void> _chooseDate() async {
    final date = await showDatePicker(
      context: context,
      initialDate: _eventDate,
      firstDate: DateTime(1900),
      lastDate: DateTime(2100),
    );
    if (date != null && mounted) setState(() => _eventDate = date);
  }

  void _submit() {
    final title = _titleController.text.trim();
    if (title.isEmpty) {
      setState(() => _errorMessage = 'Wpisz krótką nazwę wspomnienia.');
      return;
    }
    Navigator.of(
      context,
    ).pop(_C11MemoryInput(kind: _kind, title: title, eventDate: _eventDate));
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Dodaj wspomnienie'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            TextField(
              controller: _titleController,
              autofocus: true,
              maxLength: 80,
              decoration: const InputDecoration(
                labelText: 'Krótka nazwa wspomnienia',
                hintText: 'Np. Pierwsze kroki w parku',
              ),
            ),
            DropdownButtonFormField<C11MemoryPlaceKind>(
              initialValue: _kind,
              decoration: const InputDecoration(labelText: 'Rodzaj'),
              items: [
                for (final kind in C11MemoryPlaceKind.values)
                  DropdownMenuItem(value: kind, child: Text(kind.label)),
              ],
              onChanged: (value) {
                if (value != null) setState(() => _kind = value);
              },
            ),
            const SizedBox(height: 8),
            ListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Data wspomnienia'),
              subtitle: Text(_formatC11Date(_eventDate)),
              trailing: const Icon(Icons.calendar_month_outlined),
              onTap: _chooseDate,
            ),
            if (_errorMessage != null)
              Text(
                _errorMessage!,
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
            const Text(
              'Dokładna pinezka pozostanie lokalna; wpisany tytuł nie będzie dołączany do eksportu.',
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Anuluj'),
        ),
        FilledButton(onPressed: _submit, child: const Text('Zapisz lokalnie')),
      ],
    );
  }
}

class _C11ExportRequest {
  final Set<String> selectedIds;
  final bool includeApproximateCoordinates;

  const _C11ExportRequest({
    required this.selectedIds,
    required this.includeApproximateCoordinates,
  });
}

class _C11ExportPreviewDialog extends StatefulWidget {
  final List<C11MemoryPlace> places;

  const _C11ExportPreviewDialog({required this.places});

  @override
  State<_C11ExportPreviewDialog> createState() =>
      _C11ExportPreviewDialogState();
}

class _C11ExportPreviewDialogState extends State<_C11ExportPreviewDialog> {
  final Set<String> _selectedIds = {};
  bool _includeApproximateCoordinates = false;

  List<C11MemoryPlace> get _selectedPlaces => widget.places
      .where((place) => _selectedIds.contains(place.id))
      .toList(growable: false);

  String get _previewText => C11MemoryPlaceExportFormatter.buildText(
    places: _selectedPlaces,
    includeApproximateCoordinates: _includeApproximateCoordinates,
  );

  String _dateLabel(DateTime value) {
    final local = value.toLocal();
    return '${local.day.toString().padLeft(2, '0')}.'
        '${local.month.toString().padLeft(2, '0')}.'
        '${local.year}';
  }

  @override
  Widget build(BuildContext context) {
    final maxHeight = MediaQuery.sizeOf(context).height * 0.68;
    return AlertDialog(
      title: const Text('Podgląd eksportu'),
      content: SizedBox(
        width: 460,
        height: maxHeight.clamp(320, 560).toDouble(),
        child: Column(
          children: [
            const Text(
              'Wybierz wspomnienia. W eksporcie pomijamy nazwy i dokładne współrzędne. Możesz osobno zdecydować, czy dołączyć współrzędne zaokrąglone do 0,01° (około 1 km).',
            ),
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton(
                onPressed: () => setState(() {
                  _selectedIds
                    ..clear()
                    ..addAll(widget.places.map((place) => place.id));
                }),
                child: const Text('Zaznacz wszystkie'),
              ),
            ),
            Expanded(
              flex: 3,
              child: ListView(
                children: [
                  for (final place in widget.places)
                    CheckboxListTile(
                      contentPadding: EdgeInsets.zero,
                      value: _selectedIds.contains(place.id),
                      title: Text(place.title),
                      subtitle: Text(
                        '${place.kind.label} · ${_dateLabel(place.eventDate)}',
                      ),
                      onChanged: (selected) => setState(() {
                        if (selected == true) {
                          _selectedIds.add(place.id);
                        } else {
                          _selectedIds.remove(place.id);
                        }
                      }),
                    ),
                ],
              ),
            ),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              value: _includeApproximateCoordinates,
              title: const Text('Dołącz przybliżony obszar'),
              subtitle: const Text(
                'Współrzędne zaokrąglone do 0,01°, a nie dokładny punkt.',
              ),
              onChanged: (value) =>
                  setState(() => _includeApproximateCoordinates = value),
            ),
            const Align(
              alignment: Alignment.centerLeft,
              child: Text('Podgląd tekstu'),
            ),
            Expanded(
              flex: 2,
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: Theme.of(context).colorScheme.surfaceContainerHighest,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: SingleChildScrollView(
                  child: SelectableText(
                    _previewText.isEmpty
                        ? 'Zaznacz co najmniej jedno wspomnienie.'
                        : _previewText,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Anuluj'),
        ),
        FilledButton.icon(
          onPressed: _selectedIds.isEmpty
              ? null
              : () => Navigator.of(context).pop(
                  _C11ExportRequest(
                    selectedIds: Set<String>.from(_selectedIds),
                    includeApproximateCoordinates:
                        _includeApproximateCoordinates,
                  ),
                ),
          icon: const Icon(Icons.ios_share_outlined),
          label: const Text('Udostępnij podgląd'),
        ),
      ],
    );
  }
}

String _formatC11Date(DateTime value) {
  final local = value.toLocal();
  return '${local.day.toString().padLeft(2, '0')}.'
      '${local.month.toString().padLeft(2, '0')}.'
      '${local.year}';
}
