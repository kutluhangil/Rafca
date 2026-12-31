import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/database/tables.dart';
import '../../../core/router/app_router.dart';
import '../../../design/components/book_cover.dart';
import '../../../design/components/liquid_glass.dart';
import '../../../design/components/primary_button.dart';
import '../../../design/tokens/colors.dart';
import '../../../design/tokens/spacing.dart';
import '../../../design/tokens/typography.dart';
import '../../../l10n/app_localizations.dart';
import '../../analytics/screens/archivist_wrapped_screen.dart';
import '../../analytics/services/collection_analytics_service.dart';
import '../../review/models/review_models.dart';
import '../../review/screens/scan_results_screen.dart';
import '../../share/models/share_models.dart';
import '../../share/widgets/share_bottom_sheet.dart';
import '../data/library_repository.dart';
import '../models/library_models.dart';
import '../widgets/pending_reviews_banner.dart';

/// The library as a grid of covers. On the home screen it is the content of
/// the sheet that slides over the shelf, which is why it takes the sheet's
/// [scrollController].
class LibraryScreen extends ConsumerStatefulWidget {
  const LibraryScreen({
    this.scrollController,
    this.onReturned,
    this.onScan,
    super.key,
  });

  final ScrollController? scrollController;

  /// Called with the route the reader comes back from.
  final ValueChanged<String>? onReturned;

  /// Replaces opening the camera, as on the home screen.
  final VoidCallback? onScan;

  @override
  ConsumerState<LibraryScreen> createState() => _LibraryScreenState();
}

enum _MoreAction { share, wrapped, barcode, shelves }

class _LibraryScreenState extends ConsumerState<LibraryScreen> {
  ReadingStatus? _status;
  bool _onLoan = false;
  BookSortOption _sort = BookSortOption.addedAtDesc;
  String _query = '';
  final _searchController = TextEditingController();

  bool get _isFiltered => _status != null || _onLoan || _query.isNotEmpty;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final shelves = ref.watch(libraryShelvesProvider).value ?? const [];
    final selectedId = ref.watch(selectedShelfProvider);
    final shelf = shelves.where((s) => s.id == selectedId).firstOrNull;
    final params = (
      shelfId: shelf?.id,
      statusFilter: _status,
      onLoanFilter: _onLoan ? true : null,
      sortOption: _sort,
      search: _query,
    );
    final booksAsync = ref.watch(libraryBooksProvider(params));
    final books = booksAsync.value ?? const <LibraryBook>[];
    final pendingCount = ref.watch(pendingReviewCountProvider).value ?? 0;
    final isEmpty = booksAsync.hasValue &&
        books.isEmpty &&
        !_isFiltered &&
        shelf == null;

