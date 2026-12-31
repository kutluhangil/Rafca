import 'dart:io';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image/image.dart' as img;
import 'package:spine_clustering/spine_clustering.dart';

import '../../../core/api/match_api_client.dart';
import '../../../core/database/app_database.dart';
import '../../../core/database/tables.dart';
import '../../../core/localization/locale_controller.dart';
import '../../../core/router/app_router.dart';
import '../../../design/components/book_art.dart';
import '../../../design/components/liquid_glass.dart';
import '../../../design/components/scan_panel.dart';
import '../../../design/tokens/spacing.dart';
import '../../../l10n/app_localizations.dart';
import '../../review/models/review_models.dart';
import '../../review/state/review_controller.dart';
import '../scan/scan_controller.dart';
import '../widgets/spine_overlay.dart';

/// Lightweight isolate worker returning only image dimensions instead of
/// marshalling a 48 MB decoded pixel buffer back to the UI isolate.
({double width, double height})? _decodeImageSizeTask(Uint8List bytes) {
  final raw = img.decodeImage(bytes);
  if (raw == null) return null;
  final baked = img.bakeOrientation(raw);
  return (width: baked.width.toDouble(), height: baked.height.toDouble());
}

/// The captured shelf with its spines outlined as they are found, and the scan
/// panel in front of it.
///
/// Runs OCR across 4 rotations, clusters spines, sends ONLY OCR text in a
/// single batch to `POST /v1/match`, and gracefully falls back offline.
class ProcessingScreen extends ConsumerStatefulWidget {
  const ProcessingScreen({super.key, required this.imagePath});

  final String imagePath;

  @override
  ConsumerState<ProcessingScreen> createState() => _ProcessingScreenState();
}

class _ProcessingScreenState extends ConsumerState<ProcessingScreen> {
  final ScanController _scanController = ScanController();

  double _progress = 0;
  List<SpineCandidate> _detectedCandidates = const [];
  ReviewBatch? _batch;
  bool _isOffline = false;
  bool _isSaving = false;
  Object? _error;
  Size? _imageSize;
  bool _started = false;

