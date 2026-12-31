import 'dart:io';
import 'dart:math' as math;
import 'package:flutter/foundation.dart';
import 'package:image/image.dart' as img;
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:spine_clustering/spine_clustering.dart';

import 'ocr_engine.dart';

/// Deterministic cross-run FNV-1a synthetic catalog ID in the high 30-bit space
/// `[0x40000000, 0x7FFFFFFF]` so offline / ISBN-cached rows stay stable across
/// app restarts and never collide with low positive Postgres sequence IDs.
int stableSyntheticCatalogId(String key) {
  var hash = 0x811c9dc5;
  for (final codeUnit in key.codeUnits) {
    hash ^= codeUnit & 0xFF;
    hash = (hash * 0x01000193) & 0xFFFFFFFF;
  }
  return 0x40000000 | (hash & 0x3FFFFFFF);
}

({int width, int height})? _decodeDimensionsTask(Uint8List bytes) {
  final raw = img.decodeImage(bytes);
  if (raw == null) return null;
  final baked = img.bakeOrientation(raw);
  return (width: baked.width, height: baked.height);
}

List<({String id, Uint8List pngBytes, String hexColor})> _cropSpinesBatchTask(
  ({
    Uint8List bytes,
    List<({String id, int x, int y, int width, int height})> rects,
  }) args,
) {
  final raw = img.decodeImage(args.bytes);
  if (raw == null) return const [];
  final decoded = img.bakeOrientation(raw);

  final out = <({String id, Uint8List pngBytes, String hexColor})>[];
  for (final rect in args.rects) {
    final x = rect.x.clamp(0, math.max(0, decoded.width - 1)).toInt();
    final y = rect.y.clamp(0, math.max(0, decoded.height - 1)).toInt();
    final w = math.min(rect.width, decoded.width - x).toInt();
    final h = math.min(rect.height, decoded.height - y).toInt();
    if (w < 2 || h < 2) continue;

    final cropped = img.copyCrop(decoded, x: x, y: y, width: w, height: h);
    out.add((
      id: rect.id,
      pngBytes: Uint8List.fromList(img.encodePng(cropped)),
      hexColor: ScanController._extractDominantColor(cropped),
    ));
  }
  return out;
}

class ScanResult {
  const ScanResult({
    required this.candidates,
    required this.cropPaths,
    required this.dominantColors,
  });

  final List<SpineCandidate> candidates;
  final Map<String, String> cropPaths;
  final Map<String, String> dominantColors;
}

typedef ScanProgressCallback = void Function(
  double progress,
  String log, {
  List<SpineCandidate>? detectedSoFar,
});

class ScanController {
  ScanController({OcrEngine? engine}) : _engine = engine ?? OcrEngine();

  final OcrEngine _engine;

