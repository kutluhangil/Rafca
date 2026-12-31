import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/legacy.dart';
import 'package:spine_clustering/spine_clustering.dart';

import '../../capture/scan/ocr_engine.dart';
import '../../library/data/library_repository.dart';
import '../models/ar_lens_models.dart';
import '../services/ar_matching_engine.dart';

final arMatchingEngineProvider = Provider<ArMatchingEngine>((ref) {
  final engine = ArMatchingEngine();
  // Keep engine index fresh with latest books
  ref.listen(libraryRepositoryProvider, (previous, next) async {
    final books = await next.getAllBooks();
    engine.updateIndex(books);
  });
  return engine;
});

final arLensControllerProvider =
    StateNotifierProvider<ArLensController, ArLensState>((ref) {
  final engine = ref.watch(arMatchingEngineProvider);
  final repo = ref.watch(libraryRepositoryProvider);
  return ArLensController(engine: engine, repo: repo);
});

/// Controls real-time OCR frame ingestion, 450ms throttling, and HUD item classification.
class ArLensController extends StateNotifier<ArLensState> {
  ArLensController({
    required this.engine,
    required this.repo,
    OcrEngine? ocrEngine,
  })  : _ocr = ocrEngine ?? OcrEngine(),
        super(const ArLensState());

  final ArMatchingEngine engine;
  final LibraryRepository repo;
  final OcrEngine _ocr;

  /// Activates the AR lens and initializes the index from the library.
  Future<void> startLens() async {
    final books = await repo.getAllBooks();
    if (!mounted) return;
    engine.updateIndex(books);
    state = state.copyWith(isActive: true, items: []);
  }

  /// Deactivates the AR lens and clears HUD items.
  void stopLens() {
    if (!mounted) return;
    state = state.copyWith(isActive: false, isProcessing: false, items: []);
  }

  /// Cheap synchronous pre-check so camera stream callbacks can skip copying
  /// multi-megabyte YUV frame buffers while throttled or busy.
  bool get canAcceptFrame => mounted && !_shouldDropFrame();

  bool _shouldDropFrame() {
    if (!state.isActive || state.isProcessing) return true;
    final now = DateTime.now();
    if (state.lastProcessedAt != null &&
        now.difference(state.lastProcessedAt!) <
            const Duration(milliseconds: 450)) {
      return true;
    }
    return false;
  }

  /// Processes an incoming camera frame from a file path.
  ///
  /// Drops frame if a previous frame is still processing or if under 450ms threshold (2 FPS target).
  Future<void> processFrame({
    required String imagePath,
    required int imageWidth,
    required int imageHeight,
  }) async {
    if (!canAcceptFrame) return;

    state = state.copyWith(isProcessing: true);

    try {
      final elements = await _ocr.recognizePath(
        imagePath,
        rotationDegrees: 0,
        imageWidth: imageWidth,
        imageHeight: imageHeight,
      );
      if (!mounted || !state.isActive) return;
      _publishElements(
        elements,
        effectiveWidth: imageWidth,
        effectiveHeight: imageHeight,
      );
    } catch (_) {
      if (mounted) {
        state = state.copyWith(isProcessing: false);
      }
    }
  }

  /// Processes an incoming raw camera stream frame (`CameraImage` bytes) without
  /// touching disk. Used by `CameraScreen.startImageStream`.
  Future<void> processRawFrame({
    required Uint8List bytes,
    required int imageWidth,
    required int imageHeight,
    required int rotationDegrees,
    required int formatRawValue,
    required int bytesPerRow,
  }) async {
    if (!canAcceptFrame) return;
    if (bytes.isEmpty || imageWidth <= 0 || imageHeight <= 0) return;

    state = state.copyWith(isProcessing: true);

    try {
      final elements = await _ocr.recognizeRawFrame(
        bytes: bytes,
        width: imageWidth,
        height: imageHeight,
        rotationDegrees: rotationDegrees,
        formatRawValue: formatRawValue,
        bytesPerRow: bytesPerRow,
      );
      if (!mounted || !state.isActive) return;

      final isQuarterTurn = rotationDegrees == 90 || rotationDegrees == 270;
      final effectiveWidth = isQuarterTurn ? imageHeight : imageWidth;
      final effectiveHeight = isQuarterTurn ? imageWidth : imageHeight;

      _publishElements(
        elements,
        effectiveWidth: effectiveWidth,
        effectiveHeight: effectiveHeight,
      );
    } catch (_) {
      if (mounted) {
        state = state.copyWith(isProcessing: false);
      }
    }
  }

  void _publishElements(
    List<OcrTextElement> elements, {
    required int effectiveWidth,
    required int effectiveHeight,
  }) {
    final detectedItems = <ArDetectedItem>[];
    final groups = _clusterTextElements(elements);

    for (var i = 0; i < groups.length; i++) {
      final group = groups[i];
      final rawText = group.text;
      if (rawText.trim().length < 3) continue;

      final normalizedRect = Rect.fromLTRB(
        (group.bbox.left / effectiveWidth).clamp(0.0, 1.0),
        (group.bbox.top / effectiveHeight).clamp(0.0, 1.0),
        (group.bbox.right / effectiveWidth).clamp(0.0, 1.0),
        (group.bbox.bottom / effectiveHeight).clamp(0.0, 1.0),
      );

      final classified = engine.classifyText(
        id: 'ar_$i',
        rawText: rawText,
        normalizedRect: normalizedRect,
      );

      detectedItems.add(classified);
    }

    state = state.copyWith(
      items: detectedItems,
      isProcessing: false,
      lastProcessedAt: DateTime.now(),
    );
  }

  /// Simple bounding-box clustering for real-time live preview.
  List<({String text, Rect bbox})> _clusterTextElements(
    List<OcrTextElement> elements,
  ) {
    if (elements.isEmpty) return const [];

    final list = <({String text, Rect bbox})>[];
    for (final el in elements) {
      double minX = double.infinity;
      double minY = double.infinity;
      double maxX = double.negativeInfinity;
      double maxY = double.negativeInfinity;

      for (final pt in el.corners) {
        minX = math.min(minX, pt.x);
        minY = math.min(minY, pt.y);
        maxX = math.max(maxX, pt.x);
        maxY = math.max(maxY, pt.y);
      }

      if (maxX > minX && maxY > minY) {
        list.add((
          text: el.text,
          bbox: Rect.fromLTRB(minX, minY, maxX, maxY),
        ));
      }
    }
    return list;
  }

  @override
  void dispose() {
    _ocr.dispose();
    super.dispose();
  }
}
