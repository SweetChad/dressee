import 'package:dressee/data/data.dart';
import 'package:dressee/data/local/local.dart';
import 'package:dressee/domain/recommendation/outfit_feedback.dart';
import 'package:flutter_test/flutter_test.dart';

OutfitFeedback feedback({
  List<String> itemIds = const ['top', 'bottom', 'shoes'],
  OutfitVerdict verdict = OutfitVerdict.like,
  DateTime? updatedAt,
}) {
  return OutfitFeedback(
    itemIds: itemIds,
    verdict: verdict,
    updatedAt: updatedAt ?? DateTime.utc(2026, 12, 14, 12),
  );
}

void main() {
  group('OutfitFeedback', () {
    test('normalizes item ids and exposes an order-insensitive key', () {
      final a = feedback(itemIds: const ['top', 'bottom', 'shoes']);
      final b = feedback(itemIds: const ['shoes', 'top', 'bottom']);

      expect(a.itemIds, ['bottom', 'shoes', 'top']);
      expect(a.combinationKey, b.combinationKey);
      expect(a, b);
      expect(a.hashCode, b.hashCode);
      expect(() => a.itemIds.add('extra'), throwsUnsupportedError);
    });

    test('round-trips through JSON', () {
      final original = feedback(
        verdict: OutfitVerdict.dislike,
        updatedAt: DateTime.utc(2026, 12, 15, 8, 30),
      );

      final json = original.toJson();
      expect(json['verdict'], 'dislike');
      expect(json['itemIds'], ['bottom', 'shoes', 'top']);
      expect(json['updatedAt'], '2026-12-15T08:30:00.000Z');
      expect(OutfitFeedback.fromJson(json), original);
    });

    test('rejects empty and duplicate item ids', () {
      expect(
        () => feedback(itemIds: const []),
        throwsArgumentError,
      );
      expect(
        () => feedback(itemIds: const ['top', 'top']),
        throwsArgumentError,
      );
    });

    test('rejects an unknown verdict in JSON', () {
      final json = feedback().toJson()..['verdict'] = 'love';
      expect(() => OutfitFeedback.fromJson(json), throwsArgumentError);
    });
  });

  group('InMemoryPreferenceRepository', () {
    test('saves, overwrites and removes feedback by combination', () async {
      final repository = InMemoryPreferenceRepository();
      final first = feedback(updatedAt: DateTime.utc(2026, 12, 14, 12));
      final updated = feedback(
        itemIds: const ['shoes', 'bottom', 'top'],
        verdict: OutfitVerdict.dislike,
        updatedAt: DateTime.utc(2026, 12, 15, 12),
      );

      await repository.save(first);
      await repository.save(updated);

      final all = await repository.getAll();
      expect(all, [updated]);
      expect(() => all.add(first), throwsUnsupportedError);

      await repository.remove(const ['top', 'bottom', 'shoes']);
      expect(await repository.getAll(), isEmpty);
    });

    test('returns feedback sorted by update time then key', () async {
      final repository = InMemoryPreferenceRepository(
        initialFeedback: [
          feedback(
            itemIds: const ['top-b'],
            updatedAt: DateTime.utc(2026, 12, 15, 12),
          ),
          feedback(
            itemIds: const ['top-a'],
            updatedAt: DateTime.utc(2026, 12, 14, 12),
          ),
          feedback(
            itemIds: const ['top-c'],
            updatedAt: DateTime.utc(2026, 12, 15, 12),
          ),
        ],
      );

      final all = await repository.getAll();
      expect(all.map((entry) => entry.itemIds.single).toList(), [
        'top-a',
        'top-b',
        'top-c',
      ]);
    });

    test('removing a missing combination is a safe no-op', () async {
      final repository = InMemoryPreferenceRepository();
      await repository.remove(const ['top', 'bottom']);
      expect(await repository.getAll(), isEmpty);
    });
  });

  group('LocalPreferenceRepository', () {
    test('persists feedback across repository instances', () async {
      final storage = InMemoryLocalStorage();
      final first = LocalPreferenceRepository(storage: storage);
      final saved = feedback(
        verdict: OutfitVerdict.dislike,
        updatedAt: DateTime.utc(2026, 12, 14, 12),
      );

      await first.save(saved);

      final second = LocalPreferenceRepository(storage: storage);
      expect(await second.getAll(), [saved]);
      expect(
        await storage.read(LocalPreferenceRepository.storageKey),
        isNotNull,
      );
    });

    test('overwrites the verdict for the same combination', () async {
      final repository = LocalPreferenceRepository(
        storage: InMemoryLocalStorage(),
      );
      await repository.save(
        feedback(updatedAt: DateTime.utc(2026, 12, 14, 12)),
      );
      await repository.save(
        feedback(
          itemIds: const ['shoes', 'top', 'bottom'],
          verdict: OutfitVerdict.dislike,
          updatedAt: DateTime.utc(2026, 12, 15, 12),
        ),
      );

      final all = await repository.getAll();
      expect(all, hasLength(1));
      expect(all.single.verdict, OutfitVerdict.dislike);
      expect(all.single.itemIds, ['bottom', 'shoes', 'top']);
    });

    test('removes feedback and ignores missing combinations', () async {
      final repository = LocalPreferenceRepository(
        storage: InMemoryLocalStorage(),
      );
      await repository.save(feedback());
      await repository.remove(const ['top', 'bottom', 'shoes']);
      await repository.remove(const ['missing']);

      expect(await repository.getAll(), isEmpty);
    });

    test('reads corrupt storage as empty and rejects writes', () async {
      final storage = InMemoryLocalStorage();
      const raw = '{broken';
      await storage.write(LocalPreferenceRepository.storageKey, raw);
      final repository = LocalPreferenceRepository(storage: storage);

      expect(await repository.getAll(), isEmpty);

      await expectLater(
        repository.save(feedback()),
        throwsA(isA<LocalStorageReadOnlyException>()),
      );
      expect(await storage.read(LocalPreferenceRepository.storageKey), raw);
      expect(await repository.getAll(), isEmpty);
    });
  });
}
