import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';

import '../util/date_parse.dart';

/// قراءة النص من صورة على الجهاز نفسه (ML Kit مدمج، مفيش أي تحميل من النت).
class OcrService {
  /// بيرجع التواريخ اللي لقاها في الصورة. لو حصل أي خطأ بيرجع قائمة فاضية
  /// والتطبيق بيكمّل بالتاريخ اليدوي زي ما هو.
  static Future<List<DateCandidate>> datesFromImage(String imagePath) async {
    TextRecognizer? recognizer;
    try {
      recognizer = TextRecognizer(script: TextRecognitionScript.latin);
      final RecognizedText recognized = await recognizer.processImage(InputImage.fromFilePath(imagePath));
      final StringBuffer sb = StringBuffer();
      if (recognized.blocks.isEmpty) {
        sb.write(recognized.text);
      } else {
        for (final TextBlock block in recognized.blocks) {
          for (final TextLine line in block.lines) {
            sb.writeln(line.text);
          }
        }
      }
      return extractDateCandidates(sb.toString());
    } catch (_) {
      return <DateCandidate>[];
    } finally {
      try {
        await recognizer?.close();
      } catch (_) {}
    }
  }
}