    return CustomScrollView(
      controller: widget.scrollController,
      slivers: [
        SliverToBoxAdapter(
          child: _Header(
            title: shelf?.name ?? l10n.libraryTab,
            count: booksAsync.hasValue ? books.length : null,
            shelves: shelves,
            onSelectShelf: (id) =>
                ref.read(selectedShelfProvider.notifier).state = id,
            onManageShelves: () => context.push(Routes.shelves),
          ),
        ),
        if (pendingCount > 0)
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.only(bottom: SpineSpacing.sm),
              child: PendingReviewsBanner(
                count: pendingCount,
                onTap: () => _openPendingReviews(context),
              ),
            ),
          ),
        if (isEmpty)
          SliverToBoxAdapter(child: _buildEmpty(context, l10n))
        else if (booksAsync.hasError)
          SliverToBoxAdapter(
            child: _buildError(context, l10n, booksAsync.error!, params),
          )
        else ...[
          SliverToBoxAdapter(child: _buildTools(context, l10n, books, shelf)),
          SliverToBoxAdapter(child: _buildFilters(l10n)),
          if (booksAsync.hasValue && books.isEmpty)
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.all(SpineSpacing.xxl),
                child: Text(
                  l10n.noResults,
                  textAlign: TextAlign.center,
                  style: SpineTypography.bodyMedium.copyWith(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                ),
              ),
            )
          else
            SliverPadding(
              padding: const EdgeInsets.symmetric(horizontal: 18),
              sliver: SliverGrid.builder(
                gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
                  maxCrossAxisExtent: 92,
                  childAspectRatio: 2 / 3,
                  crossAxisSpacing: 14,
                  mainAxisSpacing: 18,
                ),
                itemCount: books.length,
                itemBuilder: (context, index) => _CoverTile(
                  key: ValueKey(books[index].id),
                  book: books[index],
                  onTap: () => _openBook(books[index]),
                ),
              ),
            ),
        ],
        SliverPadding(
          padding: EdgeInsets.only(
            bottom: SpineSpacing.xxl + MediaQuery.paddingOf(context).bottom,
          ),
        ),
      ],
    );
  }

  Widget _buildTools(
    BuildContext context,
    AppLocalizations l10n,
    List<LibraryBook> books,
    LibraryShelf? shelf,
  ) {
    final scheme = Theme.of(context).colorScheme;
    final field = scheme.onSurface.withValues(alpha: .07);

    return Padding(
      padding: const EdgeInsets.fromLTRB(18, 0, 10, SpineSpacing.md),
      child: Row(
        children: [
          Expanded(
            child: TextField(
              controller: _searchController,
              style: SpineTypography.bodyLarge,
              textInputAction: TextInputAction.search,
              onChanged: (value) => setState(() => _query = value),
              decoration: InputDecoration(
                hintText: l10n.searchPlaceholder,
                hintMaxLines: 1,
                hintStyle: SpineTypography.bodyLarge.copyWith(
                  color: scheme.onSurfaceVariant,
                ),
                prefixIcon:
                    Icon(Icons.search_rounded, color: scheme.onSurfaceVariant),
                suffixIcon: _query.isEmpty
                    ? null
                    : IconButton(
                        icon: const Icon(Icons.cancel_rounded, size: 18),
                        tooltip: l10n.close,
                        onPressed: () => setState(() {
                          _searchController.clear();
                          _query = '';
                        }),
                      ),
                filled: true,
                fillColor: field,
                contentPadding: const EdgeInsets.symmetric(vertical: 11),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(SpineRadius.chip),
                  borderSide: BorderSide.none,
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(SpineRadius.chip),
                  borderSide: BorderSide.none,
                ),
              ),
            ),
          ),
          const SizedBox(width: SpineSpacing.xs),
          IconButton(
            icon: const Icon(Icons.view_carousel_outlined),
            tooltip: l10n.browseCovers,
            onPressed: books.isEmpty
                ? null
                : () async {
                    await context.push(Routes.browse);
                    widget.onReturned?.call(Routes.browse);
                  },
          ),
          PopupMenuButton<Object>(
            icon: const Icon(Icons.more_horiz_rounded),
            tooltip: l10n.moreActions,
            onSelected: (value) => switch (value) {
              final BookSortOption option => setState(() => _sort = option),
              _MoreAction.share => _share(l10n, books, shelf),
              _MoreAction.wrapped => _showWrapped(books),
              _MoreAction.barcode =>
                context.push('${Routes.capture}?mode=barcode'),
              _MoreAction.shelves => context.push(Routes.shelves),
              _ => null,
            },
            itemBuilder: (context) => [
              for (final (option, label) in [
                (BookSortOption.addedAtDesc, l10n.sortAddedDate),
                (BookSortOption.shelfPositionAsc, l10n.sortShelfPosition),
                (BookSortOption.titleAsc, l10n.sortTitle),
                (BookSortOption.authorAsc, l10n.sortAuthor),
              ])
                CheckedPopupMenuItem(
                  value: option,
                  checked: option == _sort,
                  child: Text(label),
                ),
              const PopupMenuDivider(),
              for (final (action, icon, label) in [
                if (widget.onScan == null)
                  (_MoreAction.barcode, Icons.qr_code_scanner_rounded, l10n.scanBarcode),
                (_MoreAction.shelves, Icons.shelves, l10n.manageShelves),
                (_MoreAction.share, Icons.ios_share_rounded, l10n.shareCollectionTitle),
                (_MoreAction.wrapped, Icons.auto_stories_outlined, l10n.archivistWrappedTitle),
              ])
                PopupMenuItem(
                  value: action,
                  child: Row(
                    children: [
                      Icon(icon, size: 20),
                      const SizedBox(width: SpineSpacing.md),
                      Flexible(child: Text(label)),
                    ],
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildFilters(AppLocalizations l10n) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.fromLTRB(18, 0, 18, SpineSpacing.lg),
      child: Row(
        spacing: SpineSpacing.sm,
        children: [
          for (final (status, label) in [
            (null, l10n.filterAll),
            (ReadingStatus.unread, l10n.filterUnread),
            (ReadingStatus.reading, l10n.filterReading),
            (ReadingStatus.read, l10n.filterRead),
          ])
            _FilterChip(
              label: label,
              isSelected: _status == status,
              onTap: () => setState(() => _status = status),
            ),
          _FilterChip(
            label: l10n.filterOnLoan,
            isSelected: _onLoan,
            onTap: () => setState(() => _onLoan = !_onLoan),
          ),
        ],
      ),
    );
  }

  Widget _buildEmpty(BuildContext context, AppLocalizations l10n) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(28, SpineSpacing.sm, 28, SpineSpacing.xl),
      child: Column(
        children: [
          Text(l10n.emptyShelfTitle, style: SpineTypography.headlineSmall),
          const SizedBox(height: SpineSpacing.sm),
          Text(
            l10n.emptyLibraryDesc,
            textAlign: TextAlign.center,
            style: SpineTypography.bodyMedium.copyWith(
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: SpineSpacing.lg),
          PrimaryButton(
            label: l10n.scanFirstShelf,
            icon: Icons.photo_camera_rounded,
            expand: false,
            onPressed: widget.onScan ?? () => context.push(Routes.capture),
          ),
        ],
      ),
    );
  }

  Widget _buildError(
    BuildContext context,
    AppLocalizations l10n,
    Object error,
    LibraryFilterParams params,
  ) {
    return Padding(
      padding: const EdgeInsets.all(SpineSpacing.xl),
      child: Column(
        children: [
          Text(l10n.error, style: SpineTypography.headlineSmall),
          const SizedBox(height: SpineSpacing.xs),
          Text(
            '$error',
            textAlign: TextAlign.center,
            maxLines: 6,
            overflow: TextOverflow.ellipsis,
            style: SpineTypography.bodySmall.copyWith(
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: SpineSpacing.lg),
          PrimaryButton(
            label: l10n.retry,
            variant: SpineButtonVariant.secondary,
            expand: false,
            onPressed: () => ref.invalidate(libraryBooksProvider(params)),
          ),
        ],
      ),
    );
  }

  Future<void> _openBook(LibraryBook book) async {
    await context.push(
      '${Routes.bookDetail}?id=${Uri.encodeQueryComponent(book.id)}',
    );
    widget.onReturned?.call(Routes.bookDetail);
  }

  void _share(AppLocalizations l10n, List<LibraryBook> books, LibraryShelf? shelf) {
    ShareBottomSheet.show(
      context,
      data: ShareCollectionData(
        title: shelf?.name ?? l10n.appName,
        subtitle: shelf?.name ?? l10n.autumnCollection,
        bookCount: books.length,
        spineColors: [for (final b in books) b.spineColor ?? '#C9963F'],
      ),
    );
  }

  void _showWrapped(List<LibraryBook> books) {
    ArchivistWrappedBottomSheet.show(
      context,
      analytics: ref.read(collectionAnalyticsServiceProvider).analyze(books),
    );
  }

  Future<void> _openPendingReviews(BuildContext context) async {
    final pendingBooks =
        await ref.read(libraryRepositoryProvider).getPendingReviewBooks();
    if (!context.mounted || pendingBooks.isEmpty) return;

    final batch = ReviewBatch(
      scanId: 'pending_${DateTime.now().millisecondsSinceEpoch}',
      sourceImagePath: '',
      isExistingPendingReview: true,
      items: [
        for (final book in pendingBooks)
          ReviewItem(
            id: book.id,
            cropPath: book.capturePath ?? '',
            spineColor: book.spineColor ?? '#C9963F',
            rawText: book.title,
            confidence: book.confidence,
            confidenceScore:
                book.confidence == MatchConfidence.review ? 0.65 : 0.20,
            manualTitle: book.title,
            manualAuthor: book.author,
            alternatives: book.catalogBookId != null
                ? [
                    ReviewCandidateBook(
                      id: book.catalogBookId!,
                      title: book.title,
                      author: book.author,
                      publisher: book.publisher,
                      publishYear: book.publishYear,
                      coverUrl: book.coverUrl,
                      score: 0.65,
                    ),
                  ]
                : const [],
          ),
      ],
    );

    final router = GoRouter.maybeOf(context);
    if (router != null) {
      await router.push(Routes.reviewResults, extra: batch);
    } else {
      await Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => ScanResultsScreen(initialBatch: batch),
        ),
      );
    }
  }
}

/// Grabber, shelf title with its menu, and the book count.
class _Header extends StatelessWidget {
  const _Header({
    required this.title,
    required this.count,
    required this.shelves,
    required this.onSelectShelf,
    required this.onManageShelves,
  });

  final String title;
  final int? count;
  final List<LibraryShelf> shelves;
  final ValueChanged<String?> onSelectShelf;
  final VoidCallback onManageShelves;

  static const _all = Object();
  static const _manage = Object();

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final scheme = Theme.of(context).colorScheme;
    return Column(
      children: [
        Container(
          width: 36,
          height: 5,
          margin: const EdgeInsets.only(top: SpineSpacing.sm),
          decoration: BoxDecoration(
            color: scheme.onSurface.withValues(alpha: .22),
            borderRadius: BorderRadius.circular(3),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(18, SpineSpacing.sm, 18, SpineSpacing.sm),
          child: Row(
            children: [
              Expanded(
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: PopupMenuButton<Object>(
                    tooltip: l10n.shelvesTitle,
                    position: PopupMenuPosition.under,
                    onSelected: (value) {
                      if (identical(value, _manage)) return onManageShelves();
                      onSelectShelf(
                        identical(value, _all) ? null : value as String,
                      );
                    },
                    itemBuilder: (context) => [
                      PopupMenuItem(value: _all, child: Text(l10n.allShelves)),
                      for (final shelf in shelves)
                        PopupMenuItem(
                          value: shelf.id,
                          child: Text('${shelf.name} (${shelf.bookCount})'),
                        ),
                      const PopupMenuDivider(),
                      PopupMenuItem(
                        value: _manage,
                        child: Text(l10n.manageShelves),
                      ),
                    ],
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(minHeight: 44),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Flexible(
                            child: Text(
                              title,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: SpineTypography.headlineMedium
                                  .copyWith(fontSize: 28),
                            ),
                          ),
                          Icon(
                            Icons.keyboard_arrow_down_rounded,
                            color: scheme.onSurfaceVariant,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
              if (count != null)
                Text(
                  l10n.bookCount(count!),
                  style: SpineTypography.bodyMedium.copyWith(
                    color: scheme.onSurfaceVariant,
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}

class _CoverTile extends StatelessWidget {
  const _CoverTile({required this.book, required this.onTap, super.key});

  final LibraryBook book;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      child: ApplePressScale(
        onTap: onTap,
        child: LayoutBuilder(
          builder: (context, constraints) => Stack(
            children: [
              BookCover(art: book.art, width: constraints.maxWidth),
              if (book.isOnLoan)
                Positioned(
                  right: 4,
                  bottom: 4,
                  child: Container(
                    padding: const EdgeInsets.all(3),
                    decoration: const BoxDecoration(
                      color: Color(0xCC1C1C1E),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      Icons.person_rounded,
                      size: 13,
                      color: Colors.white,
                      semanticLabel:
                          AppLocalizations.of(context)!.loanStatusActive,
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _FilterChip extends StatelessWidget {
  const _FilterChip({
    required this.label,
    required this.isSelected,
    required this.onTap,
  });

  final String label;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final semantic = context.spineColors;
    final scheme = Theme.of(context).colorScheme;
    final isLight = Theme.of(context).brightness == Brightness.light;

    return Semantics(
      button: true,
      selected: isSelected,
      label: label,
      child: ApplePressScale(
        pressedScale: 0.95,
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          constraints: const BoxConstraints(minHeight: 34),
          alignment: Alignment.center,
          padding: const EdgeInsets.symmetric(
            horizontal: SpineSpacing.base,
            vertical: 6,
          ),
          decoration: BoxDecoration(
            color: isSelected
                ? scheme.onSurface
                : scheme.surfaceContainerLow,
            borderRadius: BorderRadius.circular(SpineRadius.chip),
            border: Border.all(
              color: isSelected
                  ? scheme.onSurface
                  : semantic.hairline.withValues(alpha: 0.55),
              width: SpineBorders.hairline,
            ),
            boxShadow: (!isSelected && isLight)
                ? const [
                    BoxShadow(
                      color: Color(0x08000000),
                      blurRadius: 6,
                      offset: Offset(0, 2),
                    ),
                  ]
                : null,
          ),
          child: Text(
            label,
            style: SpineTypography.bodySmall.copyWith(
              color: isSelected ? scheme.surface : scheme.onSurface,
              fontWeight: isSelected ? FontWeight.w600 : FontWeight.w500,
            ),
          ),
        ),
      ),
    );
  }
}
