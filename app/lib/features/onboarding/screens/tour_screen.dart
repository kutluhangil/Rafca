import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/preferences/app_preferences.dart';
import '../../../core/router/app_router.dart';
import '../../../design/components/glass_controls.dart';
import '../../../design/components/liquid_glass.dart';
import '../../../design/components/scan_panel.dart';
import '../../../design/components/shelf_scene.dart';
import '../../../design/tokens/spacing.dart';
import '../../../design/tokens/typography.dart';
import '../../../l10n/app_localizations.dart';
import '../../capture/widgets/shutter_button.dart';
import '../../home/home_screen.dart';
import '../../library/data/demo_library.dart';
import '../../library/data/library_repository.dart';
import '../../library/models/library_models.dart';

enum _Stage { welcome, aim, scanning, library }

/// First-run tour on a sample shelf.
///
/// The reader scans it, opens a book and browses the covers on the app's real
/// screens. Until [onboardingCompletedProvider] turns true those screens read
/// and write [DemoLibraryRepository], never the reader's own library.
class TourScreen extends ConsumerStatefulWidget {
  const TourScreen({super.key});

  @override
  ConsumerState<TourScreen> createState() => _TourScreenState();
}

class _TourScreenState extends ConsumerState<TourScreen> {
  static const _spineInterval = Duration(milliseconds: 260);

  _Stage _stage = _Stage.welcome;
  int _found = 0;
  Timer? _scanTimer;

  /// Screens the reader has opened and come back from.
  final _visited = <String>{};

  @override
  void dispose() {
    _scanTimer?.cancel();
    super.dispose();
  }

  void _scan(int total) {
    HapticFeedback.mediumImpact();
    setState(() {
      _stage = _Stage.scanning;
      _found = 0;
    });
    _scanTimer?.cancel();
    _scanTimer = Timer.periodic(_spineInterval, (timer) {
      setState(() => _found++);
      if (_found >= total) timer.cancel();
    });
  }

  void _addBooks(List<LibraryBook> books) {
    ref.read(demoLibraryProvider).seed(books);
    setState(() => _stage = _Stage.library);
  }

