import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image/image.dart' as img;
import 'package:spine_clustering/spine_clustering.dart';

import '../../../core/api/match_api_client.dart';
import '../../../core/database/tables.dart';
import '../../../core/localization/locale_controller.dart';
import '../../../core/router/app_router.dart';
import '../../../design/adaptive/adaptive_scaffold.dart';
import '../../../design/components/primary_button.dart';
import '../../../design/tokens/colors.dart';
import '../../../design/tokens/spacing.dart';
import '../../../design/tokens/typography.dart';
import '../../../l10n/app_localizations.dart';
import '../../review/models/review_models.dart';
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

/// Processing / Scanning screen per SPINE_BLUEPRINT.md 4.7, 7.4 and FAZ 6.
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

  double _progress = 0.0;
  final List<String> _logs = <String>[];
  List<SpineCandidate> _detectedCandidates = const [];
  ScanResult? _scanResult;
  Map<String, MatchSpineResponse>? _matchResponses;
  bool _isDone = false;
  String? _errorMessage;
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
      final l10n = AppLocalizations.of(context);
      _logs.add(l10n?.scanStartedLog ?? 'TARAMA BAŞLATILIYOR...');
      _startScan();
    }
  }

  void _appendLog(String line) {
    _logs.add(line);
    if (_logs.length > 5) {
      _logs.removeRange(0, _logs.length - 5);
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
        onProgress: (progress, log, {detectedSoFar}) {
          if (!mounted) return;
          setState(() {
            _progress = (progress * 0.82).clamp(0.0, 0.82);
            _appendLog(log);
            if (detectedSoFar != null) {
              _detectedCandidates = detectedSoFar;
            }
          });
        },
      );

      if (!mounted) return;
      final l10n = AppLocalizations.of(context);
      Map<String, MatchSpineResponse>? serverMatches;

      if (result.candidates.isNotEmpty) {
        setState(() {
          _progress = 0.88;
          _detectedCandidates = result.candidates;
          _appendLog(
            l10n?.matchingServerLog ?? 'KATALOG SERVİSİYLE EŞLEŞTİRİLİYOR...',
          );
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
            if (mounted) {
              setState(() {
                _appendLog(
                  l10n?.offlineFallbackLog ??
                      'ÇEVRİMDIŞI MOD: YEREL OCR ÇIKTISI KULLANILIYOR.',
                );
              });
            }
          }
        }
      }

      if (mounted) {
        setState(() {
          _progress = 1.0;
          _isDone = true;
          _scanResult = result;
          _matchResponses = serverMatches;
          _detectedCandidates = result.candidates;
          _appendLog(l10n?.scanCompleteLog ?? 'İŞLEM TAMAMLANDI.');
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _errorMessage = e.toString();
        });
      }
    }
  }

  @override
  void dispose() {
    _scanController.dispose();
    super.dispose();
  }

  ReviewBatch _createReviewBatch(ScanResult result) {
    final l10n = AppLocalizations.of(context);
    final unknownAuthor = l10n?.unknownAuthor ?? 'Bilinmeyen Yazar';
    final scanId = 'scan_${DateTime.now().millisecondsSinceEpoch}';
    final items = <ReviewItem>[];

    for (final candidate in result.candidates) {
      final cropPath = result.cropPaths[candidate.id] ?? '';
      final spineColor = result.dominantColors[candidate.id] ?? '#12100E';
      final rawText = candidate.rawTextForward.trim();
      final serverMatch = _matchResponses?[candidate.id];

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

  @override
  Widget build(BuildContext context) {
    final semantic = context.spineColors;
    final scheme = Theme.of(context).colorScheme;
    final l10n = AppLocalizations.of(context);

    return AdaptiveScaffold(
      title: l10n?.processingTitle ?? 'İşleniyor',
      largeTitle: false,
      scrollable: false,
      leading: IconButton(
        icon: const Icon(Icons.close),
        tooltip: l10n?.close ?? 'Kapat',
        onPressed: () => Navigator.of(context).maybePop(),
      ),
      body: LayoutBuilder(
        builder: (context, constraints) {
          final locale = Localizations.maybeLocaleOf(context);
          final previewHeight =
              (constraints.maxHeight * 0.40).clamp(160.0, 320.0);

          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                child: SingleChildScrollView(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const SizedBox(height: SpineSpacing.sm),

                      // 1. Hero Image Frame with Aspect-Accurate Animated Spine Overlays
                      SizedBox(
                        height: previewHeight,
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(SpineRadius.card),
                          child: ColoredBox(
                            color: scheme.surfaceContainerLowest,
                            child: Center(
                              child: _imageSize != null
                                  ? FittedBox(
                                      fit: BoxFit.contain,
                                      child: SizedBox(
                                        width: _imageSize!.width,
                                        height: _imageSize!.height,
                                        child: Stack(
                                          fit: StackFit.expand,
                                          children: [
                                            Hero(
                                              tag:
                                                  'capturedFrame_${widget.imagePath}',
                                              child: Image.file(
                                                File(widget.imagePath),
                                                fit: BoxFit.fill,
                                                errorBuilder: (_, __, ___) =>
                                                    const Center(
                                                  child: Icon(
                                                    Icons.broken_image_outlined,
                                                  ),
                                                ),
                                              ),
                                            ),
                                            if (_detectedCandidates.isNotEmpty)
                                              SpineOverlay(
                                                candidates: _detectedCandidates,
                                                originalImageSize: _imageSize!,
                                                viewportSize: _imageSize!,
                                              ),
                                          ],
                                        ),
                                      ),
                                    )
                                  : Hero(
                                      tag: 'capturedFrame_${widget.imagePath}',
                                      child: Image.file(
                                        File(widget.imagePath),
                                        fit: BoxFit.contain,
                                        errorBuilder: (_, __, ___) =>
                                            const Center(
                                          child:
                                              Icon(Icons.broken_image_outlined),
                                        ),
                                      ),
                                    ),
                            ),
                          ),
                        ),
                      ),

                      const SizedBox(height: SpineSpacing.lg),

                      // 2. Progress Percentage & Bar
                      Semantics(
                        liveRegion: true,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Expanded(
                                  child: Text(
                                    uppercaseForLocale(
                                      _isDone
                                          ? (l10n?.processingComplete ??
                                              'Analiz Tamamlandı')
                                          : (l10n?.processing ??
                                              'Tarama Devam Ediyor'),
                                      locale,
                                    ),
                                    style: SpineTypography.metadataCaps.copyWith(
                                      color: semantic.brass,
                                    ),
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                                const SizedBox(width: SpineSpacing.sm),
                                Text(
                                  '% ${(_progress * 100).round()}',
                                  style: SpineTypography.metadataCaps.copyWith(
                                    color: semantic.brass,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: SpineSpacing.xs),
                            ClipRRect(
                              borderRadius:
                                  BorderRadius.circular(SpineRadius.chip),
                              child: LinearProgressIndicator(
                                value: _progress,
                                backgroundColor: scheme.surfaceContainerHighest,
                                valueColor:
                                    AlwaysStoppedAnimation<Color>(semantic.brass),
                                minHeight: 6,
                              ),
                            ),
                          ],
                        ),
                      ),

                      const SizedBox(height: SpineSpacing.lg),

                      // 3. Monospace Archival Log Terminal
                      Container(
                        padding: const EdgeInsets.all(SpineSpacing.base),
                        decoration: BoxDecoration(
                          color: scheme.surfaceContainerLowest,
                          borderRadius: BorderRadius.circular(SpineRadius.card),
                          border: Border.all(
                            color: semantic.hairline,
                            width: SpineBorders.hairline,
                          ),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              l10n?.archivalLogTitle ??
                                  'İŞLEM GÜNLÜĞÜ / ARCHIVAL LOG',
                              style: SpineTypography.metadataCaps.copyWith(
                                color: scheme.onSurfaceVariant,
                              ),
                            ),
                            const Divider(height: SpineSpacing.base),
                            if (_errorMessage != null)
                              Text(
                                '${uppercaseForLocale(l10n?.error ?? 'Hata', locale)}: $_errorMessage',
                                style: SpineTypography.metadataCaps.copyWith(
                                  color: semantic.unknown,
                                ),
                              )
                            else
                              for (final line in _logs)
                                Padding(
                                  padding: const EdgeInsets.only(
                                    bottom: SpineSpacing.xs,
                                  ),
                                  child: Row(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        '> ',
                                        style: SpineTypography.metadataCaps
                                            .copyWith(color: semantic.brass),
                                      ),
                                      Expanded(
                                        child: Text(
                                          line,
                                          style: SpineTypography.metadataCaps
                                              .copyWith(
                                            color: scheme.onSurface,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                          ],
                        ),
                      ),
                      const SizedBox(height: SpineSpacing.lg),
                    ],
                  ),
                ),
              ),

              // 4. Bottom action
              if (_isDone) ...[
                Text(
                  uppercaseForLocale(
                    l10n?.bookCount(_detectedCandidates.length) ??
                        '${_detectedCandidates.length} kitap sırtı bulundu',
                    locale,
                  ),
                  style: SpineTypography.headlineSmall,
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: SpineSpacing.md),
                PrimaryButton(
                  label: l10n?.scanResultsTitle ?? 'Sonuçları Görüntüle',
                  variant: SpineButtonVariant.primary,
                  onPressed: () {
                    if (_scanResult != null) {
                      final batch = _createReviewBatch(_scanResult!);
                      context.pushReplacement(Routes.reviewResults, extra: batch);
                    } else {
                      Navigator.of(context).maybePop();
                    }
                  },
                ),
              ] else if (_errorMessage != null) ...[
                PrimaryButton(
                  label: l10n?.retry ?? 'Yeniden Dene',
                  variant: SpineButtonVariant.secondary,
                  onPressed: () {
                    setState(() {
                      _errorMessage = null;
                      _progress = 0.0;
                    });
                    _startScan();
                  },
                ),
              ],
              const SizedBox(height: SpineSpacing.base),
            ],
          );
        },
      ),
    );
  }
}
