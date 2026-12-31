import 'dart:async';
import 'dart:io';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image/image.dart' as img;
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../../../core/router/app_router.dart';
import '../../../design/adaptive/adaptive_scaffold.dart';
import '../../../design/components/primary_button.dart';
import '../../../design/tokens/colors.dart';
import '../../../design/tokens/spacing.dart';
import '../../../design/tokens/typography.dart';
import '../../../l10n/app_localizations.dart';
import '../preprocessing/preprocessor.dart';
import '../widgets/quad_clipper.dart';

/// Isolate payload for decoding EXIF-baked dimensions without blocking UI.
({double width, double height})? _decodeBakedSizeTask(Uint8List bytes) {
  final raw = img.decodeImage(bytes);
  if (raw == null) return null;
  final baked = img.bakeOrientation(raw);
  return (width: baked.width.toDouble(), height: baked.height.toDouble());
}

/// Isolate payload for EXIF orientation bake + bounded perspective warp + JPEG encode.
Uint8List _warpAndEncodeTask(
  ({
    Uint8List bytes,
    List<(double, double)> normalizedCorners,
  }) args,
) {
  final raw = img.decodeImage(args.bytes);
  if (raw == null) throw StateError('Görüntü çözülemedi');
  final baked = img.bakeOrientation(raw);

  final mappedCorners = [
    for (final (nx, ny) in args.normalizedCorners)
      math.Point<double>(
        (nx * baked.width).clamp(0.0, baked.width.toDouble()),
        (ny * baked.height).clamp(0.0, baked.height.toDouble()),
      ),
  ];

  const preprocessor = CapturePreprocessor();
  final warped = preprocessor.warpPerspective(
    baked,
    mappedCorners,
    maxOutputSide: 4000,
  );
  return Uint8List.fromList(img.encodeJpg(warped, quality: 92));
}

/// Shelf boundary quad selection & perspective warp screen (SPINE_BLUEPRINT.md 7.2).
class CropScreen extends ConsumerStatefulWidget {
  const CropScreen({super.key, required this.imagePath});

  final String imagePath;

  @override
  ConsumerState<CropScreen> createState() => _CropScreenState();
}

class _CropScreenState extends ConsumerState<CropScreen> {
  QuadPoints? _quad;
  Size? _imagePixelSize;
  Size? _quadViewportSize;
  bool _isProcessing = false;
  bool _imageMissing = false;

  @override
  void initState() {
    super.initState();
    _loadImageDimensions();
  }

  Future<void> _loadImageDimensions() async {
    final file = File(widget.imagePath);
    if (!file.existsSync()) {
      if (mounted) setState(() => _imageMissing = true);
      return;
    }

    final bytes = await file.readAsBytes();
    final dims = await compute(_decodeBakedSizeTask, bytes);
    if (!mounted) return;
    if (dims == null) {
      setState(() => _imageMissing = true);
      return;
    }
    setState(() {
      _imagePixelSize = Size(dims.width, dims.height);
    });
  }

  Size _fittedViewportSize(Size maxBounds) {
    final imgSize = _imagePixelSize;
    if (imgSize == null || imgSize.width <= 0 || imgSize.height <= 0) {
      return maxBounds;
    }
    final imgAspect = imgSize.width / imgSize.height;
    final boxAspect = maxBounds.width / maxBounds.height;
    if (imgAspect > boxAspect) {
      return Size(maxBounds.width, maxBounds.width / imgAspect);
    }
    return Size(maxBounds.height * imgAspect, maxBounds.height);
  }

