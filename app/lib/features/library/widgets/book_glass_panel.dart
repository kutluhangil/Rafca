import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/database/tables.dart';
import '../../../design/components/glass_controls.dart';
import '../../../design/components/liquid_glass.dart';
import '../../../design/tokens/spacing.dart';
import '../../../design/tokens/typography.dart';
import '../../../l10n/app_localizations.dart';
import '../data/library_repository.dart';
import '../models/library_models.dart';
import 'loan_dialog.dart';

/// Where a book stands, in words: "Salon, soldan 4. kitap".
String? bookLocation(AppLocalizations l10n, LibraryBook book) =>
    switch ((book.shelfName, book.shelfPosition)) {
      (final String shelf, final int position) =>
        l10n.bookLocation(shelf, position),
      (final String shelf, null) => shelf,
      (null, final int position) => l10n.bookPosition(position),
      _ => null,
    };

/// Everything the reader does with one book: reading status and lending.
class BookGlassPanel extends ConsumerWidget {
  const BookGlassPanel({required this.book, super.key});

  final LibraryBook book;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return LiquidGlassSurface(
      clearOverMedia: true,
      blurSigma: 28,
      borderRadius: BorderRadius.circular(34),
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 20),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          BookHeading(book: book),
          const SizedBox(height: SpineSpacing.base),
          BookStatusControls(book: book),
        ],
      ),
    );
  }
}

/// Title, author and place, set in white for coloured or photographic grounds.
class BookHeading extends StatelessWidget {
  const BookHeading({required this.book, this.centered = false, super.key});

  final LibraryBook book;
  final bool centered;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final loan = book.activeLoan;
    final align = centered ? TextAlign.center : TextAlign.start;
    final location =
        loan == null ? bookLocation(l10n, book) : l10n.onLoanTo(loan.borrowerName);
    return Column(
      crossAxisAlignment:
          centered ? CrossAxisAlignment.center : CrossAxisAlignment.start,
      children: [
        Text(
          book.title,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          textAlign: align,
          style: SpineTypography.headlineMedium
              .copyWith(color: Colors.white, fontSize: 26, height: 1.15),
        ),
        const SizedBox(height: 3),
        Text(
          book.author,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          textAlign: align,
          style: SpineTypography.bodyLarge
              .copyWith(color: Colors.white.withValues(alpha: .86)),
        ),
        if (location != null) ...[
          const SizedBox(height: 3),
          Text(
            location,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            textAlign: align,
            style: SpineTypography.bodyMedium
                .copyWith(color: Colors.white.withValues(alpha: .72)),
          ),
        ],
      ],
    );
  }
}

class BookStatusControls extends ConsumerWidget {
  const BookStatusControls({required this.book, super.key});

  final LibraryBook book;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final loan = book.activeLoan;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        GlassSegments<ReadingStatus>(
          values: [
            (ReadingStatus.unread, l10n.filterUnread),
            (ReadingStatus.reading, l10n.filterReading),
            (ReadingStatus.read, l10n.filterRead),
          ],
          selected: book.status,
          onChanged: (status) => ref
              .read(libraryRepositoryProvider)
              .updateReadingStatus(book.id, status),
        ),
        const SizedBox(height: SpineSpacing.md),
        GlassPrimaryButton(
          label: loan == null ? l10n.loanBook : l10n.returnBook,
          onPressed: () => loan == null
              ? _lend(context, ref)
              : ref.read(libraryRepositoryProvider).returnBook(loan.id),
        ),
      ],
    );
  }

  Future<void> _lend(BuildContext context, WidgetRef ref) async {
    final repository = ref.read(libraryRepositoryProvider);
    final details = await showLoanDialog(context);
    if (details == null) return;
    await repository.loanBook(
      userBookId: book.id,
      borrowerName: details.borrower,
      borrowerContact: details.contact,
      dueDate: details.dueDate,
      notes: details.notes,
    );
  }
}
