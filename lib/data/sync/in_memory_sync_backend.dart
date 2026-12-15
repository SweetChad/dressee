import 'sync_backend.dart';
import 'sync_snapshot.dart';

/// A [SyncBackend] that keeps its state in memory.
///
/// Useful for tests and for a deterministic offline-first setup. Either side of
/// the exchange can be forced to fail, in which case the corresponding method
/// throws a [StateError].
class InMemorySyncBackend implements SyncBackend {
  InMemorySyncBackend({
    this.snapshot,
    this.failOnPull = false,
    this.failOnPush = false,
  });

  final bool failOnPull;
  final bool failOnPush;

  SyncSnapshot? snapshot;
  int pullCount = 0;
  int pushCount = 0;
  SyncSnapshot? lastPushed;

  @override
  Future<SyncSnapshot> pull() async {
    pullCount++;
    if (failOnPull) {
      throw StateError('Sync pull failed');
    }
    return snapshot ?? SyncSnapshot();
  }

  @override
  Future<void> push(SyncSnapshot snapshot) async {
    pushCount++;
    if (failOnPush) {
      throw StateError('Sync push failed');
    }
    lastPushed = snapshot;
    this.snapshot = snapshot;
  }
}
