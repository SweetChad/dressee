import 'package:dressee/domain/models/models.dart';

/// A single record of an outfit being shown at a point in time.
class HistoryEntry {
  const HistoryEntry({required this.outfit, required this.shownAt});

  final Outfit outfit;
  final DateTime shownAt;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is HistoryEntry &&
          other.outfit == outfit &&
          other.shownAt == shownAt;

  @override
  int get hashCode => Object.hash(outfit, shownAt);

  @override
  String toString() =>
      'HistoryEntry(outfit: ${outfit.id}, shownAt: ${shownAt.toIso8601String()})';
}

/// Read/write access to the user's favorites and viewing history.
abstract interface class LibraryRepository {
  Future<List<Outfit>> getFavorites();

  Future<bool> isFavorite(String outfitId);

  Future<void> addFavorite(Outfit outfit);

  Future<void> removeFavorite(String outfitId);

  Future<List<HistoryEntry>> getHistory();

  /// Records [outfit] as shown at [shownAt], replacing any prior entry for
  /// the same outfit id.
  Future<void> addToHistory(Outfit outfit, DateTime shownAt);

  Future<void> clearHistory();
}
