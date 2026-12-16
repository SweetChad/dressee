import 'dart:convert';

import 'package:dressee/domain/models/models.dart';

import '../repositories/wardrobe_repository.dart';
import 'local_storage.dart';
import 'local_write_queue.dart';

/// A [WardrobeRepository] that keeps a JSON array of items in [LocalStorage].
///
/// Every method loads the current snapshot, mutates it and writes it back, so
/// separate instances over the same storage observe each other's writes and
/// survive an application restart.
class LocalWardrobeRepository implements WardrobeRepository {
  LocalWardrobeRepository({required this.storage});

  static const String storageKey = 'dressee.wardrobe.v1';

  final LocalStorage storage;

  @override
  Future<List<WardrobeItem>> getAll() {
    return runLocalWrite(storage, storageKey, () async {
      final items = await _load();
      final sorted = items.values.toList()
        ..sort((a, b) {
          final byDate = a.createdAt.compareTo(b.createdAt);
          return byDate != 0 ? byDate : a.id.compareTo(b.id);
        });
      return List<WardrobeItem>.unmodifiable(sorted);
    });
  }

  @override
  Future<WardrobeItem?> getById(String id) {
    return runLocalWrite(storage, storageKey, () async {
      return (await _load())[id];
    });
  }

  @override
  Future<void> save(WardrobeItem item) {
    return runLocalWrite(storage, storageKey, () async {
      final items = await _load();
      items[item.id] = item;
      await _persist(items);
    });
  }

  @override
  Future<void> delete(String id) {
    return runLocalWrite(storage, storageKey, () async {
      final items = await _load();
      if (items.remove(id) == null) {
        return;
      }
      await _persist(items);
    });
  }

  Future<Map<String, WardrobeItem>> _load() async {
    final raw = await storage.read(storageKey);
    if (raw == null) {
      return <String, WardrobeItem>{};
    }
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! List) {
        return <String, WardrobeItem>{};
      }
      final items = <String, WardrobeItem>{};
      for (final element in decoded) {
        if (element is! Map) {
          return <String, WardrobeItem>{};
        }
        final item = WardrobeItem.fromJson(
          Map<String, dynamic>.from(element),
        );
        items[item.id] = item;
      }
      return items;
    } catch (_) {
      return <String, WardrobeItem>{};
    }
  }

  Future<void> _persist(Map<String, WardrobeItem> items) async {
    final encoded = jsonEncode(
      items.values.map((item) => item.toJson()).toList(),
    );
    await storage.write(storageKey, encoded);
  }
}
