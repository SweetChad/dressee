import 'package:dressee/domain/models/models.dart';

import '../repositories/outfit_repository.dart';

/// In-memory [OutfitRepository] backed by a map keyed by outfit id.
class InMemoryOutfitRepository implements OutfitRepository, BatchOutfitRepository {
  InMemoryOutfitRepository({
    Iterable<Outfit> initialOutfits = const <Outfit>[],
  }) {
    for (final outfit in initialOutfits) {
      _outfits[outfit.id] = outfit;
    }
  }

  final Map<String, Outfit> _outfits = <String, Outfit>{};

  @override
  Future<List<Outfit>> getAll() async {
    final sorted = _outfits.values.toList()
      ..sort((a, b) {
        final byDate = a.createdAt.compareTo(b.createdAt);
        return byDate != 0 ? byDate : a.id.compareTo(b.id);
      });
    return List<Outfit>.unmodifiable(sorted);
  }

  @override
  Future<Outfit?> getById(String id) async => _outfits[id];

  @override
  Future<void> save(Outfit outfit) async {
    _outfits[outfit.id] = outfit;
  }

  @override
  Future<void> delete(String id) async {
    _outfits.remove(id);
  }

  @override
  Future<void> markShown(String id, DateTime shownAt) async {
    final outfit = _outfits[id];
    if (outfit == null) {
      throw StateError('Outfit with id "$id" was not found');
    }
    _outfits[id] = outfit.copyWith(lastShownAt: shownAt);
  }

  @override
  Future<void> markManyShown(Iterable<String> ids, DateTime shownAt) async {
    for (final id in ids.toSet()) {
      final outfit = _outfits[id];
      if (outfit == null) {
        continue;
      }
      _outfits[id] = outfit.copyWith(lastShownAt: shownAt);
    }
  }

  @override
  Future<void> saveMany(Iterable<Outfit> outfits) async {
    for (final outfit in outfits) {
      _outfits[outfit.id] = outfit;
    }
  }
}
