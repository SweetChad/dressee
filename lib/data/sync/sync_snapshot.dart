import 'package:dressee/data/library/library.dart';
import 'package:dressee/domain/models/models.dart';

/// A complete, immutable view of the data that participates in sync.
class SyncSnapshot {
  SyncSnapshot({
    List<WardrobeItem> items = const <WardrobeItem>[],
    List<Outfit> outfits = const <Outfit>[],
    List<Outfit> favorites = const <Outfit>[],
    List<HistoryEntry> history = const <HistoryEntry>[],
    this.updatedAt,
  }) : items = List<WardrobeItem>.unmodifiable(items),
       outfits = List<Outfit>.unmodifiable(outfits),
       favorites = List<Outfit>.unmodifiable(favorites),
       history = List<HistoryEntry>.unmodifiable(history);

  final List<WardrobeItem> items;
  final List<Outfit> outfits;
  final List<Outfit> favorites;
  final List<HistoryEntry> history;
  final DateTime? updatedAt;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is SyncSnapshot &&
          _listEquals(other.items, items) &&
          _listEquals(other.outfits, outfits) &&
          _listEquals(other.favorites, favorites) &&
          _listEquals(other.history, history) &&
          other.updatedAt == updatedAt;

  @override
  int get hashCode => Object.hash(
    Object.hashAll(items),
    Object.hashAll(outfits),
    Object.hashAll(favorites),
    Object.hashAll(history),
    updatedAt,
  );

  @override
  String toString() =>
      'SyncSnapshot(items: ${items.length}, outfits: ${outfits.length}, '
      'favorites: ${favorites.length}, history: ${history.length}, '
      'updatedAt: ${updatedAt?.toIso8601String()})';
}

bool _listEquals<T>(List<T> a, List<T> b) {
  if (identical(a, b)) {
    return true;
  }
  if (a.length != b.length) {
    return false;
  }
  for (var index = 0; index < a.length; index++) {
    if (a[index] != b[index]) {
      return false;
    }
  }
  return true;
}