  void _finish({bool scan = false}) {
    final router = GoRouter.of(context);
    ref.read(selectedShelfProvider.notifier).state = null;
    ref.read(onboardingCompletedProvider.notifier).complete();
    router.go(Routes.home);
    if (scan) unawaited(router.push(Routes.capture));
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final padding = MediaQuery.paddingOf(context);

    if (_stage == _Stage.library) {
      return Stack(
        children: [
          HomeScreen(
            onReturned: (route) => setState(() => _visited.add(route)),
            onScan: () => _finish(scan: true),
          ),
          Positioned(
            top: padding.top + SpineSpacing.sm,
            left: SpineSpacing.base,
            right: SpineSpacing.base,
            child: Material(
              type: MaterialType.transparency,
              child: _buildLibraryCoach(l10n),
            ),
          ),
        ],
      );
    }

    final books = demoBooks(l10n);
    return Scaffold(
      body: Stack(
        fit: StackFit.expand,
        children: [
          ShelfScene(
            books: [for (final b in books) b.art],
            highlighted: {for (final b in books.take(_found)) b.id},
          ),
          Positioned(
            left: SpineSpacing.base,
            right: SpineSpacing.base,
            bottom: math.max(padding.bottom, SpineSpacing.base),
            child: Center(
              heightFactor: 1,
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 520),
                child: switch (_stage) {
                  _Stage.welcome => _buildWelcome(l10n),
                  _Stage.aim => ShutterButton(
                      canShoot: true,
                      semanticLabel: l10n.scanShelf,
                      onPressed: () => _scan(books.length),
                    ),
                  _ => _buildScanPanel(l10n, books),
                },
              ),
            ),
          ),
          if (_stage == _Stage.aim)
            Positioned(
              top: padding.top + SpineSpacing.sm,
              left: SpineSpacing.base,
              right: SpineSpacing.base,
              child: _CoachCard(
                title: l10n.tourScanTitle,
                body: l10n.tourScanBody,
                onSkip: _finish,
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildWelcome(AppLocalizations l10n) {
    return LiquidGlassSurface(
      clearOverMedia: true,
      blurSigma: 28,
      borderRadius: BorderRadius.circular(34),
      padding: const EdgeInsets.fromLTRB(24, 24, 24, SpineSpacing.md),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            l10n.tourWelcomeTitle,
            style: SpineTypography.headlineMedium.copyWith(color: Colors.white),
          ),
          const SizedBox(height: SpineSpacing.sm),
          Text(
            l10n.tourWelcomeBody,
            style: SpineTypography.bodyLarge
                .copyWith(color: Colors.white.withValues(alpha: .84)),
          ),
          const SizedBox(height: SpineSpacing.lg),
          GlassPrimaryButton(
            label: l10n.tourStart,
            onPressed: () => setState(() => _stage = _Stage.aim),
          ),
          _SkipButton(label: l10n.onboardingSkip, onPressed: _finish),
        ],
      ),
    );
  }

  Widget _buildScanPanel(AppLocalizations l10n, List<LibraryBook> books) {
    final done = _found >= books.length;
    final last = _found == 0 ? null : books[_found - 1];
    return ScanPanel(
      books: [for (final b in books.take(_found)) b.art],
      title: last?.title ?? l10n.processing,
      subtitle: last?.author,
      progress: done ? null : _found / books.length,
      actionLabel: done ? l10n.addBooksCount(books.length) : null,
      onAction: () => _addBooks(books),
      rescanLabel: l10n.scanAgain,
      onRescan: () => _scan(books.length),
    );
  }

  Widget _buildLibraryCoach(AppLocalizations l10n) {
    if (!_visited.contains(Routes.bookDetail)) {
      return _CoachCard(
        title: l10n.tourOpenTitle,
        body: l10n.tourOpenBody,
        onSkip: _finish,
      );
    }
    if (!_visited.contains(Routes.browse)) {
      return _CoachCard(
        title: l10n.tourBrowseTitle,
        body: l10n.tourBrowseBody,
        onSkip: _finish,
      );
    }
    return _CoachCard(
      title: l10n.tourDoneTitle,
      body: l10n.tourDoneBody,
      skipLabel: l10n.tourLater,
      onSkip: _finish,
      actionLabel: l10n.tourScanMine,
      onAction: () => _finish(scan: true),
    );
  }
}

/// One instruction of the tour, on glass above the screen it talks about.
class _CoachCard extends StatelessWidget {
  const _CoachCard({
    required this.title,
    required this.body,
    required this.onSkip,
    this.skipLabel,
    this.actionLabel,
    this.onAction,
  });

  final String title;
  final String body;
  final VoidCallback onSkip;
  final String? skipLabel;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    final actionLabel = this.actionLabel;
    final skip = _SkipButton(
      label: skipLabel ?? AppLocalizations.of(context)!.onboardingSkip,
      onPressed: onSkip,
    );
    return Center(
      heightFactor: 1,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 520),
        child: LiquidGlassSurface(
          clearOverMedia: true,
          blurSigma: 28,
          borderRadius: BorderRadius.circular(26),
          padding: const EdgeInsets.fromLTRB(18, SpineSpacing.sm, 10, 14),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Semantics(
                      liveRegion: true,
                      header: true,
                      child: Text(
                        title,
                        style: SpineTypography.headlineSmall
                            .copyWith(color: Colors.white),
                      ),
                    ),
                  ),
                  skip,
                ],
              ),
              Padding(
                padding: const EdgeInsets.only(right: SpineSpacing.sm),
                child: Text(
                  body,
                  style: SpineTypography.bodyMedium
                      .copyWith(color: Colors.white.withValues(alpha: .84)),
                ),
              ),
              if (actionLabel != null)
                Padding(
                  padding: const EdgeInsets.only(
                    top: SpineSpacing.md,
                    right: SpineSpacing.sm,
                  ),
                  child: GlassPrimaryButton(
                    label: actionLabel,
                    onPressed: onAction,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SkipButton extends StatelessWidget {
  const _SkipButton({required this.label, required this.onPressed});

  final String label;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return TextButton(
      style: TextButton.styleFrom(
        foregroundColor: Colors.white,
        minimumSize: const Size(44, 44),
      ),
      onPressed: onPressed,
      child: Text(label),
    );
  }
}
