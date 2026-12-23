import '../models/models.dart';

const Object _unset = Object();

/// Sort order for the wardrobe catalogue.
enum WardrobeSort { newest, name }

/// Search, filters and sort order applied to already loaded wardrobe items.
class WardrobeQuery {
  const WardrobeQuery({
    this.search = '',
    this.category,
    this.season,
    this.color,
    this.sort = WardrobeSort.newest,
  });

  final String search;
  final ItemCategory? category;
  final Season? season;
  final String? color;
  final WardrobeSort sort;

  bool get hasActiveFilters =>
      category != null || season != null || color != null;

  bool get isActive => search.trim().isNotEmpty || hasActiveFilters;

  WardrobeQuery copyWith({
    String? search,
    Object? category = _unset,
    Object? season = _unset,
    Object? color = _unset,
    WardrobeSort? sort,
  }) {
    return WardrobeQuery(
      search: search ?? this.search,
      category: identical(category, _unset)
          ? this.category
          : category as ItemCategory?,
      season: identical(season, _unset) ? this.season : season as Season?,
      color: identical(color, _unset) ? this.color : color as String?,
      sort: sort ?? this.sort,
    );
  }

  /// Returns matching items in the requested order without mutating [items].
  List<WardrobeItem> apply(Iterable<WardrobeItem> items) {
    final normalizedSearch = _normalizeText(search);
    final normalizedColor = color?.trim().toUpperCase();
    final result = items.where((item) {
      if (normalizedSearch.isNotEmpty &&
          !_normalizeText(item.name).contains(normalizedSearch)) {
        return false;
      }
      if (category != null && item.category != category) {
        return false;
      }
      if (season != null && !item.seasons.contains(season)) {
        return false;
      }
      if (normalizedColor != null &&
          !item.colors.any(
            (itemColor) => itemColor.trim().toUpperCase() == normalizedColor,
          )) {
        return false;
      }
      return true;
    }).toList();

    result.sort((a, b) {
      if (sort == WardrobeSort.name) {
        final byName = a.name.toLowerCase().compareTo(b.name.toLowerCase());
        if (byName != 0) {
          return byName;
        }
      } else {
        final byDate = b.createdAt.compareTo(a.createdAt);
        if (byDate != 0) {
          return byDate;
        }
      }
      return a.id.compareTo(b.id);
    });
    return List<WardrobeItem>.unmodifiable(result);
  }

  static String _normalizeText(String value) =>
      value.trim().toLowerCase().replaceAll('ё', 'е');
}
