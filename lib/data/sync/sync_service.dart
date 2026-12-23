import 'package:dressee/data/data.dart';
import 'package:dressee/data/library/library.dart';
import 'package:dressee/domain/models/models.dart';

import 'sync_backend.dart';
import 'sync_result.dart';
import 'sync_settings.dart';
import 'sync_snapshot.dart';

/// Optional synchronization with deterministic offline conflict resolution.
///
/// Sync is a no-op unless [SyncSettings.isActive] is true. When active the
/// service pulls a remote snapshot, unions it with the local repositories by
/// id, persists the merged data locally and pushes the merged snapshot back.
class SyncService {
  SyncService({
    required this.wardrobe,
    required this.outfits,
    required this.library,
    required this.backend,
    required this.settings,
  });

  final WardrobeRepository wardrobe;
  final OutfitRepository outfits;
  final LibraryRepository library;
  final SyncBackend backend;
  final SyncSettings settings;

  Future<SyncResult> sync() async {
    if (!settings.isActive) {
      return const SyncResult.disabled();
    }
    try {
      final remote = await backend.pull();
      final localItems = await wardrobe.getAll();
      final localOutfits = await outfits.getAll();
      final localFavorites = await library.getFavorites();
      final localHistory = await library.getHistory();

      final mergedItems = _mergeItems(localItems, remote.items);
      final mergedOutfits = _mergeOutfits(localOutfits, remote.outfits);
      final mergedFavorites = _mergeOutfits(localFavorites, remote.favorites);
      final mergedHistory = _mergeHistory(localHistory, remote.history);

      await _saveItems(mergedItems.value);
      await _saveOutfits(mergedOutfits.value);
      for (final favorite in mergedFavorites.value) {
        await library.addFavorite(favorite);
      }
      for (final entry in mergedHistory.value) {
        await library.addToHistory(entry.outfit, entry.shownAt);
      }

      final snapshot = SyncSnapshot(
        items: mergedItems.value,
        outfits: mergedOutfits.value,
        favorites: mergedFavorites.value,
        history: mergedHistory.value,
        updatedAt: _latestTimestamp(
          remote,
          mergedItems.value,
          mergedOutfits.value,
          mergedFavorites.value,
          mergedHistory.value,
        ),
      );
      await backend.push(snapshot);

      return SyncResult.success(
        itemCount: mergedItems.value.length,
        outfitCount: mergedOutfits.value.length,
        favoriteCount: mergedFavorites.value.length,
        historyCount: mergedHistory.value.length,
        conflicts:
            mergedItems.conflicts +
            mergedOutfits.conflicts +
            mergedFavorites.conflicts +
            mergedHistory.conflicts,
      );
    } on Object catch (error) {
      return SyncResult.failed(error.toString());
    }
  }

  Future<void> _saveItems(List<WardrobeItem> items) async {
    if (items.isEmpty) {
      return;
    }
    final repository = wardrobe;
    if (repository is BatchWardrobeRepository) {
      await (repository as BatchWardrobeRepository).saveMany(items);
      return;
    }
    for (final item in items) {
      await repository.save(item);
    }
  }

  Future<void> _saveOutfits(List<Outfit> outfits) async {
    if (outfits.isEmpty) {
      return;
    }
    final repository = this.outfits;
    if (repository is BatchOutfitRepository) {
      await (repository as BatchOutfitRepository).saveMany(outfits);
      return;
    }
    for (final outfit in outfits) {
      await repository.save(outfit);
    }
  }

  _Merge<WardrobeItem> _mergeItems(
    List<WardrobeItem> local,
    List<WardrobeItem> remote,
  ) {
    final byId = <String, WardrobeItem>{};
    var conflicts = 0;
    for (final item in local) {
      byId[item.id] = item;
    }
    for (final item in remote) {
      final existing = byId[item.id];
      if (existing == null) {
        byId[item.id] = item;
        continue;
      }
      if (existing == item) {
        continue;
      }
      conflicts++;
      byId[item.id] = _pickNewerItem(existing, item);
    }
    final merged = byId.values.toList()..sort(_compareItems);
    return _Merge<WardrobeItem>(
      List<WardrobeItem>.unmodifiable(merged),
      conflicts,
    );
  }

