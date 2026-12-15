import 'package:dressee/domain/models/models.dart';

import 'library_repository.dart';

/// In-memory [LibraryRepository] backed by maps keyed by outfit id.
class InMemoryLibraryRepository implements LibraryRepository {
  InMemoryLibraryRepository({
    Iterable<Outfit> initialFavorites = const <Outfit>[],
    Iterable<HistoryEntry> initialHistory = const <HistoryEntry>[],
  }) {
    for (final outfit in initialFavorites) {
      _favorites[outfit.id] = outfit;
    }
    for (final entry in initialHistory) {
      _history[entry.outfit.id] = entry;
    }
  }

  final Map<String, Outfit> _favorites = <String, Outfit>{};
  final Map<String, HistoryEntry> _history = <String, HistoryEntry>{};

  @override
  Future<List<Outfit>> getFavorites() async {
    final sorted = _favorites.values.toList()
      ..sort((a, b) {
        final byDate = a.createdAt.compareTo(b.createdAt);
        return byDate != 0 ? byDate : a.id.compareTo(b.id);
      });
    return List<Outfit>.unmodifiable(sorted);
  }

  @override
  Future<bool> isFavorite(String outfitId) async =>
      _favorites.containsKey(outfitId);

  @override
  Future<void> addFavorite(Outfit outfit) async {
    _favorites[outfit.id] = outfit;
  }

  @override
  Future<void> removeFavorite(String outfitId) async {
    _favorites.remove(outfitId);
  }

  @override
  Future<List<HistoryEntry>> getHistory() async {
    final sorted = _history.values.toList()
      ..sort((a, b) {
        final byDate = b.shownAt.compareTo(a.shownAt);
        return byDate != 0 ? byDate : a.outfit.id.compareTo(b.outfit.id);
      });
    return List<HistoryEntry>.unmodifiable(sorted);
  }

  @override
  Future<void> addToHistory(Outfit outfit, DateTime shownAt) async {
    _history[outfit.id] = HistoryEntry(outfit: outfit, shownAt: shownAt);
  }

  @override
  Future<void> clearHistory() async {
    _history.clear();
  }
}
