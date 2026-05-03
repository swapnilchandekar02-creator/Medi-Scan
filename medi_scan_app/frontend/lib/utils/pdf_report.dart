import 'dart:io';
import 'package:pdf/widgets.dart' as pw;
import 'package:pdf/pdf.dart';
import 'package:printing/printing.dart';

class PdfReport {

  static Future<void> generate({
    required File imageFile,
    required Map<String, dynamic> result,
  }) async {

    final pdf = pw.Document();

    final image = pw.MemoryImage(
      await imageFile.readAsBytes(),
    );

    final b0 = result["B0_prediction"];
    final b4 = result["B4_prediction"];
    final ens = result["Ensemble_prediction"];

    pdf.addPage(
      pw.Page(
        pageFormat: PdfPageFormat.a4,
        build: (context) {

          return pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [

              /// TITLE
              pw.Text(
                "MediScan AI Report",
                style: pw.TextStyle(
                  fontSize: 24,
                  fontWeight: pw.FontWeight.bold,
                ),
              ),

              pw.SizedBox(height: 20),

              /// IMAGE
              pw.Center(
                child: pw.Image(image, height: 250),
              ),

              pw.SizedBox(height: 20),

              /// TABLE
              pw.Table(
                border: pw.TableBorder.all(),
                children: [

                  _row("Model", "Prediction", "Confidence"),

                  _row("EfficientNet B0",
                      b0?["fracture_type"],
                      b0?["confidence"]),

                  _row("EfficientNet B4",
                      b4?["fracture_type"],
                      b4?["confidence"]),

                  _row("Final Ensemble",
                      ens?["fracture_type"],
                      ens?["confidence"]),
                ],
              ),

              pw.SizedBox(height: 20),

              /// BLOCKCHAIN
              if (result["record_hash"] != null)
                pw.Text("Record Hash:\n${result["record_hash"]}"),

              pw.SizedBox(height: 8),

              if (result["blockchain_tx"] != null)
                pw.Text("Transaction ID:\n${result["blockchain_tx"]}"),
            ],
          );
        },
      ),
    );

    await Printing.layoutPdf(
      onLayout: (format) async => pdf.save(),
    );
  }

  static pw.TableRow _row(String a, dynamic b, dynamic c) {
    return pw.TableRow(
      children: [
        pw.Padding(padding: const pw.EdgeInsets.all(8), child: pw.Text(a)),
        pw.Padding(padding: const pw.EdgeInsets.all(8), child: pw.Text("${b ?? "N/A"}")),
        pw.Padding(
          padding: const pw.EdgeInsets.all(8),
          child: pw.Text(
            c != null ? "${(c * 100).toStringAsFixed(1)}%" : "N/A",
          ),
        ),
      ],
    );
  }
}
