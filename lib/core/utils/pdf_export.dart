import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

Future<void> exportModuleToPdf({
  required String title,
  required String body,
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
        ],
      ),
    ),
  );
  // W przyszłości: zapisywanie do pliku przez printing
  // print(await pdf.save());
}
