import 'dart:io';

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../design/components/primary_button.dart';
import '../../../design/tokens/spacing.dart';
import '../../../design/tokens/typography.dart';
import '../../../l10n/app_localizations.dart';
import '../data/library_repository.dart';
import '../models/library_models.dart';

/// Shelf, edition, loan record, spine photo, editing and removal: what a
/// reader needs now and then, kept off the main book screen.
class BookInfoSheet extends ConsumerWidget {
  const BookInfoSheet({
    required this.bookId,
    required this.onEdit,
    required this.onRemove,
    super.key,
  });

  final String bookId;
  final VoidCallback onEdit;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final scheme = Theme.of(context).colorScheme;
    final book = ref.watch(libraryBookProvider(bookId)).value;
    final shelves = ref.watch(libraryShelvesProvider).value ?? const [];
    if (book == null) return const SizedBox.shrink();

    final loan = book.activeLoan;
    final dates = MaterialLocalizations.of(context);
    final edition = [
      ?book.publisher,
      if (book.publishYear != null) '${book.publishYear}',
    ].join(', ');

    return SafeArea(
      child: SingleChildScrollView(
        primary: true,
        padding: const EdgeInsets.fromLTRB(
          SpineSpacing.lg,
          SpineSpacing.sm,
          SpineSpacing.lg,
          SpineSpacing.lg,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(l10n.bookInfo, style: SpineTypography.headlineSmall),
            if (edition.isNotEmpty)
              Text(
                edition,
                style: SpineTypography.bodyMedium
                    .copyWith(color: scheme.onSurfaceVariant),
              ),
            const SizedBox(height: SpineSpacing.base),
            DropdownButtonFormField<String?>(
              key: ValueKey('${book.shelfId}_${shelves.length}'),
              isExpanded: true,
              decoration: InputDecoration(labelText: l10n.shelfLabel),
              // The shelf list can arrive after the book does.
              initialValue: shelves.any((s) => s.id == book.shelfId)
                  ? book.shelfId
                  : null,
              items: [
                DropdownMenuItem(value: null, child: Text(l10n.unassignedShelf)),
                for (final shelf in shelves)
                  DropdownMenuItem(value: shelf.id, child: Text(shelf.name)),
              ],
              onChanged: (id) => ref
                  .read(libraryRepositoryProvider)
                  .updateBookShelf(book.id, id),
            ),
            if (loan != null) ...[
              const SizedBox(height: SpineSpacing.base),
              Text(
                l10n.onLoanTo(loan.borrowerName),
                style: SpineTypography.bodyLarge,
              ),
              for (final line in [
                ?loan.borrowerContact,
                '${l10n.loanDate}: ${dates.formatMediumDate(loan.loanedAt)}',
                if (loan.dueDate != null)
                  '${l10n.loanDueDate}: ${dates.formatMediumDate(loan.dueDate!)}',
                ?loan.notes,
              ])
                Text(
                  line,
                  style: SpineTypography.bodyMedium
                      .copyWith(color: scheme.onSurfaceVariant),
                ),
            ],
            if (_spinePhoto(book) case final photo?) ...[
              const SizedBox(height: SpineSpacing.base),
              ClipRRect(
                borderRadius: BorderRadius.circular(SpineRadius.card),
                child: ColoredBox(
                  color: scheme.surfaceContainerHigh,
                  child: Image.file(
                    photo,
                    height: 140,
                    fit: BoxFit.contain,
                    semanticLabel: l10n.proofOfCaptureDesc,
                  ),
                ),
              ),
            ],
            const SizedBox(height: SpineSpacing.lg),
            Row(
              spacing: SpineSpacing.md,
              children: [
                Expanded(
                  child: PrimaryButton(label: l10n.edit, onPressed: onEdit),
                ),
                Expanded(
                  child: PrimaryButton(
                    label: l10n.remove,
                    variant: SpineButtonVariant.secondary,
                    onPressed: onRemove,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  static File? _spinePhoto(LibraryBook book) {
    final path = book.capturePath;
    if (kIsWeb || path == null || path.isEmpty) return null;
    final file = File(path);
    return file.existsSync() ? file : null;
  }
}
