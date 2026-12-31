import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/router/app_router.dart';
import '../../design/components/liquid_glass.dart';
import '../../design/components/shelf_scene.dart';
import '../../design/tokens/colors.dart';
import '../../design/tokens/spacing.dart';
import '../../l10n/app_localizations.dart';
import '../capture/widgets/shutter_button.dart';
import '../library/data/library_repository.dart';
import '../library/models/library_models.dart';
import '../library/screens/library_screen.dart';

/// Home: the reader's shelf behind, the library on a sheet in front of it and
/// the shutter in between.
class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({this.onReturned, this.onScan, super.key});

  /// Called with [Routes.bookDetail] or [Routes.browse] when the reader comes
  /// back from there.
  final ValueChanged<String>? onReturned;

  /// Replaces opening the camera. The tour sets it, because a real scan must
  /// not start while the sample library is on screen.
  final VoidCallback? onScan;

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  static const _collapsed = .24;
  static const _resting = .53;
  static const _expanded = .915;

  final _extent = ValueNotifier<double>(_resting);

  @override
  void dispose() {
    _extent.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final shelfId = ref.watch(selectedShelfProvider);
    final books = ref
            .watch(
              libraryBooksProvider((
                shelfId: shelfId,
                statusFilter: null,
                onLoanFilter: null,
                sortOption: shelfId == null
                    ? BookSortOption.addedAtDesc
                    : BookSortOption.shelfPositionAsc,
                search: '',
              )),
            )
            .value ??
        const <LibraryBook>[];

    return Scaffold(
      resizeToAvoidBottomInset: false,
      body: LayoutBuilder(
        builder: (context, constraints) => Stack(
          fit: StackFit.expand,
          children: [
            ShelfScene(
              books: [
                for (final b in books)
                  // A lent book leaves its gap on the shelf.
                  if (!b.isOnLoan) b.art,
              ],
              onTapBook: (art) async {
                await context.push(
                  '${Routes.bookDetail}?id=${Uri.encodeQueryComponent(art.id)}',
                );
                widget.onReturned?.call(Routes.bookDetail);
              },
            ),
            if (widget.onScan == null)
              Positioned(
                top: MediaQuery.paddingOf(context).top + SpineSpacing.sm,
                right: SpineSpacing.base,
                child: LiquidGlassIconButton(
                  clearOverMedia: true,
                  icon: Icons.settings_outlined,
                  tooltip: l10n.settings,
                  onPressed: () => context.push(Routes.settings),
                ),
              ),
            ValueListenableBuilder(
              valueListenable: _extent,
              builder: (context, extent, child) {
                final visibility = ((_resting + .12 - extent) / .12).clamp(0.0, 1.0);
                return Positioned(
                  left: 0,
                  right: 0,
                  bottom: extent * constraints.maxHeight + 26,
                  child: IgnorePointer(
                    ignoring: visibility < .5,
                    child: Opacity(opacity: visibility, child: child),
                  ),
                );
              },
              child: Center(
                child: ShutterButton(
                  canShoot: true,
                  semanticLabel: l10n.scanShelf,
                  onPressed:
                      widget.onScan ?? () => context.push(Routes.capture),
                ),
              ),
            ),
            NotificationListener<DraggableScrollableNotification>(
              onNotification: (notification) {
                _extent.value = notification.extent;
                return false;
              },
              child: DraggableScrollableSheet(
                initialChildSize: _resting,
                minChildSize: _collapsed,
                maxChildSize: _expanded,
                snap: true,
                snapSizes: const [_resting],
                builder: (context, controller) => _LibrarySheet(
                  child: LibraryScreen(
                    scrollController: controller,
                    onReturned: widget.onReturned,
                    onScan: widget.onScan,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _LibrarySheet extends StatelessWidget {
  const _LibrarySheet({required this.child});

  final Widget child;

  static const _radius = BorderRadius.vertical(top: Radius.circular(38));

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: _radius,
        boxShadow: [
          BoxShadow(
            color: context.spineColors.glassShadow,
            blurRadius: 30,
            offset: const Offset(0, -6),
          ),
        ],
      ),
      child: LiquidGlassSurface(
        borderRadius: _radius,
        blurSigma: 30,
        fill: dark ? const Color(0xD91C1C1E) : const Color(0xDEF6F6FA),
        child: Material(type: MaterialType.transparency, child: child),
      ),
    );
  }
}
