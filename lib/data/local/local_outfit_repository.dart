import 'dart:convert';

import 'package:dressee/domain/models/models.dart';

import '../repositories/outfit_repository.dart';
import 'local_storage.dart';
import 'local_write_queue.dart';

/// An [OutfitRepository] that keeps a JSON array of outfits in [LocalStorage].
///
/// Every method loads the current snapshot, mutates it and writes it back, so
/// separate instances over the same storage observe each other's writes and
/// survive an application restart.
class LocalOutfitRepository implements OutfitRepository {
  LocalOutfitRepository({required this.storage});

  static const String storageKey = 'dressee.outfits.v1';

  final LocalStorage storage;

  @override
  Future<List<Outfit>> getAll() {
    return runLocalWrite(storage, storageKey, () async {
      final outfits = await _load();
      final sorted = outfits.values.toList()
        ..sort((a, b) {
          final byDate = a.createdAt.compareTo(b.createdAt);
          return byDate != 0 ? byDate : a.id.compareTo(b.id);
        });
      return List<Outfit>.unmodifiable(sorted);
    });
  }

  @override
  Future<Outfit?> getById(String id) {
    return runLocalWrite(storage, storageKey, () async {
      return (await _load())[id];
    });
  }

  @override
  Future<void> save(Outfit outfit) {
    return runLocalWrite(storage, storageKey, () async {
      final outfits = await _load();
      outfits[outfit.id] = outfit;
      await _persist(outfits);
    });
  }

  @override
  Future<void> delete(String id) {
    return runLocalWrite(storage, storageKey, () async {
      final outfits = await _load();
      if (outfits.remove(id) == null) {
        return;
      }
      await _persist(outfits);
    });
  }

  @override
  Future<void> markShown(String id, DateTime shownAt) {
    return runLocalWrite(storage, storageKey, () async {
      final outfits = await _load();
      final outfit = outfits[id];
      if (outfit == null) {
        throw StateError('Outfit with id "$id" was not found');
      }
      outfits[id] = outfit.copyWith(lastShownAt: shownAt);
      await _persist(outfits);
    });
  }

  Future<Map<String, Outfit>> _load() async {
    final raw = await storage.read(storageKey);
    if (raw == null) {
      return <String, Outfit>{};
    }
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! List) {
        return <String, Outfit>{};
      }
      final outfits = <String, Outfit>{};
      for (final element in decoded) {
        if (element is! Map) {
          return <String, Outfit>{};
        }
        final outfit = Outfit.fromJson(Map<String, dynamic>.from(element));
        outfits[outfit.id] = outfit;
      }
      return outfits;
    } catch (_) {
      return <String, Outfit>{};
    }
  }

  Future<void> _persist(Map<String, Outfit> outfits) async {
    final encoded = jsonEncode(
      outfits.values.map((outfit) => outfit.toJson()).toList(),
    );
    await storage.write(storageKey, encoded);
  }
}
