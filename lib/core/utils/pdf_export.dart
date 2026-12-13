import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

Future<void> exportModuleToPdf({
  required String title,
  required String body,
  required List<String> references,
}) async {
  final pdf = pw.Document();
  pdf.addPage(
    pw.Page(
      pageFormat: PdfPageFormat.a4,
      build: (context) => pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.Text(title, style: pw.TextStyle(fontSize: 24, fontWeight: pw.FontWeight.bold)),
          pw.SizedBox(height: 16),
          pw.Text(body, style: pw.TextStyle(fontSize: 14, lineHeight: 1.5)),
          pw.SizedBox(height: 24),
          pw.Text('Źródła:', style: pw.TextStyle(fontSize: 16, fontWeight: pw.FontWeight.bold)),
          ...references.map((ref) => pw.Text('• $ref', style: pw.TextStyle(fontSize: 12))).toList(),
        ],
      ),
    ),
  );
  // W przyszłości: zapisywanie do pliku przez printing
  // print(await pdf.save());
}
