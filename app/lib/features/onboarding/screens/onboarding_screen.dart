import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/preferences/app_preferences.dart';
import '../../../core/router/app_router.dart';
import '../../../design/components/primary_button.dart';
import '../../../design/components/shelf_strip.dart';
import '../../../design/motion/motion.dart';
import '../../../design/tokens/colors.dart';
import '../../../design/tokens/spacing.dart';
import '../../../design/tokens/typography.dart';
import '../../../l10n/app_localizations.dart';

/// Three-screen first-run onboarding flow following the Nocturnal Archivist
/// visual language (`stitch_spine_book_scanner_app/onboarding_*`).
class OnboardingScreen extends ConsumerStatefulWidget {
  const OnboardingScreen({
    super.key,
    this.onCompleted,
  });

  /// Optional callback invoked after completion; defaults to navigating home.
  final VoidCallback? onCompleted;

  @override
  ConsumerState<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends ConsumerState<OnboardingScreen> {
  late final PageController _pageController;
  int _currentPage = 0;

  static const _pageCount = 3;

  @override
  void initState() {
    super.initState();
    _pageController = PageController();
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  void _finishOnboarding() {
    ref.read(onboardingCompletedProvider.notifier).complete();
    final onCompleted = widget.onCompleted;
    if (onCompleted != null) {
      onCompleted();
      return;
    }
    if (mounted) {
      context.go(Routes.home);
    }
  }

  void _nextPage() {
    if (_currentPage >= _pageCount - 1) {
      _finishOnboarding();
      return;
    }
    final duration = context.motion(SpineMotion.resultRow);
    if (context.motion.reduceMotion) {
      _pageController.jumpToPage(_currentPage + 1);
    } else {
      _pageController.nextPage(
        duration: duration,
        curve: context.motion.curve(SpineMotion.enter),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final semantic = context.spineColors;
    final isLight = theme.brightness == Brightness.light;
    final isLastPage = _currentPage == _pageCount - 1;

    return Scaffold(
      backgroundColor: isLight ? Colors.white : scheme.surface,
      body: SafeArea(
        child: Column(
          children: [
            // Top bar: minimalist wordmark + Apple Skip action
            Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: SpineSpacing.lg,
                vertical: SpineSpacing.sm,
              ),
              child: Row(
                children: [
                  Text(
                    l10n?.appName ?? 'Rafça',
                    style: SpineTypography.headlineSmall.copyWith(
                      color: scheme.onSurface,
                      fontWeight: FontWeight.w700,
                      letterSpacing: -0.4,
                    ),
                  ),
                  const Spacer(),
                  if (!isLastPage)
                    TextButton(
                      onPressed: _finishOnboarding,
                      child: Text(
                        l10n?.onboardingSkip ?? 'Atla',
                        style: SpineTypography.bodyMedium.copyWith(
                          color: semantic.brass,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    )
                  else
                    const SizedBox(height: 48),
                ],
              ),
            ),

            // Slides
            Expanded(
              child: PageView(
                controller: _pageController,
                onPageChanged: (page) => setState(() => _currentPage = page),
                children: [
                  _OnboardingSlide(
                    artwork: _WelcomeArtwork(semantic: semantic),
                    title: l10n?.onboardingWelcomeTitle ??
                        'Kütüphaneniz, dijitalleşti.',
                    body: l10n?.onboardingWelcomeBody ??
                        'Fiziksel raflarınızı tek bir fotoğrafla aranabilir bir arşive dönüştürün.',
                  ),
                  _OnboardingSlide(
                    artwork: _ScanArtwork(
                      semantic: semantic,
                      badgeText: l10n?.onboardingScanBadge ??
                          'CİHAZDA OCR · GÖRÜNTÜ YÜKLENMEZ',
                    ),
                    title: l10n?.onboardingScanTitle ??
                        'Her sırtı anında tanıyın.',
                    body: l10n?.onboardingScanBody ??
                        'Cihaz içi OCR başlıkları doğrudan raf fotoğrafından okur — ham görüntüler telefonunuzdan asla çıkmaz.',
                  ),
                  _OnboardingSlide(
                    artwork: _CollectionArtwork(
                      semantic: semantic,
                      readLabel: l10n?.readCountLabel ?? 'OKUNDU',
                      loanLabel: l10n?.onLoanStatLabel ?? 'ÖDÜNÇTE',
                    ),
                    title: l10n?.onboardingCollectionTitle ??
                        'Rafına veya rengine göre düzenleyin.',
                    body: l10n?.onboardingCollectionBody ??
                        'Okuma durumunu, fiziksel raf sırasını ve ödünç verdiğiniz kitapları takip edin; arşivinizi dilediğinizde dışa aktarın.',
                  ),
                ],
              ),
            ),

            // Bottom pagination & primary CTA
            Padding(
              padding: const EdgeInsets.fromLTRB(
                SpineSpacing.lg,
                SpineSpacing.sm,
                SpineSpacing.lg,
                SpineSpacing.lg,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Semantics(
                    label: '${_currentPage + 1} / $_pageCount',
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        for (var i = 0; i < _pageCount; i++)
                          AnimatedContainer(
                            duration: context.motion(SpineMotion.stateChange),
                            margin: const EdgeInsets.symmetric(horizontal: 4),
                            height: 6,
                            width: i == _currentPage ? 26 : 6,
                            decoration: BoxDecoration(
                              color: i == _currentPage
                                  ? semantic.brass
                                  : semantic.hairline,
                              borderRadius: BorderRadius.circular(3),
                            ),
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(height: SpineSpacing.lg),
                  PrimaryButton(
                    label: isLastPage
                        ? (l10n?.onboardingGetStarted ?? 'Başla')
                        : (l10n?.onboardingNext ?? 'Devam Et'),
                    onPressed: _nextPage,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _OnboardingSlide extends StatelessWidget {
  const _OnboardingSlide({
    required this.artwork,
    required this.title,
    required this.body,
  });

  final Widget artwork;
  final String title;
  final String body;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return LayoutBuilder(
      builder: (context, constraints) {
        return SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: SpineSpacing.lg),
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: constraints.maxHeight),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const SizedBox(height: SpineSpacing.md),
                ExcludeSemantics(child: artwork),
                const SizedBox(height: SpineSpacing.xl),
                Text(
                  title,
                  textAlign: TextAlign.center,
                  style: SpineTypography.headlineMedium.copyWith(
                    color: theme.colorScheme.onSurface,
                  ),
                ),
                const SizedBox(height: SpineSpacing.md),
                ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 340),
                  child: Text(
                    body,
                    textAlign: TextAlign.center,
                    style: SpineTypography.bodyLarge.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                      height: 1.5,
                    ),
                  ),
                ),
                const SizedBox(height: SpineSpacing.md),
              ],
            ),
          ),
        );
      },
    );
  }
}

const _demoShelfBars = <ShelfStripBar>[
  ShelfStripBar(color: Color(0xFF7B3F2E), width: 1.2, height: 0.92),
  ShelfStripBar(color: Color(0xFF2F4858), width: 0.8, height: 0.78),
  ShelfStripBar(color: Color(0xFFC8A96B), width: 1.4, height: 0.96),
  ShelfStripBar(color: Color(0xFF3E5641), width: 0.9, height: 0.82),
  ShelfStripBar(color: Color(0xFF5A3E4F), width: 1.1, height: 0.88),
  ShelfStripBar(color: Color(0xFF8C6239), width: 0.7, height: 0.72),
  ShelfStripBar(color: Color(0xFF283845), width: 1.3, height: 0.94),
  ShelfStripBar(color: Color(0xFF9E4734), width: 0.9, height: 0.84),
  ShelfStripBar(color: Color(0xFF4A6670), width: 1.0, height: 0.90),
];

class _WelcomeArtwork extends StatelessWidget {
  const _WelcomeArtwork({required this.semantic});

  final SpineSemanticColors semantic;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isLight = theme.brightness == Brightness.light;
    return Container(
      width: double.infinity,
      constraints: const BoxConstraints(maxWidth: 340),
      padding: const EdgeInsets.all(SpineSpacing.lg),
      decoration: BoxDecoration(
        color: isLight
            ? const Color(0xFFF5F5F7)
            : theme.colorScheme.surfaceContainerLow,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(
          color: semantic.hairline.withValues(alpha: 0.6),
          width: SpineBorders.hairline,
        ),
        boxShadow: isLight
            ? const [
                BoxShadow(
                  color: Color(0x0F000000),
                  blurRadius: 24,
                  offset: Offset(0, 10),
                ),
              ]
            : null,
      ),
      child: Column(
        children: [
          Row(
            children: [
              Icon(Icons.auto_stories_rounded, size: 17, color: semantic.brass),
              const SizedBox(width: SpineSpacing.xs),
              Text(
                'RAF ŞERİDİ',
                style: SpineTypography.metadataCaps.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                  fontSize: 11,
                ),
              ),
              const Spacer(),
              Text(
                '9 KİTAP',
                style: SpineTypography.labelMono.copyWith(
                  color: semantic.brass,
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
          const SizedBox(height: SpineSpacing.lg),
          const ClipRRect(
            borderRadius: BorderRadius.vertical(top: Radius.circular(6)),
            child: ShelfStrip(
              bars: _demoShelfBars,
              variant: ShelfStripVariant.hero,
            ),
          ),
          Container(
            height: 4,
            decoration: BoxDecoration(
              color: theme.colorScheme.outlineVariant,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
        ],
      ),
    );
  }
}

class _ScanArtwork extends StatelessWidget {
  const _ScanArtwork({
    required this.semantic,
    required this.badgeText,
  });

  final SpineSemanticColors semantic;
  final String badgeText;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isLight = theme.brightness == Brightness.light;
    return Container(
      width: double.infinity,
      constraints: const BoxConstraints(maxWidth: 340),
      padding: const EdgeInsets.all(SpineSpacing.lg),
      decoration: BoxDecoration(
        color: isLight
            ? const Color(0xFFF5F5F7)
            : theme.colorScheme.surfaceContainerLow,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(
          color: semantic.hairline.withValues(alpha: 0.6),
          width: SpineBorders.hairline,
        ),
        boxShadow: isLight
            ? const [
                BoxShadow(
                  color: Color(0x0F000000),
                  blurRadius: 24,
                  offset: Offset(0, 10),
                ),
              ]
            : null,
      ),
      child: Column(
        children: [
          SizedBox(
            height: 112,
            child: Stack(
              alignment: Alignment.center,
              children: [
                const Padding(
                  padding: EdgeInsets.symmetric(horizontal: SpineSpacing.md),
                  child: ShelfStrip(
                    bars: _demoShelfBars,
                    variant: ShelfStripVariant.hero,
                  ),
                ),
                Positioned.fill(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      border: Border.all(
                        color: semantic.brass.withValues(alpha: 0.7),
                        width: 1.5,
                      ),
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),
                Positioned(
                  left: 6,
                  right: 6,
                  top: 54,
                  child: Container(
                    height: 2,
                    decoration: BoxDecoration(
                      color: semantic.brass,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: SpineSpacing.md),
          Container(
            padding: const EdgeInsets.symmetric(
              horizontal: SpineSpacing.md,
              vertical: 6,
            ),
            decoration: BoxDecoration(
              color: semantic.brass.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.lock_outline_rounded, size: 14, color: semantic.brass),
                const SizedBox(width: SpineSpacing.xs),
                Flexible(
                  child: Text(
                    badgeText,
                    style: SpineTypography.metadataCaps.copyWith(
                      color: semantic.brass,
                      fontSize: 10.5,
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _CollectionArtwork extends StatelessWidget {
  const _CollectionArtwork({
    required this.semantic,
    required this.readLabel,
    required this.loanLabel,
  });

  final SpineSemanticColors semantic;
  final String readLabel;
  final String loanLabel;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isLight = theme.brightness == Brightness.light;
    return Container(
      width: double.infinity,
      constraints: const BoxConstraints(maxWidth: 340),
      padding: const EdgeInsets.all(SpineSpacing.lg),
      decoration: BoxDecoration(
        color: isLight
            ? const Color(0xFFF5F5F7)
            : theme.colorScheme.surfaceContainerLow,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(
          color: semantic.hairline.withValues(alpha: 0.6),
          width: SpineBorders.hairline,
        ),
        boxShadow: isLight
            ? const [
                BoxShadow(
                  color: Color(0x0F000000),
                  blurRadius: 24,
                  offset: Offset(0, 10),
                ),
              ]
            : null,
      ),
      child: Column(
        children: [
          const ShelfStrip(
            bars: _demoShelfBars,
            variant: ShelfStripVariant.compact,
          ),
          const SizedBox(height: SpineSpacing.md),
          Row(
            children: [
              Expanded(
                child: _MiniTagCard(
                  icon: Icons.check_circle_rounded,
                  color: semantic.matched,
                  label: readLabel,
                ),
              ),
              const SizedBox(width: SpineSpacing.sm),
              Expanded(
                child: _MiniTagCard(
                  icon: Icons.swap_horiz_rounded,
                  color: semantic.review,
                  label: loanLabel,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _MiniTagCard extends StatelessWidget {
  const _MiniTagCard({
    required this.icon,
    required this.color,
    required this.label,
  });

  final IconData icon;
  final Color color;
  final String label;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: SpineSpacing.sm,
        vertical: 10,
      ),
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: theme.colorScheme.outlineVariant.withValues(alpha: 0.6),
          width: SpineBorders.hairline,
        ),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, size: 16, color: color),
          const SizedBox(width: SpineSpacing.xs),
          Flexible(
            child: Text(
              label,
              style: SpineTypography.metadataCaps.copyWith(
                color: theme.colorScheme.onSurface,
                fontSize: 10.5,
              ),
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }
}
