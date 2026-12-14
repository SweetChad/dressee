import 'enums.dart';
import 'json_utils.dart';

final RegExp _hexColorPattern = RegExp(r'^#[0-9A-Fa-f]{6}$');
const Object _unset = Object();

/// A single garment in the wardrobe.
class WardrobeItem {
  WardrobeItem({
    required this.id,
    required this.name,
    required this.category,
    required List<String> colors,
    required Set<Season> seasons,
    required this.formality,
    required this.pattern,
    this.photoPath,
    required this.createdAt,
    List<String> tags = const <String>[],
  }) : colors = List<String>.unmodifiable(colors),
       seasons = Set<Season>.unmodifiable(seasons),
       tags = List<String>.unmodifiable(tags) {
    _validate();
  }

  factory WardrobeItem.fromJson(Map<String, dynamic> json) {
    return WardrobeItem(
      id: requireString(json['id'], 'id'),
      name: requireString(json['name'], 'name'),
      category: enumFromName(ItemCategory.values, json['category'], 'category'),
      colors: requireStringList(json['colors'], 'colors'),
      seasons: requireStringList(json['seasons'], 'seasons')
          .map((season) => enumFromName(Season.values, season, 'season'))
          .toSet(),
      formality: enumFromName(Formality.values, json['formality'], 'formality'),
      pattern: enumFromName(Pattern.values, json['pattern'], 'pattern'),
      photoPath: optionalString(json['photoPath'], 'photoPath'),
      createdAt: requireDateTime(json['createdAt'], 'createdAt'),
      tags: json['tags'] == null
          ? const <String>[]
          : requireStringList(json['tags'], 'tags'),
    );
  }

  final String id;
  final String name;
  final ItemCategory category;
  final List<String> colors;
  final Set<Season> seasons;
  final Formality formality;
  final Pattern pattern;
  final String? photoPath;
  final DateTime createdAt;
  final List<String> tags;

  WardrobeItem copyWith({
    String? id,
    String? name,
    ItemCategory? category,
    List<String>? colors,
    Set<Season>? seasons,
    Formality? formality,
    Pattern? pattern,
    Object? photoPath = _unset,
    DateTime? createdAt,
    List<String>? tags,
  }) {
    return WardrobeItem(
      id: id ?? this.id,
      name: name ?? this.name,
      category: category ?? this.category,
      colors: colors ?? this.colors,
      seasons: seasons ?? this.seasons,
      formality: formality ?? this.formality,
      pattern: pattern ?? this.pattern,
      photoPath: identical(photoPath, _unset)
          ? this.photoPath
          : photoPath as String?,
      createdAt: createdAt ?? this.createdAt,
      tags: tags ?? this.tags,
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'category': category.name,
    'colors': colors,
    'seasons': seasons.map((season) => season.name).toList(),
    'formality': formality.name,
    'pattern': pattern.name,
    'photoPath': photoPath,
    'createdAt': createdAt.toIso8601String(),
    'tags': tags,
  };

  void _validate() {
    if (id.trim().isEmpty) {
      throw ArgumentError.value(id, 'id', 'must not be empty');
    }
    if (name.trim().isEmpty) {
      throw ArgumentError.value(name, 'name', 'must not be empty');
    }
    if (colors.isEmpty) {
      throw ArgumentError('colors must contain at least one color');
    }
    for (final color in colors) {
      if (!_hexColorPattern.hasMatch(color)) {
        throw ArgumentError.value(
          color,
          'colors',
          'must use the hex format #RRGGBB',
        );
      }
    }
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is WardrobeItem &&
          other.id == id &&
          other.name == name &&
          other.category == category &&
          listEquals(other.colors, colors) &&
          setEquals(other.seasons, seasons) &&
          other.formality == formality &&
          other.pattern == pattern &&
          other.photoPath == photoPath &&
          other.createdAt == createdAt &&
          listEquals(other.tags, tags);

  @override
  int get hashCode => Object.hash(
    id,
    name,
    category,
    listHash(colors),
    setHash(seasons),
    formality,
    pattern,
    photoPath,
    createdAt,
    listHash(tags),
  );

  @override
  String toString() =>
      'WardrobeItem(id: $id, name: $name, category: ${category.name})';
}
