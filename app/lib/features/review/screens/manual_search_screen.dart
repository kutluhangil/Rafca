import 'dart:async';

import 'package:drift/drift.dart' hide Column;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/api/match_api_client.dart';
import '../../../core/database/app_database.dart';
import '../../../core/localization/locale_controller.dart';
import '../../../core/router/app_router.dart';
import '../../../design/adaptive/adaptive_scaffold.dart';
import '../../../design/components/primary_button.dart';
import '../../../design/tokens/colors.dart';
import '../../../design/tokens/spacing.dart';
import '../../../design/tokens/typography.dart';
import '../../../l10n/app_localizations.dart';
import '../../capture/barcode/barcode_lookup_service.dart';
import '../../capture/barcode/isbn_validator.dart';
import '../models/review_models.dart';

/// Screen for searching catalog or entering custom book details manually.
///
/// Implements manual_search mockup and SPINE_BLUEPRINT.md 9 (FAZ 7).
class ManualSearchScreen extends ConsumerStatefulWidget {
  const ManualSearchScreen({
    super.key,
    this.initialQuery = '',
    required this.onBookSelected,
  });

  final String initialQuery;
  final void Function(ReviewCandidateBook? book, String? manualTitle, String? manualAuthor)
      onBookSelected;

  @override
  ConsumerState<ManualSearchScreen> createState() => _ManualSearchScreenState();
}

class _ManualSearchScreenState extends ConsumerState<ManualSearchScreen> {
  late TextEditingController _searchController;
  final TextEditingController _customTitleController = TextEditingController();
  final TextEditingController _customAuthorController = TextEditingController();

  List<ReviewCandidateBook> _results = [];
  bool _isSearching = false;
  bool _showCustomEntry = false;
  Timer? _debounce;
  int _searchGeneration = 0;

  @override
  void initState() {
    super.initState();
    _searchController = TextEditingController(text: widget.initialQuery);
    if (widget.initialQuery.isNotEmpty) {
      unawaited(_performSearch(widget.initialQuery));
    }
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _searchController.dispose();
    _customTitleController.dispose();
    _customAuthorController.dispose();
    super.dispose();
  }

  void _onSearchChanged(String query) {
    _debounce?.cancel();
    final trimmed = query.trim();
    if (trimmed.isEmpty) {
      _searchGeneration++;
      setState(() {
        _results = [];
        _isSearching = false;
      });
      return;
    }

    // Immediate lookup for valid ISBNs; light debounce for free-text queries
    // so remote `matchd` search does not fire on every keystroke.
    if (IsbnValidator.isValid(trimmed)) {
      unawaited(_performSearch(trimmed));
      return;
    }

    _debounce = Timer(const Duration(milliseconds: 220), () {
      unawaited(_performSearch(trimmed));
    });
  }

  Future<void> _performSearch(String query) async {
    final trimmed = query.trim();
    if (trimmed.isEmpty) {
      setState(() => _results = []);
      return;
    }

    final gen = ++_searchGeneration;
    setState(() => _isSearching = true);

    try {
      // Direct ISBN lookup if query matches ISBN-10/13 checksum or format
      if (IsbnValidator.isValid(trimmed)) {
        final isbnBook =
            await ref.read(barcodeLookupServiceProvider).lookupIsbn(trimmed);
        if (isbnBook != null) {
          if (mounted && gen == _searchGeneration) {
            setState(() {
              _results = [isbnBook];
              _isSearching = false;
            });
          }
          return;
        }
      }

      final db = ref.read(appDatabaseProvider);
      // 1. Local catalog hits (zero-network)
      final rows = await (db.select(db.catalogBooks)
            ..where((tbl) =>
                tbl.title.like('%$trimmed%') |
                tbl.authors.like('%$trimmed%') |
                tbl.isbn13.equals(trimmed))
            ..limit(15))
          .get();

      final localList = rows
          .map((r) => ReviewCandidateBook(
                id: r.id,
                title: r.title,
                author: r.authors.isNotEmpty ? r.authors.first : '',
                publisher: r.publisher,
                publishYear: r.publishYear,
                coverUrl: r.coverUrl,
                score: 1.0,
              ))
          .toList();

      // 2. Remote catalog search via Go matchd (trigram + FTS + Google Books fallback)
      var remoteList = <ReviewCandidateBook>[];
      if (trimmed.length >= 2) {
        try {
          final locale = ref.read(localeControllerProvider) ??
              (mounted ? Localizations.maybeLocaleOf(context) : null);
          final unknownAuthor =
              (mounted ? AppLocalizations.of(context)?.unknownAuthor : null) ??
                  '';
          remoteList = await ref.read(matchApiClientProvider).searchCatalog(
                trimmed,
                languageHint: languageHintForLocale(locale),
                unknownAuthor: unknownAuthor,
              );
        } catch (_) {
          // Stay usable offline with local SQLite results only.
        }
      }

      // Merge remote + local hits deduplicated by catalog ID.
      final seenIds = <int>{};
      final merged = <ReviewCandidateBook>[];
      for (final book in [...localList, ...remoteList]) {
        if (seenIds.add(book.id)) {
          merged.add(book);
        }
      }

      if (mounted && gen == _searchGeneration) {
        setState(() {
          _results = merged;
          _isSearching = false;
        });
      }
    } catch (_) {
      if (mounted && gen == _searchGeneration) {
        setState(() => _isSearching = false);
      }
    }
  }

