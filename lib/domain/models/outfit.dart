import 'enums.dart';
import 'json_utils.dart';
import 'outfit_context.dart';

const Object _unset = Object();

/// A saved look: a name, the items it is made of and the context it suits.
class Outfit {
  Outfit({
    required this.id,
    required this.name,
    required List<String> itemIds,
    required this.context,
    required this.createdAt,
    this.lastShownAt,
    this.favorite = false,
    this.source = OutfitSource.existing,
    this.photoPath,
  }) : itemIds = List<String>.unmodifiable(itemIds) {
    _validate();
  }

  factory Outfit.fromJson(Map<String, dynamic> json) {
    final rawContext = json['context'];
    if (rawContext is! Map) {
      throw ArgumentError('Invalid "context": expected an object');
    }
    return Outfit(
      id: requireString(json['id'], 'id'),
      name: requireString(json['name'], 'name'),
      itemIds: requireStringList(json['itemIds'], 'itemIds'),
      context: OutfitContext.fromJson(Map<String, dynamic>.from(rawContext)),
      createdAt: requireDateTime(json['createdAt'], 'createdAt'),
      lastShownAt: json['lastShownAt'] == null
          ? null
          : requireDateTime(json['lastShownAt'], 'lastShownAt'),
      favorite: json['favorite'] == null
          ? false
          : requireBool(json['favorite'], 'favorite'),
      source: json['source'] == null
          ? OutfitSource.existing
          : enumFromName(OutfitSource.values, json['source'], 'source'),
      photoPath: optionalString(json['photoPath'], 'photoPath'),
    );
  }

  final String id;
  final String name;
  final List<String> itemIds;
  final OutfitContext context;
  final DateTime createdAt;
  final DateTime? lastShownAt;
  final bool favorite;
  final OutfitSource source;
  final String? photoPath;

  Outfit copyWith({
    String? id,
    String? name,
    List<String>? itemIds,
    OutfitContext? context,
    DateTime? createdAt,
    Object? lastShownAt = _unset,
    bool? favorite,
    OutfitSource? source,
    Object? photoPath = _unset,
  }) {
    return Outfit(
      id: id ?? this.id,
      name: name ?? this.name,
      itemIds: itemIds ?? this.itemIds,
      context: context ?? this.context,
      createdAt: createdAt ?? this.createdAt,
      lastShownAt: identical(lastShownAt, _unset)
          ? this.lastShownAt
          : lastShownAt as DateTime?,
      favorite: favorite ?? this.favorite,
      source: source ?? this.source,
      photoPath: identical(photoPath, _unset)
          ? this.photoPath
          : photoPath as String?,
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'itemIds': itemIds,
    'context': context.toJson(),
    'createdAt': createdAt.toIso8601String(),
    'lastShownAt': lastShownAt?.toIso8601String(),
    'favorite': favorite,
    'source': source.name,
    'photoPath': photoPath,
  };

  void _validate() {
    if (id.trim().isEmpty) {
      throw ArgumentError.value(id, 'id', 'must not be empty');
    }
    if (name.trim().isEmpty) {
      throw ArgumentError.value(name, 'name', 'must not be empty');
    }
    if (itemIds.isEmpty) {
      throw ArgumentError('itemIds must contain at least one item id');
    }
    final seen = <String>{};
    for (final itemId in itemIds) {
      if (!seen.add(itemId)) {
        throw ArgumentError.value(
          itemId,
          'itemIds',
          'must not contain duplicate item ids',
        );
      }
    }
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is Outfit &&
          other.id == id &&
          other.name == name &&
          listEquals(other.itemIds, itemIds) &&
          other.context == context &&
          other.createdAt == createdAt &&
          other.lastShownAt == lastShownAt &&
          other.favorite == favorite &&
          other.source == source &&
          other.photoPath == photoPath;

  @override
  int get hashCode => Object.hash(
    id,
    name,
    listHash(itemIds),
    context,
    createdAt,
    lastShownAt,
    favorite,
    source,
    photoPath,
  );

  @override
  String toString() => 'Outfit(id: $id, name: $name, source: ${source.name})';
}
