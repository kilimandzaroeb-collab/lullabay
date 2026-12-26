import 'dart:typed_data';

import 'care_entry.dart';

/// An in-memory page in the C6 album composer.
///
/// Journal pages deliberately carry only a generic entry type and date. They
/// never copy the source entry's title, note, amount, source, or location.
class MemoryAlbumPage {
  final String id;
  final String sourceLabel;
  final DateTime? occurredAt;
  final CareEntryType? journalEntryType;
  final Uint8List? sanitizedJpegBytes;
  final String caption;

  const MemoryAlbumPage({
    required this.id,
    required this.sourceLabel,
    this.occurredAt,
    this.journalEntryType,
    this.sanitizedJpegBytes,
    this.caption = '',
  });

  bool get hasPhoto => sanitizedJpegBytes != null;

  MemoryAlbumPage copyWith({String? caption}) => MemoryAlbumPage(
    id: id,
    sourceLabel: sourceLabel,
    occurredAt: occurredAt,
    journalEntryType: journalEntryType,
    sanitizedJpegBytes: sanitizedJpegBytes,
    caption: caption ?? this.caption,
  );
}
