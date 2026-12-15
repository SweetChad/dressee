/// Outcome of a single synchronization attempt.
enum SyncStatus { disabled, success, failed }

/// The result of [SyncService.sync] with merged entity counts.
class SyncResult {
  const SyncResult({
    required this.status,
    this.itemCount = 0,
    this.outfitCount = 0,
    this.favoriteCount = 0,
    this.historyCount = 0,
    this.conflicts = 0,
    this.message,
  });

  const SyncResult.disabled()
    : status = SyncStatus.disabled,
      itemCount = 0,
      outfitCount = 0,
      favoriteCount = 0,
      historyCount = 0,
      conflicts = 0,
      message = null;

  factory SyncResult.success({
    int itemCount = 0,
    int outfitCount = 0,
    int favoriteCount = 0,
    int historyCount = 0,
    int conflicts = 0,
  }) {
    return SyncResult(
      status: SyncStatus.success,
      itemCount: itemCount,
      outfitCount: outfitCount,
      favoriteCount: favoriteCount,
      historyCount: historyCount,
      conflicts: conflicts,
    );
  }

  factory SyncResult.failed(String message) {
    return SyncResult(status: SyncStatus.failed, message: message);
  }

  final SyncStatus status;
  final int itemCount;
  final int outfitCount;
  final int favoriteCount;
  final int historyCount;
  final int conflicts;
  final String? message;

  bool get isSuccess => status == SyncStatus.success;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is SyncResult &&
          other.status == status &&
          other.itemCount == itemCount &&
          other.outfitCount == outfitCount &&
          other.favoriteCount == favoriteCount &&
          other.historyCount == historyCount &&
          other.conflicts == conflicts &&
          other.message == message;

  @override
  int get hashCode => Object.hash(
    status,
    itemCount,
    outfitCount,
    favoriteCount,
    historyCount,
    conflicts,
    message,
  );

  @override
  String toString() =>
      'SyncResult(status: ${status.name}, itemCount: $itemCount, '
      'outfitCount: $outfitCount, favoriteCount: $favoriteCount, '
      'historyCount: $historyCount, conflicts: $conflicts, '
      'message: $message)';
}
