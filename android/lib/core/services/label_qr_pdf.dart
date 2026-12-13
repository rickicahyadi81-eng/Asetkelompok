import 'dart:typed_data';

import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

import '../../models/aset_model.dart';

/// Membuat label QR aset (stiker 80 x 50 mm) sebagai PDF, lalu mencetak
/// atau membagikannya. Isi QR = nomor index aset, sama dengan yang dibaca
/// modul Scan Aset di aplikasi.
class LabelQrPdf {
  LabelQrPdf._();

  static final PdfPageFormat ukuranLabel = PdfPageFormat(
    80 * PdfPageFormat.mm,
    50 * PdfPageFormat.mm,
    marginAll: 3 * PdfPageFormat.mm,
  );

  static const _navy = PdfColor.fromInt(0xFF0B1F3A);
  static const _oranye = PdfColor.fromInt(0xFFFF7A1A);
  static const _abu = PdfColor.fromInt(0xFF5B6B85);

  /// Nama file aman: nomor index berisi "/" yang tidak boleh ada di nama file.
  static String namaFile(AsetModel aset) =>
      'Label-QR-${aset.nomorIndex.replaceAll(RegExp(r'[\\/:*?"<>| ]'), '-')}.pdf';

  static Future<Uint8List> buat(AsetModel aset, {PdfPageFormat? format}) async {
    final doc = pw.Document(
      title: 'Label QR ${aset.nomorIndex}',
      author: 'SI-ASET',
      subject: aset.namaAset,
    );
    // Kertas stiker 80x50 mm: label memenuhi halaman. Kertas biasa (A4/Letter):
    // label di pojok kiri atas dengan jarak 10 mm agar tidak terpotong printer.
    final kertasBiasa = format != null && format.width > ukuranLabel.width + PdfPageFormat.mm;
    final halaman = kertasBiasa ? format.copyWith(marginTop: 10 * PdfPageFormat.mm, marginLeft: 10 * PdfPageFormat.mm) : ukuranLabel;

    doc.addPage(
      pw.Page(
        pageFormat: halaman,
        build: (_) => pw.Align(
          alignment: pw.Alignment.topLeft,
          child: pw.SizedBox(
            width: ukuranLabel.availableWidth,
            height: ukuranLabel.availableHeight,
            child: _label(aset),
          ),
        ),
      ),
    );
    return doc.save();
  }

  static pw.Widget _label(AsetModel aset) {
    String? baris(String? teks) => (teks == null || teks.trim().isEmpty || teks == '-') ? null : teks.trim();
    final info = <String>[
      if (baris(aset.namaKantor) != null) aset.namaKantor!,
      if (baris(aset.namaKategori) != null) aset.namaKategori!,
      if (baris(aset.merk) != null || baris(aset.tipeModel) != null)
        [baris(aset.merk), baris(aset.tipeModel)].whereType<String>().join(' '),
    ];

    return pw.Container(
      decoration: pw.BoxDecoration(
        border: pw.Border.all(color: _navy, width: 1.2),
        borderRadius: pw.BorderRadius.circular(5),
      ),
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.stretch,
        children: [
          // Pita judul
          pw.Container(
            padding: const pw.EdgeInsets.symmetric(horizontal: 6, vertical: 3),
            decoration: const pw.BoxDecoration(
              color: _navy,
              borderRadius: pw.BorderRadius.only(topLeft: pw.Radius.circular(4), topRight: pw.Radius.circular(4)),
            ),
            child: pw.Row(
              mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
              children: [
                pw.Text('SI-ASET', style: pw.TextStyle(color: _oranye, fontSize: 8, fontWeight: pw.FontWeight.bold, letterSpacing: 1)),
                pw.Text('LABEL ASET RESMI', style: const pw.TextStyle(color: PdfColors.white, fontSize: 6.5, letterSpacing: .8)),
              ],
            ),
          ),
          pw.Expanded(
            child: pw.Padding(
              padding: const pw.EdgeInsets.all(5),
              child: pw.Row(
                crossAxisAlignment: pw.CrossAxisAlignment.center,
                children: [
                  pw.BarcodeWidget(
                    barcode: pw.Barcode.qrCode(errorCorrectLevel: pw.BarcodeQRCorrectionLevel.medium),
                    data: aset.nomorIndex,
                    width: 30 * PdfPageFormat.mm,
                    height: 30 * PdfPageFormat.mm,
                    color: _navy,
                  ),
                  pw.SizedBox(width: 6),
                  pw.Expanded(
                    child: pw.Column(
                      crossAxisAlignment: pw.CrossAxisAlignment.start,
                      mainAxisAlignment: pw.MainAxisAlignment.center,
                      children: [
                        pw.Text(
                          aset.namaAset,
                          maxLines: 3,
                          style: pw.TextStyle(fontSize: 8.5, fontWeight: pw.FontWeight.bold, color: _navy),
                        ),
                        pw.SizedBox(height: 4),
                        pw.Container(
                          padding: const pw.EdgeInsets.symmetric(horizontal: 3, vertical: 1.5),
                          decoration: pw.BoxDecoration(
                            color: const PdfColor.fromInt(0xFFFFF1E6),
                            borderRadius: pw.BorderRadius.circular(2),
                          ),
                          child: pw.Text(
                            aset.nomorIndex,
                            style: pw.TextStyle(fontSize: 7.5, fontWeight: pw.FontWeight.bold, color: _oranye),
                          ),
                        ),
                        pw.SizedBox(height: 4),
                        ...info.take(3).map(
                              (t) => pw.Padding(
                                padding: const pw.EdgeInsets.only(bottom: 1),
                                child: pw.Text(t, maxLines: 1, style: const pw.TextStyle(fontSize: 6.5, color: _abu)),
                              ),
                            ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          pw.Container(
            padding: const pw.EdgeInsets.symmetric(vertical: 2),
            decoration: const pw.BoxDecoration(border: pw.Border(top: pw.BorderSide(color: PdfColors.grey400, width: .5))),
            child: pw.Text(
              'Pindai dengan aplikasi SI-ASET  -  Jangan dilepas / dirusak',
              textAlign: pw.TextAlign.center,
              style: const pw.TextStyle(fontSize: 5.5, color: _abu),
            ),
          ),
        ],
      ),
    );
  }

  /// Membuka dialog cetak Android (pilih printer atau "Simpan sebagai PDF").
  static Future<void> cetak(AsetModel aset) {
    return Printing.layoutPdf(
      name: namaFile(aset),
      format: ukuranLabel,
      // Label tetap ukuran 80 x 50 mm di pojok kiri atas kertas apa pun yang dipilih.
      onLayout: (format) => buat(aset, format: format),
    );
  }

  /// Membagikan file PDF (simpan ke Files/Drive, kirim via WhatsApp/email, dll.).
  static Future<void> exportPdf(AsetModel aset) async {
    final bytes = await buat(aset);
    await Printing.sharePdf(bytes: bytes, filename: namaFile(aset));
  }
}
