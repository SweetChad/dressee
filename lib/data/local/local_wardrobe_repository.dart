import 'dart:convert';

import 'package:dressee/domain/models/models.dart';

import '../repositories/wardrobe_repository.dart';
import 'local_data_changes.dart';
import 'local_data_migrations.dart';
import 'local_storage.dart';
import 'local_storage_keys.dart';
import 'local_write_queue.dart';

/// A [WardrobeRepository] that keeps a JSON array of items in [LocalStorage].
///
/// Every method loads the current snapshot, mutates it and writes it back, so
/// separate instances over the same storage observe each other's writes and
/// survive an application restart.
class LocalWardrobeRepository
    implements WardrobeRepository, BatchWardrobeRepository {
  LocalWardrobeRepository({
    required this.storage,
    this.schemaNotices,
    this.changes,
  });

  static const String storageKey = LocalStorageKeys.wardrobe;

  final LocalStorage storage;
  final SchemaVersionNotifier? schemaNotices;
  final LocalDataChanges? changes;

  @override
  Future<List<WardrobeItem>> getAll() {
    return runLocalWrite(storage, storageKey, () async {
      final data = await _load();
      final sorted = data.items.values.toList()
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
      return (await _load()).items[id];
    });
  }

  @override
  Future<void> save(WardrobeItem item) {
    return runLocalWrite(storage, storageKey, () async {
      final data = await _load();
      data.items[item.id] = item;
      await _persist(data);
    });
  }

  @override
  Future<void> saveMany(Iterable<WardrobeItem> items) {
    final batch = items.toList(growable: false);
    if (batch.isEmpty) {
      return Future<void>.value();
    }
    return runLocalWrite(storage, storageKey, () async {
      final data = await _load();
      for (final item in batch) {
        data.items[item.id] = item;
      }
      await _persist(data);
    });
  }

  @override
  Future<void> delete(String id) {
    return runLocalWrite(storage, storageKey, () async {
      final data = await _load();
      if (data.items.remove(id) == null) {
        return;
      }
      data.rawRecords.remove(id);
      await _persist(data);
    });
  }

  Future<_WardrobeData> _load() async {
    try {
      final decoded = await LocalDataMigrations.loadCurrent(
        storage: storage,
        key: storageKey,
        listDataset: true,
        migrations: LocalDataMigrations.listMigrations,
        notifier: schemaNotices,
      );
      if (decoded == null) {
        return _WardrobeData();
      }
      final rawItems = decoded[LocalDataMigrations.itemsField];
      if (rawItems is! List) {
        return _WardrobeData();
      }
      final data = _WardrobeData();
      for (final element in rawItems) {
        if (element is! Map) {
          return _WardrobeData();
        }
        final raw = Map<String, dynamic>.from(element);
        final item = WardrobeItem.fromJson(raw);
        data.items[item.id] = item;
        data.rawRecords[item.id] = raw;
      }
      return data;
    } on UnsupportedSchemaVersionException {
      rethrow;
    } on Object catch (_) {
      return _WardrobeData();
    }
  }

  Future<void> _persist(_WardrobeData data) async {
    final records = data.items.values
        .map((item) {
          final raw = data.rawRecords[item.id];
          final json = item.toJson();
          return raw == null ? json : <String, dynamic>{...raw, ...json};
        })
        .toList(growable: false);
    final encoded = jsonEncode(<String, dynamic>{
      LocalDataMigrations.versionField: LocalDataMigrations.currentVersion,
      LocalDataMigrations.itemsField: records,
    });
    await storage.write(storageKey, encoded);
    changes?.notifyChanged();
  }
}

class _WardrobeData {
  final Map<String, WardrobeItem> items = <String, WardrobeItem>{};
  final Map<String, Map<String, dynamic>> rawRecords =
      <String, Map<String, dynamic>>{};
}
