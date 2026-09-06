import 'dart:convert';
import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:image_to_pdf/pdf_service.dart';

void main() {
  test('Rejects an empty selection', () async {
    await expectLater(buildPdf([]), throwsArgumentError);
  });
  test('Produces a PDF with one page per image', () async {
    final directory = await Directory.systemTemp.createTemp('image-pdf-test');
    addTearDown(() => directory.delete(recursive: true));
    final source = File('android/app/src/main/res/mipmap-mdpi/ic_launcher.png');
    final image = await source.copy('${directory.path}/sample.png');
    final bytes = await buildPdf([image.path, image.path]);
    final content = latin1.decode(bytes);
    expect(content.startsWith('%PDF-'), isTrue);
    expect(RegExp(r'/Type\s*/Page\b').allMatches(content).length, 2);
    expect(content, contains('%%EOF'));
  });
  test('Reports an unreadable source instead of silently dropping it', () async {
    await expectLater(buildPdf(['missing-photo.jpg']), throwsA(isA<FileSystemException>()));
  });
}
