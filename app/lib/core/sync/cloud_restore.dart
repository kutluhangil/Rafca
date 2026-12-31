import 'package:supabase_flutter/supabase_flutter.dart';

import '../database/library_backup.dart';

typedef ReadPage =
    Future<List<Map<String, dynamic>>> Function(String table, int offset);

class CloudRestore {
  const CloudRestore(this.backup, this.read);
  final LibraryBackup backup;
  final ReadPage read;

  factory CloudRestore.supabase(LibraryBackup backup, SupabaseClient client) {
    final user = client.auth.currentUser;
    if (user == null) {
      throw StateError('Sign in before restoring from cloud.');
    }
    return CloudRestore(backup, (table, offset) async {
      return client
          .from(table)
          .select()
          .eq('user_id', user.id)
          .order('id')
          .range(offset, offset + 499);
    });
  }

  Future<void> run() async {
    await backup.requireEmpty();
    final data = <String, dynamic>{'catalog': []};
    for (final entry in const {
      'shelves': 'shelves',
      'user_books': 'books',
      'scans': 'scans',
      'book_loans': 'loans',
    }.entries) {
      final rows = <Map<String, dynamic>>[];
      while (true) {
        final page = await read(entry.key, rows.length);
        if (page.isEmpty) break;
        for (final row in page) {
          rows.add({
            for (final field in row.entries)
              field.key.replaceAllMapped(
                RegExp(r'_([a-z])'),
                (m) => m[1]!.toUpperCase(),
              ): field.value != null &&
                      (field.key.endsWith('_at') || field.key == 'due_date')
                  ? DateTime.parse(field.value as String).millisecondsSinceEpoch
                  : field.value,
            // Remote catalogue ids belong to a different database.
            'bookId': null,
          });
          if (entry.key == 'user_books' && row['manual_title'] == null) {
            throw const FormatException();
          }
        }
        if (page.length < 500) break;
      }
      data[entry.value] = rows;
    }
    if (data.values.every((rows) => (rows as List).isEmpty)) {
      throw const FormatException();
    }
    await backup.restore(data, local: false);
  }
}
