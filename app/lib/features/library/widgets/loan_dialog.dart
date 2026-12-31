import 'package:flutter/material.dart';

import '../../../design/components/primary_button.dart';
import '../../../design/tokens/spacing.dart';
import '../../../design/tokens/typography.dart';
import '../../../l10n/app_localizations.dart';

/// What the reader entered when lending a book.
typedef LoanDetails = ({
  String borrower,
  String? contact,
  DateTime? dueDate,
  String? notes,
});

/// Asks who is borrowing the book. Resolves to null when cancelled.
Future<LoanDetails?> showLoanDialog(BuildContext context) =>
    showDialog<LoanDetails>(
      context: context,
      builder: (_) => const _LoanDialog(),
    );

class _LoanDialog extends StatefulWidget {
  const _LoanDialog();

  @override
  State<_LoanDialog> createState() => _LoanDialogState();
}

class _LoanDialogState extends State<_LoanDialog> {
  final _name = TextEditingController();
  final _contact = TextEditingController();
  final _notes = TextEditingController();
  DateTime? _dueDate;
  bool _nameMissing = false;

  @override
  void dispose() {
    _name.dispose();
    _contact.dispose();
    _notes.dispose();
    super.dispose();
  }

  static String? _optional(TextEditingController controller) {
    final text = controller.text.trim();
    return text.isEmpty ? null : text;
  }

  void _submit() {
    final name = _name.text.trim();
    if (name.isEmpty) {
      setState(() => _nameMissing = true);
      return;
    }
    Navigator.of(context).pop((
      borrower: name,
      contact: _optional(_contact),
      dueDate: _dueDate,
      notes: _optional(_notes),
    ));
  }

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: now.add(const Duration(days: 14)),
      firstDate: now,
      lastDate: now.add(const Duration(days: 365)),
    );
    if (picked != null && mounted) setState(() => _dueDate = picked);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final dueDate = _dueDate;
    return AlertDialog(
      title: Text(l10n.loanBook, style: SpineTypography.headlineSmall),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          spacing: SpineSpacing.md,
          children: [
            TextField(
              controller: _name,
              autofocus: true,
              textCapitalization: TextCapitalization.words,
              onChanged: (_) {
                if (_nameMissing) setState(() => _nameMissing = false);
              },
              decoration: InputDecoration(
                labelText: l10n.borrowerName,
                hintText: l10n.borrowerNameHint,
                errorText: _nameMissing ? l10n.borrowerNameRequired : null,
              ),
            ),
            TextField(
              controller: _contact,
              decoration: InputDecoration(
                labelText: l10n.borrowerContact,
                hintText: l10n.borrowerContactHint,
              ),
            ),
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.event_outlined),
              title: Text(l10n.loanDueDate),
              subtitle: Text(
                dueDate == null
                    ? l10n.borrowerContactHint
                    : MaterialLocalizations.of(context).formatMediumDate(dueDate),
              ),
              trailing: dueDate == null
                  ? null
                  : IconButton(
                      icon: const Icon(Icons.clear, size: 18),
                      tooltip: l10n.close,
                      onPressed: () => setState(() => _dueDate = null),
                    ),
              onTap: _pickDate,
            ),
            TextField(
              controller: _notes,
              maxLines: 2,
              decoration: InputDecoration(
                labelText: l10n.loanNotes,
                hintText: l10n.loanNotesHint,
              ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(l10n.cancel),
        ),
        PrimaryButton(label: l10n.loanBook, expand: false, onPressed: _submit),
      ],
    );
  }
}
