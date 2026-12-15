import 'dart:io';

import 'package:dressee/domain/models/models.dart';
import 'package:dressee/services/references/reference_image.dart';
import 'package:dressee/services/references/stock_reference_provider.dart';
import 'package:dressee/services/references/stub_reference_api.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  OutfitContext context({
    Season season = Season.summer,
    Weather weather = Weather.sunny,
    DayPart dayPart = DayPart.day,
  }) {
    return OutfitContext(season: season, weather: weather, dayPart: dayPart);
  }

  WardrobeItem buildItem({
    String id = 'item-1',
    ItemCategory category = ItemCategory.top,
  }) {
    return WardrobeItem(
      id: id,
      name: 'Item $id',
      category: category,
      colors: const ['#1C1B1A'],
      seasons: const {Season.summer},
      formality: Formality.casual,
      pattern: Pattern.solid,
      createdAt: DateTime.utc(2026, 12, 15),
    );
  }

  Outfit buildOutfit({
    String name = 'Летний лук',
    List<WardrobeItem>? items,
    OutfitContext? outfitContext,
  }) {
    final actualItems = items ?? [buildItem()];
    return Outfit(
      id: 'outfit-1',
      name: name,
      itemIds: actualItems.map((item) => item.id).toList(),
      context: outfitContext ?? context(),
      createdAt: DateTime.utc(2026, 12, 15),
    );
  }

  StockReferenceProvider providerFor({
    required Outfit outfit,
    required List<WardrobeItem> items,
    required OutfitContext outfitContext,
    List<Map<String, dynamic>> results = const [],
    int limit = 6,
    Object? error,
  }) {
    final probe = StockReferenceProvider(api: StubReferenceApi());
    final query = probe.buildQuery(
      outfit: outfit,
      items: items,
      context: outfitContext,
    );
    return StockReferenceProvider(
      api: StubReferenceApi(
        responses: {query: results},
        error: error,
      ),
      limit: limit,
    );
  }

  group('ReferenceImage', () {
    test('creates an instance with provided values', () {
      final image = ReferenceImage(
        id: 'abc',
        url: 'https://images.example.com/a.jpg',
        thumbnailUrl: 'https://images.example.com/a-small.jpg',
        photographer: 'Jane Doe',
        source: 'unsplash',
        license: 'Unsplash License',
        pageUrl: 'https://example.com/photos/abc',
      );

      expect(image.id, 'abc');
      expect(image.url, 'https://images.example.com/a.jpg');
      expect(image.thumbnailUrl, 'https://images.example.com/a-small.jpg');
      expect(image.photographer, 'Jane Doe');
      expect(image.source, 'unsplash');
      expect(image.license, 'Unsplash License');
      expect(image.pageUrl, 'https://example.com/photos/abc');
    });

    test('allows optional fields to be null', () {
      final image = ReferenceImage(
        id: 'abc',
        url: 'http://images.example.com/a.jpg',
        source: 'stock',
      );

      expect(image.thumbnailUrl, isNull);
      expect(image.photographer, isNull);
      expect(image.license, isNull);
      expect(image.pageUrl, isNull);
    });

    test('rejects empty id, url and source', () {
      expect(
        () => ReferenceImage(
          id: '',
          url: 'https://x.test/a.jpg',
          source: 'stock',
        ),
        throwsArgumentError,
      );
      expect(
        () => ReferenceImage(id: 'a', url: '', source: 'stock'),
        throwsArgumentError,
      );
      expect(
        () => ReferenceImage(
          id: 'a',
          url: 'https://x.test/a.jpg',
          source: ' ',
        ),
        throwsArgumentError,
      );
    });

    test('rejects urls that are not http(s)', () {
      for (final url in ['ftp://x.test/a.jpg', 'images/a.jpg', '//x.test/a']) {
        expect(
          () => ReferenceImage(id: 'a', url: url, source: 'stock'),
          throwsArgumentError,
          reason: 'url $url should be rejected',
        );
      }
    });

    test('has value equality, matching hashCode and readable toString', () {
      final a = ReferenceImage(
        id: 'abc',
        url: 'https://x.test/a.jpg',
        source: 'stock',
        license: 'Stock license',
      );
      final b = ReferenceImage(
        id: 'abc',
        url: 'https://x.test/a.jpg',
        source: 'stock',
        license: 'Stock license',
      );
      final c = ReferenceImage(
        id: 'abc',
        url: 'https://x.test/b.jpg',
        source: 'stock',
      );

      expect(a, b);
      expect(a.hashCode, b.hashCode);
      expect(a, isNot(c));
      expect(a.toString(), contains('abc'));
    });
  });

  group('StockReferenceProvider.buildQuery', () {
    test('includes outfit name, categories and context names', () {
      final items = [
        buildItem(id: 'item-1', category: ItemCategory.top),
        buildItem(id: 'item-2', category: ItemCategory.bottom),
        buildItem(id: 'item-3', category: ItemCategory.shoes),
      ];
      final outfit = buildOutfit(name: 'Вечерний лук', items: items);
      final outfitContext = context(
        season: Season.autumn,
        weather: Weather.rain,
        dayPart: DayPart.evening,
      );
      final provider = StockReferenceProvider(api: StubReferenceApi());

      final query = provider.buildQuery(
        outfit: outfit,
        items: items,
        context: outfitContext,
      );

      expect(query, contains('Вечерний лук'));
      expect(query, contains('top'));
      expect(query, contains('bottom'));
      expect(query, contains('shoes'));
      expect(query, contains('autumn'));
      expect(query, contains('rain'));
      expect(query, contains('evening'));
    });

    test('is deterministic and removes duplicates', () {
      final items = [
        buildItem(id: 'item-1', category: ItemCategory.top),
        buildItem(id: 'item-2', category: ItemCategory.top),
      ];
      final outfit = buildOutfit(name: 'top', items: items);
      final provider = StockReferenceProvider(api: StubReferenceApi());

      final first = provider.buildQuery(
        outfit: outfit,
        items: items,
        context: context(),
      );
      final second = provider.buildQuery(
        outfit: outfit,
        items: items,
        context: context(),
      );

      expect(first, second);
      final tokens = first.split(' ');
      expect(tokens.toSet().length, tokens.length);
      expect(tokens.where((token) => token == 'top').length, 1);
    });
  });

  group('StockReferenceProvider.findForOutfit', () {
    test('maps Unsplash-like entries into reference images', () async {
      final items = [buildItem()];
      final outfitContext = context();
      final outfit = buildOutfit(items: items);
      final provider = providerFor(
        outfit: outfit,
        items: items,
        outfitContext: outfitContext,
        results: [
          {
            'id': 'abc123',
            'urls': {
              'regular': 'https://images.example.com/regular.jpg',
              'small': 'https://images.example.com/small.jpg',
            },
            'user': {'name': 'Jane Doe'},
            'links': {'html': 'https://example.com/photos/abc123'},
            'source': 'unsplash',
            'license': 'Unsplash License',
          },
        ],
      );

      final images = await provider.findForOutfit(
        outfit: outfit,
        items: items,
        context: outfitContext,
      );

      expect(images, hasLength(1));
      final image = images.single;
      expect(image.id, 'abc123');
      expect(image.url, 'https://images.example.com/regular.jpg');
      expect(image.thumbnailUrl, 'https://images.example.com/small.jpg');
      expect(image.photographer, 'Jane Doe');
      expect(image.source, 'unsplash');
      expect(image.license, 'Unsplash License');
      expect(image.pageUrl, 'https://example.com/photos/abc123');
    });

    test('maps Pexels-like flat entries and applies defaults', () async {
      final items = [buildItem()];
      final outfitContext = context();
      final outfit = buildOutfit(items: items);
      final provider = providerFor(
        outfit: outfit,
        items: items,
        outfitContext: outfitContext,
        results: [
          {
            'id': 'pex-1',
            'url': 'https://images.example.com/pexels.jpg',
            'thumb': 'https://images.example.com/pexels-thumb.jpg',
            'photographer': 'John Smith',
            'pageUrl': 'https://example.com/pexels/1',
          },
        ],
      );

      final images = await provider.findForOutfit(
        outfit: outfit,
        items: items,
        context: outfitContext,
      );

      expect(images, hasLength(1));
      final image = images.single;
      expect(image.id, 'pex-1');
      expect(image.url, 'https://images.example.com/pexels.jpg');
      expect(image.thumbnailUrl, 'https://images.example.com/pexels-thumb.jpg');
      expect(image.photographer, 'John Smith');
      expect(image.source, 'stock');
      expect(image.license, 'Stock license');
      expect(image.pageUrl, 'https://example.com/pexels/1');
    });

    test('falls back to slug and nested url variants', () async {
      final items = [buildItem()];
      final outfitContext = context();
      final outfit = buildOutfit(items: items);
      final provider = providerFor(
        outfit: outfit,
        items: items,
        outfitContext: outfitContext,
        results: [
          {
            'slug': 'slug-1',
            'urls': {
              'regular': 'https://images.example.com/regular.jpg',
              'thumb': 'https://images.example.com/thumb.jpg',
            },
          },
        ],
      );

      final images = await provider.findForOutfit(
        outfit: outfit,
        items: items,
        context: outfitContext,
      );

      expect(images, hasLength(1));
      expect(images.single.id, 'slug-1');
      expect(images.single.thumbnailUrl, 'https://images.example.com/thumb.jpg');
    });

    test('skips malformed entries', () async {
      final items = [buildItem()];
      final outfitContext = context();
      final outfit = buildOutfit(items: items);
      final provider = providerFor(
        outfit: outfit,
        items: items,
        outfitContext: outfitContext,
        results: [
          {'url': 'https://images.example.com/no-id.jpg'},
          {'id': 'no-url'},
          {'id': 'bad-url', 'url': 'ftp://images.example.com/bad.jpg'},
          {'id': 42, 'url': 'https://images.example.com/bad-id.jpg'},
          {'id': '  ', 'url': 'https://images.example.com/blank-id.jpg'},
          {'id': 'ok', 'url': 'https://images.example.com/ok.jpg'},
        ],
      );

      final images = await provider.findForOutfit(
        outfit: outfit,
        items: items,
        context: outfitContext,
      );

      expect(images, hasLength(1));
      expect(images.single.id, 'ok');
    });

    test('deduplicates entries by id, keeping the first', () async {
      final items = [buildItem()];
      final outfitContext = context();
      final outfit = buildOutfit(items: items);
      final provider = providerFor(
        outfit: outfit,
        items: items,
        outfitContext: outfitContext,
        results: [
          {'id': 'dup', 'url': 'https://images.example.com/first.jpg'},
          {'id': 'dup', 'url': 'https://images.example.com/second.jpg'},
          {'id': 'other', 'url': 'https://images.example.com/other.jpg'},
        ],
      );

      final images = await provider.findForOutfit(
        outfit: outfit,
        items: items,
        context: outfitContext,
      );

      expect(images.map((image) => image.id), ['dup', 'other']);
      expect(images.first.url, 'https://images.example.com/first.jpg');
    });

    test('caps results at the configured limit', () async {
      final items = [buildItem()];
      final outfitContext = context();
      final outfit = buildOutfit(items: items);
      final provider = providerFor(
        outfit: outfit,
        items: items,
        outfitContext: outfitContext,
        limit: 2,
        results: [
          {'id': 'a', 'url': 'https://images.example.com/a.jpg'},
          {'id': 'b', 'url': 'https://images.example.com/b.jpg'},
          {'id': 'c', 'url': 'https://images.example.com/c.jpg'},
        ],
      );

      final images = await provider.findForOutfit(
        outfit: outfit,
        items: items,
        context: outfitContext,
      );

      expect(images.map((image) => image.id), ['a', 'b']);
    });

    test('returns an empty list when the API throws', () async {
      final items = [buildItem()];
      final outfitContext = context();
      final outfit = buildOutfit(items: items);
      final provider = providerFor(
        outfit: outfit,
        items: items,
        outfitContext: outfitContext,
        error: StateError('network down'),
      );

      final images = await provider.findForOutfit(
        outfit: outfit,
        items: items,
        context: outfitContext,
      );

      expect(images, isEmpty);
    });

    test('every returned image has a valid id and url', () async {
      final items = [buildItem()];
      final outfitContext = context();
      final outfit = buildOutfit(items: items);
      final provider = providerFor(
        outfit: outfit,
        items: items,
        outfitContext: outfitContext,
        results: [
          {'id': 'a', 'url': 'https://images.example.com/a.jpg'},
          {'id': '', 'url': 'https://images.example.com/empty.jpg'},
          {'id': 'b', 'url': 'https://images.example.com/b.jpg'},
          {'id': 'c', 'url': 'not-a-url'},
        ],
      );

      final images = await provider.findForOutfit(
        outfit: outfit,
        items: items,
        context: outfitContext,
      );

      expect(images, isNotEmpty);
      for (final image in images) {
        expect(image.id.trim(), isNotEmpty);
        expect(
          image.url.startsWith('http://') || image.url.startsWith('https://'),
          isTrue,
          reason: 'url ${image.url} should be absolute http(s)',
        );
      }
    });
  });

  group('library imports', () {
    test('reference service files do not import Flutter', () {
      final directory = Directory('lib/services/references');
      final files = directory
          .listSync()
          .whereType<File>()
          .where((file) => file.path.endsWith('.dart'))
          .toList();

      expect(files, isNotEmpty);
      for (final file in files) {
        final contents = file.readAsStringSync();
        expect(
          contents.contains('package:flutter/'),
          isFalse,
          reason: '${file.path} must not import Flutter',
        );
      }
    });
  });
}
