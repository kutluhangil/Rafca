import 'dart:math' as math;
import 'dart:ui' show ImageFilter;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/preferences/app_preferences.dart';
import '../../../design/adaptive/adaptive_sheet.dart';
import '../../../design/components/book_3d.dart';
import '../../../design/components/liquid_glass.dart';
import '../../../design/components/primary_button.dart';
import '../../../design/components/shelf_scene.dart';
import '../../../design/tokens/spacing.dart';
import '../../../design/tokens/typography.dart';
import '../../../l10n/app_localizations.dart';
import '../data/library_repository.dart';
import '../models/library_models.dart';
import '../widgets/book_glass_panel.dart';
import '../widgets/book_info_sheet.dart';

/// One book taken off the shelf: the shelf falls out of focus behind it, the
/// book turns under the finger and its controls sit on a glass panel.
class BookDetailScreen extends ConsumerWidget {
  const BookDetailScreen({required this.userBookId, super.key});

  final String userBookId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final async = ref.watch(libraryBookProvider(userBookId));
    final book = async.value;

    if (book == null) {
      return Scaffold(
        appBar: AppBar(
          leading: BackButton(onPressed: () => Navigator.of(context).maybePop()),
        ),
        body: Center(
          child: async.isLoading
              ? const CircularProgressIndicator()
              : Padding(
                  padding: const EdgeInsets.all(SpineSpacing.xl),
                  child: Text(
                    l10n.bookNotFoundDesc,
                    textAlign: TextAlign.center,
                  ),
                ),
        ),
      );
    }

    final inTour = !ref.watch(onboardingCompletedProvider);
    final padding = MediaQuery.paddingOf(context);

    return Scaffold(
      backgroundColor: Colors.black,
      resizeToAvoidBottomInset: false,
      body: Stack(
        fit: StackFit.expand,
        children: [
          _BlurredShelf(book: book),
          Padding(
            padding: EdgeInsets.fromLTRB(
              SpineSpacing.base,
              padding.top + 60,
              SpineSpacing.base,
              math.max(padding.bottom, SpineSpacing.base),
            ),
            child: Column(
              children: [
                Expanded(
                  child: LayoutBuilder(
                    builder: (context, constraints) => Center(
                      child: Book3D(
                        art: book.art,
                        width: math.min(
                          constraints.maxWidth * .62,
                          constraints.maxHeight / 1.7,
                        ),
                      ),
                    ),
                  ),
                ),
                if (inTour)
                  Padding(
                    padding: const EdgeInsets.only(bottom: SpineSpacing.md),
                    child: Text(
                      l10n.dragToTurn,
                      style: SpineTypography.bodyMedium.copyWith(
                        color: Colors.white,
                      ),
                    ),
                  ),
                ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 520),
                  child: BookGlassPanel(book: book),
                ),
              ],
            ),
          ),
          Positioned(
            top: padding.top + SpineSpacing.sm,
            left: SpineSpacing.base,
            right: SpineSpacing.base,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                LiquidGlassIconButton(
                  clearOverMedia: true,
                  icon: Icons.arrow_back_ios_new_rounded,
                  tooltip: MaterialLocalizations.of(context).backButtonTooltip,
                  onPressed: () => Navigator.of(context).maybePop(),
                ),
                LiquidGlassIconButton(
                  clearOverMedia: true,
                  icon: Icons.more_horiz_rounded,
                  tooltip: l10n.bookInfo,
                  onPressed: () => _showInfo(context, ref, book),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  void _showInfo(BuildContext context, WidgetRef ref, LibraryBook book) {
    showAdaptiveSheet<void>(
      context: context,
      compact: true,
      builder: (sheetContext) => BookInfoSheet(
        bookId: book.id,
        onEdit: () {
          Navigator.of(sheetContext).pop();
          _edit(context, ref, book);
        },
        onRemove: () {
          Navigator.of(sheetContext).pop();
          _remove(context, ref);
        },
      ),
    );
  }

  Future<void> _edit(
    BuildContext context,
    WidgetRef ref,
    LibraryBook book,
  ) async {
    final repository = ref.read(libraryRepositoryProvider);
    final unknownAuthor = AppLocalizations.of(context)!.unknownAuthor;
    final result = await showDialog<({String title, String author})>(
      context: context,
      builder: (_) => _EditDialog(book: book),
    );
    if (result == null || result.title.isEmpty) return;
    await repository.updateBookDetails(
      book.id,
      title: result.title,
      author: result.author.isEmpty ? unknownAuthor : result.author,
    );
  }

  Future<void> _remove(BuildContext context, WidgetRef ref) async {
    final l10n = AppLocalizations.of(context)!;
    final repository = ref.read(libraryRepositoryProvider);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(l10n.deleteConfirmTitle, style: SpineTypography.headlineSmall),
        content: Text(l10n.deleteConfirmMessage),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: Text(l10n.cancel),
          ),
          TextButton(
            style: TextButton.styleFrom(
              foregroundColor: Theme.of(context).colorScheme.error,
            ),
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(l10n.remove),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    // Leave first, so the screen never shows "not found" on its way out.
    if (context.mounted) await Navigator.of(context).maybePop();
    await repository.deleteBook(userBookId);
  }
}

class _BlurredShelf extends ConsumerWidget {
  const _BlurredShelf({required this.book});

  final LibraryBook book;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final books = ref
            .watch(
              libraryBooksProvider((
                shelfId: null,
                statusFilter: null,
                onLoanFilter: null,
                sortOption: BookSortOption.addedAtDesc,
                search: '',
              )),
            )
            .value ??
        const <LibraryBook>[];
    final tint = book.art.color;
    return RepaintBoundary(
      child: Stack(
        fit: StackFit.expand,
        children: [
          ExcludeSemantics(
            child: IgnorePointer(
              child: Transform.scale(
                scale: 1.35,
                child: ImageFiltered(
                  imageFilter: ImageFilter.blur(
                    sigmaX: 18,
                    sigmaY: 18,
                    tileMode: TileMode.clamp,
                  ),
                  child: ShelfScene(
                    books: [
                      // Only what one screen shows is ever visible here.
                      for (final b in books.take(40))
                        if (b.id != book.id) b.art,
                    ],
                  ),
                ),
              ),
            ),
          ),
          DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  tint.withValues(alpha: .22),
                  Color.lerp(tint, Colors.black, .72)!.withValues(alpha: .78),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _EditDialog extends StatefulWidget {
  const _EditDialog({required this.book});

  final LibraryBook book;

  @override
  State<_EditDialog> createState() => _EditDialogState();
}

class _EditDialogState extends State<_EditDialog> {
  late final _title = TextEditingController(text: widget.book.title);
  late final _author = TextEditingController(text: widget.book.author);

  @override
  void dispose() {
    _title.dispose();
    _author.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return AlertDialog(
      title: Text(l10n.editDetails, style: SpineTypography.headlineSmall),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        spacing: SpineSpacing.md,
        children: [
          TextField(
            controller: _title,
            decoration: InputDecoration(labelText: l10n.titleLabel),
          ),
          TextField(
            controller: _author,
            decoration: InputDecoration(labelText: l10n.authorLabel),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(l10n.cancel),
        ),
        PrimaryButton(
          label: l10n.save,
          expand: false,
          onPressed: () => Navigator.of(context).pop(
            (title: _title.text.trim(), author: _author.text.trim()),
          ),
        ),
      ],
    );
  }
}
