import 'dart:typed_data';

import 'package:spine_clustering/spine_clustering.dart';

/// Web stub for OCR engine. Throws UnsupportedError per CLAUDE.md.
class OcrEngine {
  const OcrEngine();

  Future<List<OcrTextElement>> recognizePath(
    String imagePath, {
    int rotationDegrees = 0,
    int? imageWidth,
    int? imageHeight,
  }) async {
    throw UnsupportedError(
      'OCR (google_mlkit_text_recognition) is only supported on mobile platforms.',
    );
  }

  Future<List<OcrTextElement>> recognizeRawFrame({
    required Uint8List bytes,
    required int width,
    required int height,
    required int rotationDegrees,
    required int formatRawValue,
    required int bytesPerRow,
  }) async {
    throw UnsupportedError(
      'Live OCR (google_mlkit_text_recognition) is only supported on mobile platforms.',
    );
  }

  void dispose() {}
}
