// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'sync_queue_dao.dart';

// ignore_for_file: type=lint
mixin _$SyncQueueDaoMixin on DatabaseAccessor<AppDatabase> {
  $ShelvesTable get shelves => attachedDatabase.shelves;
  $CatalogBooksTable get catalogBooks => attachedDatabase.catalogBooks;
  $UserBooksTable get userBooks => attachedDatabase.userBooks;
  $ScansTable get scans => attachedDatabase.scans;
  $SyncQueueEntriesTable get syncQueueEntries =>
      attachedDatabase.syncQueueEntries;
  $BookLoansTable get bookLoans => attachedDatabase.bookLoans;
  SyncQueueDaoManager get managers => SyncQueueDaoManager(this);
}

class SyncQueueDaoManager {
  final _$SyncQueueDaoMixin _db;
  SyncQueueDaoManager(this._db);
  $$ShelvesTableTableManager get shelves =>
      $$ShelvesTableTableManager(_db.attachedDatabase, _db.shelves);
  $$CatalogBooksTableTableManager get catalogBooks =>
      $$CatalogBooksTableTableManager(_db.attachedDatabase, _db.catalogBooks);
  $$UserBooksTableTableManager get userBooks =>
      $$UserBooksTableTableManager(_db.attachedDatabase, _db.userBooks);
  $$ScansTableTableManager get scans =>
      $$ScansTableTableManager(_db.attachedDatabase, _db.scans);
  $$SyncQueueEntriesTableTableManager get syncQueueEntries =>
      $$SyncQueueEntriesTableTableManager(
        _db.attachedDatabase,
        _db.syncQueueEntries,
      );
  $$BookLoansTableTableManager get bookLoans =>
      $$BookLoansTableTableManager(_db.attachedDatabase, _db.bookLoans);
}
