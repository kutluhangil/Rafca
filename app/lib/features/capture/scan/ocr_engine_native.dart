import 'dart:io';
import 'dart:ui' show Size;

import 'package:flutter/foundation.dart';
import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';
import 'package:image/image.dart' as img;
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:spine_clustering/spine_clustering.dart';

/// Isolate worker to decode, bake EXIF orientation, optionally rotate and encode JPG.
({int width, int height, Uint8List? rotatedJpg})? _prepareImageForOcrTask(
  ({Uint8List bytes, int rotationDegrees}) args,
) {
  final raw = img.decodeImage(args.bytes);
  if (raw == null) return null;
  final baked = img.bakeOrientation(raw);
  if (args.rotationDegrees == 0) {
    return (width: baked.width, height: baked.height, rotatedJpg: null);
  }
  final rotated = img.copyRotate(baked, angle: args.rotationDegrees);
  return (
    width: baked.width,
    height: baked.height,
    rotatedJpg: Uint8List.fromList(img.encodeJpg(rotated, quality: 90)),
  );
}

class OcrEngine {
  OcrEngine()
      : _recognizer = TextRecognizer(script: TextRecognitionScript.latin);

  final TextRecognizer _recognizer;
  bool _disposed = false;

  /// Runs OCR on [imagePath] rotated clockwise by [rotationDegrees] (0, 90, 180, 270),
  /// and returns recognized elements mapped back to original image coordinates.
  Future<List<OcrTextElement>> recognizePath(
    String imagePath, {
    int rotationDegrees = 0,
    int? imageWidth,
    int? imageHeight,
  }) async {
    if (_disposed) return const [];
    final originalFile = File(imagePath);
    if (!originalFile.existsSync()) {
      throw ArgumentError('Image file does not exist at $imagePath');
    }

    int origW = imageWidth ?? 0;
    int origH = imageHeight ?? 0;

    String targetPath = imagePath;
    File? tempFile;

    if (origW == 0 || origH == 0 || rotationDegrees != 0) {
      final bytes = await originalFile.readAsBytes();
      final prepared = await compute(_prepareImageForOcrTask, (
        bytes: bytes,
        rotationDegrees: rotationDegrees,
      ));
      if (prepared == null) {
        throw StateError('Cannot decode image at $imagePath');
      }
      origW = prepared.width;
      origH = prepared.height;

      if (prepared.rotatedJpg != null) {
        final tempDir = await getTemporaryDirectory();
        final tempFilename =
            'rot_${rotationDegrees}_${DateTime.now().microsecondsSinceEpoch}_${p.basenameWithoutExtension(imagePath)}.jpg';
        tempFile = File(p.join(tempDir.path, tempFilename));
        await tempFile.writeAsBytes(prepared.rotatedJpg!);
        targetPath = tempFile.path;
      }
    }

    try {
      if (_disposed) return const [];
      final inputImage = InputImage.fromFilePath(targetPath);
      final recognizedText = await _recognizer.processImage(inputImage);
      return _extractElements(
        recognizedText,
        rotationDegrees: rotationDegrees,
        origWidth: origW,
        origHeight: origH,
        unrotate: true,
      );
    } finally {
      if (tempFile != null && tempFile.existsSync()) {
        try {
          await tempFile.delete();
        } catch (_) {}
      }
    }
  }

  /// Runs lightweight live OCR directly on a raw camera stream frame (NV21 / BGRA8888).
  Future<List<OcrTextElement>> recognizeRawFrame({
    required Uint8List bytes,
    required int width,
    required int height,
    required int rotationDegrees,
    required int formatRawValue,
    required int bytesPerRow,
  }) async {
    if (_disposed) return const [];
    final rotation = InputImageRotationValue.fromRawValue(rotationDegrees) ??
        InputImageRotation.rotation0deg;
    final format = InputImageFormatValue.fromRawValue(formatRawValue) ??
        InputImageFormat.nv21;

    final inputImage = InputImage.fromBytes(
      bytes: bytes,
      metadata: InputImageMetadata(
        size: Size(width.toDouble(), height.toDouble()),
        rotation: rotation,
        format: format,
        bytesPerRow: bytesPerRow,
      ),
    );

    final recognizedText = await _recognizer.processImage(inputImage);
    return _extractElements(
      recognizedText,
      rotationDegrees: rotationDegrees,
      origWidth: width,
      origHeight: height,
      unrotate: false,
    );
  }

  List<OcrTextElement> _extractElements(
    RecognizedText recognizedText, {
    required int rotationDegrees,
    required int origWidth,
    required int origHeight,
    required bool unrotate,
  }) {
    final elements = <OcrTextElement>[];

    for (final block in recognizedText.blocks) {
      for (final line in block.lines) {
        final lineCorners = line.cornerPoints;
        if (lineCorners.length != 4) continue;

        final corners = <Point2>[];
        for (final pt in lineCorners) {
          final point = Point2(pt.x.toDouble(), pt.y.toDouble());
          corners.add(
            unrotate
                ? unrotatePoint(point, rotationDegrees, origWidth, origHeight)
                : point,
          );
        }

        final text = line.text.trim();
        if (text.isNotEmpty) {
          elements.add(
            OcrTextElement(
              text: text,
              corners: corners,
              sourceRotation: rotationDegrees,
              confidence: line.confidence,
            ),
          );
        }
      }
    }

    return elements;
  }

  void dispose() {
    if (_disposed) return;
    _disposed = true;
    _recognizer.close();
  }
}