  Future<void> _scanBarcode() async {
    final candidate = await context.push<ReviewCandidateBook?>(
      '${Routes.capture}?mode=barcode',
    );
    if (candidate != null && mounted) {
      widget.onBookSelected(candidate, null, null);
      context.pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final semantic = context.spineColors;
    final scheme = Theme.of(context).colorScheme;
    final l10n = AppLocalizations.of(context);

    return AdaptiveScaffold(
      title: l10n?.manualSearchTitle ?? 'Kitap Ara',
      largeTitle: false,
      leading: IconButton(
        icon: const Icon(Icons.close),
        tooltip: l10n?.close ?? 'Kapat',
        onPressed: () => Navigator.of(context).maybePop(),
      ),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // 1. Minimalist Search Field
          Text(
            uppercaseForLocale(
              l10n?.searchPlaceholder ?? 'Katalogda Ara',
              Localizations.maybeLocaleOf(context),
            ),
            style: SpineTypography.metadataCaps.copyWith(
              color: scheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: SpineSpacing.xs),
          TextField(
            controller: _searchController,
            style: SpineTypography.bodyLarge.copyWith(color: scheme.onSurface),
            decoration: InputDecoration(
              hintText: l10n?.searchPlaceholder ?? 'Kitap adı veya yazar yazın...',
              hintStyle: SpineTypography.bodyLarge.copyWith(
                color: scheme.onSurfaceVariant,
              ),
              prefixIcon: Icon(Icons.search, color: semantic.brass),
              suffixIcon: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (_searchController.text.isNotEmpty)
                    IconButton(
                      icon: const Icon(Icons.clear),
                      tooltip: l10n?.close ?? 'Kapat',
                      onPressed: () {
                        _searchController.clear();
                        _onSearchChanged('');
                      },
                    ),
                  IconButton(
                    icon: const Icon(Icons.qr_code_scanner),
                    tooltip: l10n?.scanBarcode ?? 'Barkod / ISBN Tara',
                    onPressed: _scanBarcode,
                  ),
                ],
              ),
              enabledBorder: UnderlineInputBorder(
                borderSide: BorderSide(color: semantic.hairline),
              ),
              focusedBorder: UnderlineInputBorder(
                borderSide: BorderSide(color: semantic.brass, width: 2.0),
              ),
            ),
            onChanged: _onSearchChanged,
            onSubmitted: (value) {
              _debounce?.cancel();
              unawaited(_performSearch(value));
            },
          ),
          const SizedBox(height: SpineSpacing.lg),

          // 2. Results List or Custom Entry Form
          if (_isSearching)
            const Padding(
              padding: EdgeInsets.all(SpineSpacing.xl),
              child: Center(child: CircularProgressIndicator()),
            )
          else if (_showCustomEntry)
            _buildCustomEntryForm(semantic, scheme, l10n)
          else
            _buildSearchResults(semantic, scheme),

          // 3. Toggle Custom Book Form
          if (!_showCustomEntry)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: SpineSpacing.sm),
              child: TextButton.icon(
                icon: const Icon(Icons.edit_note_outlined),
                label: Text(l10n?.customBookTitle ?? 'Özel Kitap Girişi'),
                onPressed: () => setState(() => _showCustomEntry = true),
              ),
            ),
          const SizedBox(height: SpineSpacing.base),
        ],
      ),
    );
  }

  Widget _buildSearchResults(SpineSemanticColors semantic, ColorScheme scheme) {
    final l10n = AppLocalizations.of(context);
    if (_results.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(SpineSpacing.xl),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.menu_book_outlined, size: 48, color: scheme.outline),
              const SizedBox(height: SpineSpacing.md),
              Text(
                l10n?.noMatchingBooks ?? 'Eşleşen kitap bulunamadı.',
                style: SpineTypography.bodyMedium.copyWith(
                  color: scheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: SpineSpacing.sm),
              Text(
                l10n?.manualSearchHint ??
                    'Arama sorgusunu değiştirin veya aşağıdaki butondan elle ekleyin.',
                style: SpineTypography.bodySmall.copyWith(
                  color: scheme.onSurfaceVariant,
                ),
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      );
    }

    return ListView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: _results.length,
      itemBuilder: (context, index) {
        final book = _results[index];
        return Padding(
          padding: const EdgeInsets.only(bottom: SpineSpacing.sm),
          child: InkWell(
            onTap: () {
              widget.onBookSelected(book, null, null);
              context.pop();
            },
            borderRadius: BorderRadius.circular(SpineRadius.card),
            child: Container(
              padding: const EdgeInsets.all(SpineSpacing.md),
              decoration: BoxDecoration(
                color: scheme.surfaceContainerLowest,
                borderRadius: BorderRadius.circular(SpineRadius.card),
                border: Border.all(
                  color: semantic.hairline,
                  width: SpineBorders.hairline,
                ),
              ),
              child: Row(
                children: [
                  Container(
                    width: 44,
                    height: 60,
                    decoration: BoxDecoration(
                      color: scheme.surfaceContainerHigh,
                      borderRadius: BorderRadius.circular(SpineRadius.thumbnail),
                    ),
                    child: Icon(
                      Icons.book,
                      size: 20,
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(width: SpineSpacing.md),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          book.title,
                          style: SpineTypography.bodyMedium.copyWith(
                            fontWeight: FontWeight.w600,
                            color: scheme.onSurface,
                          ),
                        ),
                        Text(
                          book.author,
                          style: SpineTypography.bodySmall.copyWith(
                            color: scheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Icon(Icons.check_circle_outline, color: semantic.brass),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildCustomEntryForm(SpineSemanticColors semantic, ColorScheme scheme, AppLocalizations? l10n) {
    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  uppercaseForLocale(
                    l10n?.customBookTitle ?? 'Elle Kitap Girişi',
                    Localizations.maybeLocaleOf(context),
                  ),
                  style: SpineTypography.metadataCaps.copyWith(
                    color: semantic.brass,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              IconButton(
                icon: const Icon(Icons.close),
                tooltip: l10n?.close ?? 'Kapat',
                onPressed: () => setState(() => _showCustomEntry = false),
              ),
            ],
          ),
          const SizedBox(height: SpineSpacing.md),
          TextField(
            controller: _customTitleController,
            decoration: InputDecoration(
              labelText: l10n?.titleLabel ?? 'Kitap Başlığı *',
              border: const OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: SpineSpacing.md),
          TextField(
            controller: _customAuthorController,
            decoration: InputDecoration(
              labelText: l10n?.authorLabel ?? 'Yazar Adı *',
              border: const OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: SpineSpacing.xl),
          PrimaryButton(
            label: l10n?.confirm ?? 'Bu Kitabı Eşle',
            variant: SpineButtonVariant.primary,
            onPressed: () {
              final title = _customTitleController.text.trim();
              final author = _customAuthorController.text.trim();
              if (title.isNotEmpty) {
                widget.onBookSelected(
                  null,
                  title,
                  author.isNotEmpty
                      ? author
                      : (l10n?.unknownAuthor ?? 'Bilinmeyen Yazar'),
                );
                Navigator.of(context).maybePop();
              }
            },
          ),
        ],
      ),
    );
  }
}
