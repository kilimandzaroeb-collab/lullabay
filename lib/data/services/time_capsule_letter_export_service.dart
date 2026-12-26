import 'dart:ui';

import 'package:share_plus/share_plus.dart';

import '../models/time_capsule_letter.dart';

/// Opens the system share UI only after an explicit user action.
class TimeCapsuleLetterExportService {
  static String buildText(TimeCapsuleLetter letter) {
    final dueAt = letter.readAt.toLocal();
    final date =
        '${dueAt.day.toString().padLeft(2, '0')}.${dueAt.month.toString().padLeft(2, '0')}.${dueAt.year}';
    final time =
        '${dueAt.hour.toString().padLeft(2, '0')}:${dueAt.minute.toString().padLeft(2, '0')}';
    final recipient = letter.recipientLabel?.trim();
    return [
      letter.title,
      if (recipient != null && recipient.isNotEmpty) 'Dla: $recipient',
      'Do odczytania: $date, $time',
      '',
      letter.body,
    ].join('\n');
  }

  Future<ShareResultStatus> share(
    TimeCapsuleLetter letter, {
    Rect? sharePositionOrigin,
  }) async {
    final result = await SharePlus.instance.share(
      ShareParams(
        title: 'Eksport listu z Lullabay',
        text: buildText(letter),
        sharePositionOrigin: sharePositionOrigin,
      ),
    );
    return result.status;
  }
}