  Future<ScanResult> runScan({
    required String imagePath,
    required ScanProgressCallback onProgress,
  }) async {
    if (kIsWeb) {
      throw UnsupportedError(
        'Scan pipeline is not supported on web; runs on device.',
      );
    }

    final file = File(imagePath);
    if (!file.existsSync()) {
      throw ArgumentError('Image file not found at $imagePath');
    }

    onProgress(0.05, 'GÖRÜNTÜ YÜKLENİYOR...');
    final bytes = await file.readAsBytes();
    final dims = await compute(_decodeDimensionsTask, bytes);
    if (dims == null) {
      throw StateError('Görüntü çözülemedi.');
    }

    final origW = dims.width;
    final origH = dims.height;
    final allElements = <OcrTextElement>[];

    // 4 rotations for text detection per SPINE_BLUEPRINT.md 7.3 step 1
    const rotations = [0, 90, 180, 270];
    for (var i = 0; i < rotations.length; i++) {
      final rot = rotations[i];
      final prog = 0.10 + (i / rotations.length) * 0.45;
      onProgress(prog, 'OCR ÇALIŞTIRILIYOR [$rot°]...');

      final elements = await _engine.recognizePath(
        imagePath,
        rotationDegrees: rot,
        imageWidth: origW,
        imageHeight: origH,
      );
      allElements.addAll(elements);
    }

    onProgress(0.60, 'METİN BLOKLARI KÜMELENİYOR...');
    final candidates = segmentSpines(allElements);

    onProgress(
      0.70,
      '${candidates.length} SIRT ADAYI TESPİT EDİLDİ.',
      detectedSoFar: candidates,
    );

    // Step 9: Crop candidates and extract dominant colors off the main isolate
    final appDir = await getApplicationDocumentsDirectory();
    final capturesDir = Directory(p.join(appDir.path, 'spine', 'captures'));
    if (!capturesDir.existsSync()) {
      capturesDir.createSync(recursive: true);
    }

    final rects = <({String id, int x, int y, int width, int height})>[];
    for (final cand in candidates) {
      final margin = cand.bbox.width * 0.04;
      final clampedBox = cand.bbox.expand(margin).clampTo(origW, origH);
      final cropW = clampedBox.width.round();
      final cropH = clampedBox.height.round();
      if (cropW >= 2 && cropH >= 2) {
        rects.add((
          id: cand.id,
          x: clampedBox.left.round(),
          y: clampedBox.top.round(),
          width: cropW,
          height: cropH,
        ));
      }
    }

    final timestamp = DateTime.now().microsecondsSinceEpoch;
    final cropPaths = <String, String>{};
    final dominantColors = <String, String>{};

    if (rects.isNotEmpty) {
      onProgress(0.75, 'SIRTLAR AYRIŞTIRILIYOR...');
      final croppedResults = await compute(_cropSpinesBatchTask, (
        bytes: bytes,
        rects: rects,
      ));

      for (var i = 0; i < croppedResults.length; i++) {
        final item = croppedResults[i];
        final prog = 0.80 + (i / math.max(1, croppedResults.length)) * 0.18;
        onProgress(prog, 'SIRT KAYDEDİLİYOR [${item.id}]...');

        final cropFilename = 'spine_${timestamp}_${item.id}.png';
        final cropFile = File(p.join(capturesDir.path, cropFilename));
        await cropFile.writeAsBytes(item.pngBytes);

        cropPaths[item.id] = cropFile.path;
        dominantColors[item.id] = item.hexColor;
      }
    }

    onProgress(1.0, 'İŞLEM TAMAMLANDI.');

    return ScanResult(
      candidates: candidates,
      cropPaths: cropPaths,
      dominantColors: dominantColors,
    );
  }

  void dispose() {
    _engine.dispose();
  }

  static String _extractDominantColor(img.Image image, {int sampleSize = 64}) {
    final small = image.width > sampleSize || image.height > sampleSize
        ? img.copyResize(
            image,
            width: image.width >= image.height ? sampleSize : null,
            height: image.height > image.width ? sampleSize : null,
          )
        : image;

    final counts = <int, int>{};
    final sums = <int, List<int>>{};
    for (final pixel in small) {
      final r = pixel.r.toInt();
      final g = pixel.g.toInt();
      final b = pixel.b.toInt();
      final bucket = (r >> 4) << 8 | (g >> 4) << 4 | (b >> 4);
      counts[bucket] = (counts[bucket] ?? 0) + 1;
      final sum = sums[bucket] ??= [0, 0, 0];
      sum[0] += r;
      sum[1] += g;
      sum[2] += b;
    }
    if (counts.isEmpty) return '#3A332A';

    var bestBucket = counts.keys.first;
    var bestCount = 0;
    counts.forEach((bucket, count) {
      if (count > bestCount) {
        bestCount = count;
        bestBucket = bucket;
      }
    });

    final sum = sums[bestBucket]!;
    final r = (sum[0] / bestCount).round().clamp(0, 255);
    final g = (sum[1] / bestCount).round().clamp(0, 255);
    final b = (sum[2] / bestCount).round().clamp(0, 255);
    return '#${_hex(r)}${_hex(g)}${_hex(b)}';
  }

  static String _hex(int value) => value.toRadixString(16).padLeft(2, '0');
}