  _Merge<Outfit> _mergeOutfits(List<Outfit> local, List<Outfit> remote) {
    final byId = <String, Outfit>{};
    var conflicts = 0;
    for (final outfit in local) {
      byId[outfit.id] = outfit;
    }
    for (final outfit in remote) {
      final existing = byId[outfit.id];
      if (existing == null) {
        byId[outfit.id] = outfit;
        continue;
      }
      if (existing == outfit) {
        continue;
      }
      conflicts++;
      byId[outfit.id] = _pickNewerOutfit(existing, outfit);
    }
    final merged = byId.values.toList()..sort(_compareOutfits);
    return _Merge<Outfit>(List<Outfit>.unmodifiable(merged), conflicts);
  }

  _Merge<HistoryEntry> _mergeHistory(
    List<HistoryEntry> local,
    List<HistoryEntry> remote,
  ) {
    final byId = <String, HistoryEntry>{};
    var conflicts = 0;
    for (final entry in local) {
      byId[entry.outfit.id] = entry;
    }
    for (final entry in remote) {
      final existing = byId[entry.outfit.id];
      if (existing == null) {
        byId[entry.outfit.id] = entry;
        continue;
      }
      if (existing != entry) {
        conflicts++;
      }
      byId[entry.outfit.id] = _pickHistoryEntry(existing, entry);
    }
    final merged = byId.values.toList()..sort(_compareHistory);
    return _Merge<HistoryEntry>(
      List<HistoryEntry>.unmodifiable(merged),
      conflicts,
    );
  }

  WardrobeItem _pickNewerItem(WardrobeItem local, WardrobeItem remote) {
    final byDate = remote.createdAt.compareTo(local.createdAt);
    if (byDate != 0) {
      return byDate > 0 ? remote : local;
    }
    final comparison = remote.toJson().toString().compareTo(
      local.toJson().toString(),
    );
    return comparison > 0 ? remote : local;
  }

  Outfit _pickNewerOutfit(Outfit local, Outfit remote) {
    final byDate = remote.createdAt.compareTo(local.createdAt);
    if (byDate != 0) {
      return byDate > 0 ? remote : local;
    }
    if (local.favorite != remote.favorite) {
      return remote.favorite ? remote : local;
    }
    final localJson = local.toJson().toString();
    final remoteJson = remote.toJson().toString();
    final comparison = remoteJson.compareTo(localJson);
    return comparison > 0 ? remote : local;
  }

  HistoryEntry _pickHistoryEntry(HistoryEntry local, HistoryEntry remote) {
    final byDate = remote.shownAt.compareTo(local.shownAt);
    if (byDate != 0) {
      return byDate > 0 ? remote : local;
    }
    final byId = remote.outfit.id.compareTo(local.outfit.id);
    if (byId != 0) {
      return byId > 0 ? remote : local;
    }
    final comparison = remote.outfit.toJson().toString().compareTo(
      local.outfit.toJson().toString(),
    );
    return comparison > 0 ? remote : local;
  }

  int _compareItems(WardrobeItem a, WardrobeItem b) {
    final byDate = a.createdAt.compareTo(b.createdAt);
    return byDate != 0 ? byDate : a.id.compareTo(b.id);
  }

  int _compareOutfits(Outfit a, Outfit b) {
    final byDate = a.createdAt.compareTo(b.createdAt);
    return byDate != 0 ? byDate : a.id.compareTo(b.id);
  }

  int _compareHistory(HistoryEntry a, HistoryEntry b) {
    final byDate = b.shownAt.compareTo(a.shownAt);
    return byDate != 0 ? byDate : a.outfit.id.compareTo(b.outfit.id);
  }

  DateTime? _latestTimestamp(
    SyncSnapshot remote,
    List<WardrobeItem> items,
    List<Outfit> outfits,
    List<Outfit> favorites,
    List<HistoryEntry> history,
  ) {
    final candidates = <DateTime>[
      for (final item in items) item.createdAt,
      for (final outfit in outfits) outfit.createdAt,
      for (final favorite in favorites) favorite.createdAt,
      for (final entry in history) entry.shownAt,
      if (remote.updatedAt != null) remote.updatedAt!,
    ];
    if (candidates.isEmpty) {
      return null;
    }
    var latest = candidates.first;
    for (final candidate in candidates.skip(1)) {
      if (candidate.isAfter(latest)) {
        latest = candidate;
      }
    }
    return latest;
  }
}

class _Merge<T> {
  const _Merge(this.value, this.conflicts);

  final List<T> value;
  final int conflicts;
}
