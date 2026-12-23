import 'package:dressee/domain/models/models.dart';

import 'reference_api.dart';
import 'reference_image.dart';

/// Finds licensed stock photos that can serve as visual references for looks.
///
/// The provider never throws: any API failure degrades to an empty list and
/// malformed entries are dropped, so the UI can simply hide the block.
class StockReferenceProvider {
  StockReferenceProvider({required this.api, this.limit = 6});

  final ReferenceApi api;
  final int limit;

  /// Builds a stable search query from the outfit, its items and context.
  ///
  /// Tokens keep insertion order and duplicates are removed, so identical
  /// inputs always produce identical queries.
  String buildQuery({
    required Outfit outfit,
    required List<WardrobeItem> items,
    required OutfitContext context,
  }) {
    final tokens = <String>[];
    final seen = <String>{};

    void add(String? value) {
      final trimmed = value?.trim();
      if (trimmed == null || trimmed.isEmpty) {
        return;
      }
      if (seen.add(trimmed)) {
        tokens.add(trimmed);
      }
    }

    add(outfit.name);
    for (final item in items) {
      add(item.category.name);
    }
    add(context.season.name);
    add(context.weather.name);
    add(context.dayPart.name);

    return tokens.join(' ');
  }

  /// Searches the stock API for references matching the outfit.
  Future<List<ReferenceImage>> findForOutfit({
    required Outfit outfit,
    required List<WardrobeItem> items,
    required OutfitContext context,
  }) async {
    final query = buildQuery(
      outfit: outfit,
      items: items,
      context: context,
    );

    List<Map<String, dynamic>> entries;
    try {
      entries = await api.search(query);
    } on Object catch (_) {
      return <ReferenceImage>[];
    }

    final seen = <String>{};
    final result = <ReferenceImage>[];
    for (final entry in entries) {
      if (result.length >= limit) {
        break;
      }
      final image = _mapEntry(entry);
      if (image == null) {
        continue;
      }
      if (!seen.add(image.id)) {
        continue;
      }
      result.add(image);
    }
    return result;
  }

  ReferenceImage? _mapEntry(Map<String, dynamic> json) {
    final id = _readString(json['id']) ?? _readString(json['slug']);
    final url = _readNested(json, 'urls', 'regular') ?? _readString(json['url']);
    if (id == null || url == null) {
      return null;
    }

    final thumbnailUrl =
        _readNested(json, 'urls', 'small') ??
        _readNested(json, 'urls', 'thumb') ??
        _readString(json['thumb']);
    final photographer =
        _readNested(json, 'user', 'name') ?? _readString(json['photographer']);
    final pageUrl =
        _readNested(json, 'links', 'html') ?? _readString(json['pageUrl']);

    try {
      return ReferenceImage(
        id: id,
        url: url,
        thumbnailUrl: thumbnailUrl,
        photographer: photographer,
        source: _readString(json['source']) ?? 'stock',
        license: _readString(json['license']) ?? 'Stock license',
        pageUrl: pageUrl,
      );
    } on ArgumentError {
      return null;
    }
  }

  String? _readString(Object? value) {
    if (value is String && value.trim().isNotEmpty) {
      return value;
    }
    return null;
  }

  String? _readNested(Map<String, dynamic> json, String parent, String key) {
    final nested = json[parent];
    if (nested is Map) {
      return _readString(nested[key]);
    }
    return null;
  }
}
