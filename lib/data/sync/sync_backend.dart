import 'sync_snapshot.dart';

/// Remote storage used by [SyncService] to exchange snapshots.
abstract interface class SyncBackend {
  Future<SyncSnapshot> pull();

  Future<void> push(SyncSnapshot snapshot);
}
