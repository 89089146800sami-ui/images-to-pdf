import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

/// Runs away from the UI isolate. Each image occupies one A4 page.
Future<Uint8List> createPdf(List<String> paths) => compute(buildPdf, paths);

Future<Uint8List> buildPdf(List<String> paths) async {
  if (paths.isEmpty) throw ArgumentError('Select at least one image.');
  final document = pw.Document(compress: true);
  for (final path in paths) {
    final image = pw.MemoryImage(await File(path).readAsBytes());
    final landscape = image.width! > image.height!;
    document.addPage(pw.Page(
      pageFormat: landscape ? PdfPageFormat.a4.landscape : PdfPageFormat.a4,
      margin: const pw.EdgeInsets.all(20),
      build: (_) => pw.Center(child: pw.Image(image, fit: pw.BoxFit.contain)),
    ));
  }
  return document.save();
}
