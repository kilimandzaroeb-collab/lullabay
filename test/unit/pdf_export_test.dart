import 'package:flutter_test/flutter_test.dart';
import 'package:lullabay/core/utils/care_entry_pdf_export.dart';
import 'package:lullabay/core/utils/pdf_export.dart';
import 'package:lullabay/data/models/care_entry.dart';
import 'package:lullabay/data/sources/module_json_loader.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('moduł z polskimi znakami generuje poprawny PDF bez share sheeta', () async {
    const module = ModuleContent(
      moduleId: 'sleep',
      title: 'Sen i odpoczynek',
      description: 'Materiał edukacyjny dla rodzin.',
      referenceBooks: ['Przykładowe źródło'],
      stages: [
        ModuleStageContent(
          ageRange: '0–3 miesiące',
          title: 'Spokojny rytuał',
          content: 'Żółć, gęślą jaźń i krótkie wskazówki.',
          tips: ['Zachowaj prosty, przewidywalny rytm.'],
        ),
      ],
    );

    final bytes = await buildModulePdfBytes(module: module);

    expect(String.fromCharCodes(bytes.take(5)), '%PDF-');
    expect(bytes.length, greaterThan(1000));
  });

  test('dziennik opieki generuje poprawny PDF z wpisem i z pustym stanem', () async {
    final entry = CareEntry(
      id: 'entry-1',
      type: CareEntryType.feeding,
      startedAt: DateTime(2026, 12, 12, 9, 30),
      feedingMethods: const ['breastfeeding'],
      amount: 90,
      unit: 'ml',
      note: 'Notatka z polskimi znakami: ąęłńóśźż.',
    );

    final withEntry = await buildCareEntriesPdfBytes([entry]);
    final empty = await buildCareEntriesPdfBytes(const []);

    expect(String.fromCharCodes(withEntry.take(5)), '%PDF-');
    expect(withEntry.length, greaterThan(1000));
    expect(String.fromCharCodes(empty.take(5)), '%PDF-');
    expect(empty.length, greaterThan(500));
  });
}