  Future<void> _confirmCrop(Size viewportSize) async {
    if (_quad == null || _imagePixelSize == null) return;
    setState(() => _isProcessing = true);

    try {
      final file = File(widget.imagePath);
      if (!file.existsSync()) throw StateError('Görüntü dosyası bulunamadı');
      final bytes = await file.readAsBytes();

      final normalizedCorners = <(double, double)>[
        (_quad!.topLeft.dx / viewportSize.width, _quad!.topLeft.dy / viewportSize.height),
        (_quad!.topRight.dx / viewportSize.width, _quad!.topRight.dy / viewportSize.height),
        (_quad!.bottomRight.dx / viewportSize.width, _quad!.bottomRight.dy / viewportSize.height),
        (_quad!.bottomLeft.dx / viewportSize.width, _quad!.bottomLeft.dy / viewportSize.height),
      ];

      final encodedJpg = await compute(_warpAndEncodeTask, (
        bytes: bytes,
        normalizedCorners: normalizedCorners,
      ));

      // Persist warped shelf photo in ApplicationDocumentsDirectory/spine/captures
      // so OS temp-cache purging cannot wipe saved "Proof of Capture" scans.
      final appDir = await getApplicationDocumentsDirectory();
      final capturesDir = Directory(p.join(appDir.path, 'spine', 'captures'));
      if (!capturesDir.existsSync()) {
        capturesDir.createSync(recursive: true);
      }
      final warpedPath = p.join(
        capturesDir.path,
        'shelf_${DateTime.now().microsecondsSinceEpoch}.jpg',
      );
      await File(warpedPath).writeAsBytes(encodedJpg);

      if (!mounted) return;

      // Navigate to processing screen
      unawaited(
        context.push(
          '${Routes.captureProcessing}?imagePath=${Uri.encodeComponent(warpedPath)}',
        ),
      );
    } catch (e) {
      if (mounted) {
        final l10n = AppLocalizations.of(context);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              l10n?.cropError(e.toString()) ?? 'Kırpma hatası: $e',
            ),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isProcessing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final semantic = context.spineColors;
    final l10n = AppLocalizations.of(context);

    return AdaptiveScaffold(
      title: l10n?.adjustCrop ?? 'Rafı Sınırla',
      largeTitle: false,
      scrollable: false,
      leading: IconButton(
        icon: const Icon(Icons.arrow_back),
        tooltip: MaterialLocalizations.of(context).backButtonTooltip,
        onPressed: () => Navigator.of(context).maybePop(),
      ),
      body: _imageMissing
          ? Center(
              child: Padding(
                padding: const EdgeInsets.all(SpineSpacing.xl),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      l10n?.spinePhotoNotFound ?? 'Fotoğraf bulunamadı.',
                      style: SpineTypography.bodyLarge,
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: SpineSpacing.lg),
                    PrimaryButton(
                      label: l10n?.retry ?? 'Yeniden Çek',
                      expand: false,
                      onPressed: () => Navigator.of(context).maybePop(),
                    ),
                  ],
                ),
              ),
            )
          : LayoutBuilder(
              builder: (context, constraints) {
                final maxHeight =
                    (constraints.maxHeight - 136).clamp(180.0, double.infinity);
                final viewportSize = _fittedViewportSize(
                  Size(constraints.maxWidth, maxHeight),
                );

                // Reset default quad whenever fitted viewport size becomes known
                // or changes (e.g. after EXIF-baked dimensions load or rotate).
                if (_quad == null || _quadViewportSize != viewportSize) {
                  _quadViewportSize = viewportSize;
                  _quad = QuadPoints(
                    topLeft: Offset(
                      viewportSize.width * 0.08,
                      viewportSize.height * 0.12,
                    ),
                    topRight: Offset(
                      viewportSize.width * 0.92,
                      viewportSize.height * 0.12,
                    ),
                    bottomRight: Offset(
                      viewportSize.width * 0.92,
                      viewportSize.height * 0.88,
                    ),
                    bottomLeft: Offset(
                      viewportSize.width * 0.08,
                      viewportSize.height * 0.88,
                    ),
                  );
                }

                return Column(
                  children: [
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: SpineSpacing.sm),
                      child: Text(
                        uppercaseForLocale(
                          l10n?.dragCorners ?? 'Köşeleri sürükleyerek rafı belirleyin',
                          Localizations.maybeLocaleOf(context),
                        ),
                        style: SpineTypography.metadataCaps.copyWith(
                          color: semantic.brass,
                        ),
                        textAlign: TextAlign.center,
                      ),
                    ),
                    Expanded(
                      child: Center(
                        child: SizedBox(
                          width: viewportSize.width,
                          height: viewportSize.height,
                          child: Stack(
                            fit: StackFit.expand,
                            children: [
                              Image.file(
                                File(widget.imagePath),
                                fit: BoxFit.contain,
                                errorBuilder: (_, __, ___) => const Center(
                                  child: Icon(Icons.broken_image_outlined),
                                ),
                              ),
                              QuadEditor(
                                key: ValueKey(
                                  '${viewportSize.width.round()}x${viewportSize.height.round()}',
                                ),
                                size: viewportSize,
                                initialQuad: _quad!,
                                onChanged: (newQuad) {
                                  _quad = newQuad;
                                },
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: SpineSpacing.base),
                    Row(
                      children: [
                        Expanded(
                          child: PrimaryButton(
                            label: l10n?.retry ?? 'Yeniden Çek',
                            variant: SpineButtonVariant.secondary,
                            onPressed: _isProcessing ? null : () => context.pop(),
                          ),
                        ),
                        const SizedBox(width: SpineSpacing.base),
                        Expanded(
                          child: PrimaryButton(
                            label: _isProcessing
                                ? (l10n?.processing ?? 'İşleniyor...')
                                : (l10n?.scanButton ?? 'Kırp ve Tara'),
                            variant: SpineButtonVariant.primary,
                            onPressed: (_isProcessing || _imagePixelSize == null)
                                ? null
                                : () => _confirmCrop(viewportSize),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: SpineSpacing.base),
                  ],
                );
              },
            ),
    );
  }
}