  @override
  void initState() {
    super.initState();
    _loadImageSize();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_started) {
      _started = true;
      _startScan();
    }
  }

  Future<void> _loadImageSize() async {
    final file = File(widget.imagePath);
    if (!file.existsSync()) return;
    final bytes = await file.readAsBytes();
    final dims = await compute(_decodeImageSizeTask, bytes);
    if (dims != null && mounted) {
      setState(() {
        _imageSize = Size(dims.width, dims.height);
      });
    }
  }

  Future<void> _startScan() async {
    try {
      final result = await _scanController.runScan(
        imagePath: widget.imagePath,
        onProgress: (progress, {detectedSoFar}) {
          if (!mounted) return;
          setState(() {
            _progress = (progress * 0.82).clamp(0.0, 0.82);
            if (detectedSoFar != null) {
              _detectedCandidates = detectedSoFar;
            }
          });
        },
      );

      if (!mounted) return;
      Map<String, MatchSpineResponse>? serverMatches;
      var offline = false;

      if (result.candidates.isNotEmpty) {
        setState(() {
          _progress = 0.88;
          _detectedCandidates = result.candidates;
        });

        final locale =
            ref.read(localeControllerProvider) ?? Localizations.maybeLocaleOf(context);
        final langHint = languageHintForLocale(locale);
        final payload = <MatchSpineInput>[
          for (final cand in result.candidates)
            if (cand.rawTextForward.trim().isNotEmpty ||
                cand.rawTextReverse.trim().isNotEmpty)
              MatchSpineInput(
                id: cand.id,
                forward: cand.rawTextForward.trim(),
                reverse: cand.rawTextReverse.trim(),
                languageHint: langHint,
              ),
        ];

        if (payload.isNotEmpty) {
          try {
            final responses =
                await ref.read(matchApiClientProvider).matchSpines(payload);
            serverMatches = {
              for (final res in responses) res.id: res,
            };
          } catch (_) {
            // Local-first invariant: offline or unreachable matchd degrades to
            // local review instead of blocking the user's capture.
            offline = true;
          }
        }
      }

      if (mounted) {
        setState(() {
          _progress = 1.0;
          _isOffline = offline;
          _detectedCandidates = result.candidates;
          _batch = _createReviewBatch(result, serverMatches);
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _error = e;
        });
      }
    }
  }

  @override
  void dispose() {
    _scanController.dispose();
    super.dispose();
  }

  ReviewBatch _createReviewBatch(
    ScanResult result,
    Map<String, MatchSpineResponse>? serverMatches,
  ) {
    final l10n = AppLocalizations.of(context);
    final unknownAuthor = l10n?.unknownAuthor ?? 'Bilinmeyen Yazar';
    final scanId = 'scan_${DateTime.now().millisecondsSinceEpoch}';
    final items = <ReviewItem>[];

    for (final candidate in result.candidates) {
      final cropPath = result.cropPaths[candidate.id] ?? '';
      final spineColor = result.dominantColors[candidate.id] ?? '#12100E';
      final rawText = candidate.rawTextForward.trim();
      final serverMatch = serverMatches?[candidate.id];

      if (serverMatch != null) {
        final candidates = serverMatch.hits
            .map((h) => h.toReviewCandidateBook(unknownAuthor: unknownAuthor))
            .toList();
        final topScore = candidates.isNotEmpty ? candidates.first.score : 0.1;

        items.add(
          ReviewItem(
            id: candidate.id,
            cropPath: cropPath,
            spineColor: spineColor,
            rawText: rawText,
            confidence: serverMatch.confidence,
            confidenceScore: topScore,
            selectedBook: serverMatch.confidence == MatchConfidence.matched &&
                    candidates.isNotEmpty
                ? candidates.first
                : null,
            alternatives: serverMatch.confidence == MatchConfidence.matched
                ? candidates.skip(1).toList()
                : candidates,
          ),
        );
        continue;
      }

      // Offline fallback when matchd could not be reached.
      final lines = rawText
          .split('\n')
          .map((l) => l.trim())
          .where((l) => l.isNotEmpty)
          .toList();

      if (lines.isEmpty) {
        items.add(
          ReviewItem(
            id: candidate.id,
            cropPath: cropPath,
            spineColor: spineColor,
            rawText: '',
            confidence: MatchConfidence.unknown,
            confidenceScore: 0.1,
          ),
        );
      } else {
        final title = lines.first;
        final author = lines.length > 1 ? lines[1] : unknownAuthor;
        double avgConfidence = 0.65;
        final confs = candidate.elements
            .map((e) => e.confidence)
            .whereType<double>()
            .toList();
        if (confs.isNotEmpty) {
          avgConfidence = confs.reduce((a, b) => a + b) / confs.length;
        }
        final confidenceScore = (avgConfidence * 0.75).clamp(0.0, 0.79);

        final book = ReviewCandidateBook(
          id: stableSyntheticCatalogId('offline:$title:$author'),
          title: title,
          author: author,
          score: confidenceScore,
        );

        items.add(
          ReviewItem(
            id: candidate.id,
            cropPath: cropPath,
            spineColor: spineColor,
            rawText: rawText,
            confidence: MatchConfidence.review,
            confidenceScore: confidenceScore,
            alternatives: [book],
          ),
        );
      }
    }

    return ReviewBatch(
      scanId: scanId,
      sourceImagePath: widget.imagePath,
      items: items,
    );
  }

  /// Adds the books straight away when every spine was recognised, otherwise
  /// lets the reader settle the open ones first.
  Future<void> _continue(ReviewBatch batch) async {
    if (batch.totalIssuesCount > 0) {
      context.pushReplacement(Routes.reviewResults, extra: batch);
      return;
    }
    final l10n = AppLocalizations.of(context)!;
    final messenger = ScaffoldMessenger.of(context);
    setState(() => _isSaving = true);
    try {
      final count = await ReviewStateNotifier(batch)
          .saveMatchedToLibrary(ref.read(appDatabaseProvider));
      messenger.showSnackBar(
        SnackBar(content: Text(l10n.booksAddedSnackbar(count))),
      );
      if (mounted) context.go(Routes.home);
    } catch (e) {
      messenger.showSnackBar(
        SnackBar(content: Text(l10n.saveErrorSnackbar('$e'))),
      );
      if (mounted) setState(() => _isSaving = false);
    }
  }

  void _rescan() {
    final router = GoRouter.of(context);
    router.go(Routes.home);
    router.push(Routes.capture);
  }

  @override
  Widget build(BuildContext context) {
    final padding = MediaQuery.paddingOf(context);
    return Scaffold(
      backgroundColor: Colors.black,
      body: Column(
        children: [
          Expanded(
            child: Stack(
              fit: StackFit.expand,
              children: [
                _buildPhoto(),
                Positioned(
                  top: padding.top + SpineSpacing.sm,
                  left: SpineSpacing.base,
                  child: LiquidGlassIconButton(
                    clearOverMedia: true,
                    icon: Icons.close_rounded,
                    tooltip: AppLocalizations.of(context)!.close,
                    onPressed: () => Navigator.of(context).maybePop(),
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: EdgeInsets.fromLTRB(
              SpineSpacing.base,
              SpineSpacing.md,
              SpineSpacing.base,
              math.max(padding.bottom, SpineSpacing.base),
            ),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 520),
              child: _buildPanel(AppLocalizations.of(context)!),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPhoto() {
    final size = _imageSize;
    final photo = Hero(
      tag: 'capturedFrame_${widget.imagePath}',
      child: Image.file(
        File(widget.imagePath),
        fit: size == null ? BoxFit.contain : BoxFit.fill,
        // A full-resolution capture would hold over 100 MB of pixels.
        cacheWidth: 1600,
        excludeFromSemantics: true,
        errorBuilder: (_, _, _) => const Center(
          child: Icon(Icons.broken_image_outlined, color: Colors.white54),
        ),
      ),
    );
    if (size == null) return photo;
    return InteractiveViewer(
      maxScale: 5,
      child: Center(
        child: AspectRatio(
          aspectRatio: size.width / size.height,
          child: LayoutBuilder(
            builder: (context, constraints) => Stack(
              fit: StackFit.expand,
              children: [
                photo,
                if (_detectedCandidates.isNotEmpty)
                  SpineOverlay(
                    candidates: _detectedCandidates,
                    originalImageSize: size,
                    viewportSize: constraints.biggest,
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildPanel(AppLocalizations l10n) {
    final batch = _batch;
    final error = _error;
    if (error != null) {
      return ScanPanel(
        books: const [],
        title: l10n.error,
        subtitle: '$error',
        actionLabel: l10n.retry,
        onAction: () {
          setState(() {
            _error = null;
            _progress = 0;
          });
          _startScan();
        },
        rescanLabel: l10n.scanAgain,
        onRescan: _rescan,
      );
    }
    if (batch == null) {
      return ScanPanel(
        books: const [],
        title: _detectedCandidates.isEmpty
            ? l10n.processing
            : l10n.spinesFound(_detectedCandidates.length),
        progress: _progress,
      );
    }
    if (batch.items.isEmpty) {
      return ScanPanel(
        books: const [],
        title: l10n.noSpinesFound,
        subtitle: l10n.noSpinesFoundHint,
        actionLabel: l10n.scanAgain,
        onAction: _rescan,
      );
    }
    final matched = batch.matchedItems;
    final last = matched.lastOrNull;
    final allMatched = batch.totalIssuesCount == 0;
    return ScanPanel(
      books: [for (final item in matched) _artOf(item)],
      title: last?.displayTitle ?? l10n.spinesFound(batch.items.length),
      subtitle: _isOffline ? l10n.offlineResultsHint : last?.displayAuthor,
      actionLabel: allMatched
          ? l10n.addBooksCount(matched.length)
          : l10n.reviewResultsCount(batch.items.length),
      onAction: _isSaving ? null : () => _continue(batch),
      rescanLabel: l10n.scanAgain,
      onRescan: _isSaving ? null : _rescan,
    );
  }

  static BookArt _artOf(ReviewItem item) {
    final url = item.displayCoverUrl;
    return BookArt(
      id: item.id,
      title: item.displayTitle,
      author: item.displayAuthor,
      color: spineColorFromHex(item.spineColor, seed: BookArt.seedFor(item.id)),
      cover: url == null || url.isEmpty ? null : NetworkImage(url),
    );
  }
}
