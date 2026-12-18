import 'package:dressee/domain/models/models.dart';

/// Builds a readable Russian item name from recognition hints.
///
/// It replaces only empty or generic stub names such as `Dress`/`Top` with a
/// color-aware suggestion like «Красное платье» or «Белые кроссовки». Any
/// meaningful name returned by a recognition service is kept as-is, and the
/// user can always edit the result in the form.
class ItemNameSuggester {
  const ItemNameSuggester();

  static const Set<String> _genericNames = <String>{
    'top',
    'bottom',
    'dress',
    'outerwear',
    'shoes',
    'accessory',
    'bag',
    'headwear',
    'other',
  };

  String suggest({
    required ItemCategory category,
    required List<String> colors,
    String? sourcePath,
    String? suggestedName,
  }) {
    final providerName = suggestedName?.trim() ?? '';
    if (providerName.isNotEmpty &&
        !_genericNames.contains(providerName.toLowerCase())) {
      return providerName;
    }

    final noun = _nounFor(category, sourcePath);
    final adjective = _primaryColorWord(colors)?.form(noun.gender);
    if (adjective == null) {
      return _capitalize(noun.nominative);
    }
    return '$adjective ${noun.nominative}';
  }

  _Noun _nounFor(ItemCategory category, String? sourcePath) {
    final path = (sourcePath ?? '').toLowerCase();
    for (final entry in _pathNouns) {
      if (entry.category == category && path.contains(entry.keyword)) {
        return entry.noun;
      }
    }
    return _defaultNouns[category] ?? const _Noun('вещь', _Gender.feminine);
  }

  _ColorWord? _primaryColorWord(List<String> colors) {
    for (final color in colors) {
      final rgb = _parseHex(color);
      if (rgb == null) {
        continue;
      }
      _ColorWord? nearest;
      var nearestDistance = double.infinity;
      for (final word in _palette) {
        final dr = (rgb.$1 - word.red).toDouble();
        final dg = (rgb.$2 - word.green).toDouble();
        final db = (rgb.$3 - word.blue).toDouble();
        final distance = dr * dr + dg * dg + db * db;
        if (distance < nearestDistance) {
          nearestDistance = distance;
          nearest = word;
        }
      }
      if (nearest != null) {
        return nearest;
      }
    }
    return null;
  }

  (int, int, int)? _parseHex(String value) {
    final trimmed = value.trim();
    if (!RegExp(r'^#[0-9A-Fa-f]{6}$').hasMatch(trimmed)) {
      return null;
    }
    final parsed = int.parse(trimmed.substring(1), radix: 16);
    return ((parsed >> 16) & 0xFF, (parsed >> 8) & 0xFF, parsed & 0xFF);
  }

  String _capitalize(String value) {
    if (value.isEmpty) {
      return value;
    }
    return value[0].toUpperCase() + value.substring(1);
  }
}

enum _Gender { masculine, feminine, neuter, plural }

class _Noun {
  const _Noun(this.nominative, this.gender);

  final String nominative;
  final _Gender gender;
}

class _PathNoun {
  const _PathNoun(this.keyword, this.category, this.noun);

  final String keyword;
  final ItemCategory category;
  final _Noun noun;
}

class _ColorWord {
  const _ColorWord(
    this.red,
    this.green,
    this.blue,
    this.masculine,
    this.feminine,
    this.neuter,
    this.plural,
  );

  final int red;
  final int green;
  final int blue;
  final String masculine;
  final String feminine;
  final String neuter;
  final String plural;

  String form(_Gender gender) {
    switch (gender) {
      case _Gender.masculine:
        return masculine;
      case _Gender.feminine:
        return feminine;
      case _Gender.neuter:
        return neuter;
      case _Gender.plural:
        return plural;
    }
  }
}

const Map<ItemCategory, _Noun> _defaultNouns = <ItemCategory, _Noun>{
  ItemCategory.top: _Noun('топ', _Gender.masculine),
  ItemCategory.bottom: _Noun('брюки', _Gender.plural),
  ItemCategory.dress: _Noun('платье', _Gender.neuter),
  ItemCategory.outerwear: _Noun('куртка', _Gender.feminine),
  ItemCategory.shoes: _Noun('обувь', _Gender.feminine),
  ItemCategory.accessory: _Noun('аксессуар', _Gender.masculine),
  ItemCategory.bag: _Noun('сумка', _Gender.feminine),
  ItemCategory.headwear: _Noun('головной убор', _Gender.masculine),
  ItemCategory.other: _Noun('вещь', _Gender.feminine),
};

const List<_PathNoun> _pathNouns = <_PathNoun>[
  _PathNoun('tshirt', ItemCategory.top, _Noun('футболка', _Gender.feminine)),
  _PathNoun('t-shirt', ItemCategory.top, _Noun('футболка', _Gender.feminine)),
  _PathNoun('футбол', ItemCategory.top, _Noun('футболка', _Gender.feminine)),
  _PathNoun('tee', ItemCategory.top, _Noun('футболка', _Gender.feminine)),
  _PathNoun('shirt', ItemCategory.top, _Noun('рубашка', _Gender.feminine)),
  _PathNoun('рубаш', ItemCategory.top, _Noun('рубашка', _Gender.feminine)),
  _PathNoun('blouse', ItemCategory.top, _Noun('блузка', _Gender.feminine)),
  _PathNoun('блуз', ItemCategory.top, _Noun('блузка', _Gender.feminine)),
  _PathNoun('sweater', ItemCategory.top, _Noun('свитер', _Gender.masculine)),
  _PathNoun('jumper', ItemCategory.top, _Noun('свитер', _Gender.masculine)),
  _PathNoun('свитер', ItemCategory.top, _Noun('свитер', _Gender.masculine)),
  _PathNoun('джемпер', ItemCategory.top, _Noun('свитер', _Gender.masculine)),
  _PathNoun('hoodie', ItemCategory.top, _Noun('худи', _Gender.neuter)),
  _PathNoun('худи', ItemCategory.top, _Noun('худи', _Gender.neuter)),
  _PathNoun('jeans', ItemCategory.bottom, _Noun('джинсы', _Gender.plural)),
  _PathNoun('джинс', ItemCategory.bottom, _Noun('джинсы', _Gender.plural)),
  _PathNoun('denim', ItemCategory.bottom, _Noun('джинсы', _Gender.plural)),
  _PathNoun('trouser', ItemCategory.bottom, _Noun('брюки', _Gender.plural)),
  _PathNoun('pant', ItemCategory.bottom, _Noun('брюки', _Gender.plural)),
  _PathNoun('брюк', ItemCategory.bottom, _Noun('брюки', _Gender.plural)),
  _PathNoun('штаны', ItemCategory.bottom, _Noun('брюки', _Gender.plural)),
  _PathNoun('shorts', ItemCategory.bottom, _Noun('шорты', _Gender.plural)),
  _PathNoun('шорт', ItemCategory.bottom, _Noun('шорты', _Gender.plural)),
  _PathNoun('skirt', ItemCategory.bottom, _Noun('юбка', _Gender.feminine)),
  _PathNoun('юбк', ItemCategory.bottom, _Noun('юбка', _Gender.feminine)),
  _PathNoun('dress', ItemCategory.dress, _Noun('платье', _Gender.neuter)),
  _PathNoun('плать', ItemCategory.dress, _Noun('платье', _Gender.neuter)),
  _PathNoun('sneaker', ItemCategory.shoes, _Noun('кроссовки', _Gender.plural)),
  _PathNoun('trainer', ItemCategory.shoes, _Noun('кроссовки', _Gender.plural)),
  _PathNoun('кроссов', ItemCategory.shoes, _Noun('кроссовки', _Gender.plural)),
  _PathNoun('boot', ItemCategory.shoes, _Noun('ботинки', _Gender.plural)),
  _PathNoun('ботин', ItemCategory.shoes, _Noun('ботинки', _Gender.plural)),
  _PathNoun('сапог', ItemCategory.shoes, _Noun('сапоги', _Gender.plural)),
  _PathNoun('heel', ItemCategory.shoes, _Noun('туфли', _Gender.plural)),
  _PathNoun('туфл', ItemCategory.shoes, _Noun('туфли', _Gender.plural)),
  _PathNoun('loafer', ItemCategory.shoes, _Noun('туфли', _Gender.plural)),
  _PathNoun('sandals', ItemCategory.shoes, _Noun('сандалии', _Gender.plural)),
  _PathNoun('сандал', ItemCategory.shoes, _Noun('сандалии', _Gender.plural)),
  _PathNoun('coat', ItemCategory.outerwear, _Noun('пальто', _Gender.neuter)),
  _PathNoun('пальто', ItemCategory.outerwear, _Noun('пальто', _Gender.neuter)),
  _PathNoun(
    'jacket',
    ItemCategory.outerwear,
    _Noun('куртка', _Gender.feminine),
  ),
  _PathNoun('куртк', ItemCategory.outerwear, _Noun('куртка', _Gender.feminine)),
  _PathNoun(
    'бомбер',
    ItemCategory.outerwear,
    _Noun('куртка', _Gender.feminine),
  ),
  _PathNoun(
    'blazer',
    ItemCategory.outerwear,
    _Noun('пиджак', _Gender.masculine),
  ),
  _PathNoun(
    'пиджак',
    ItemCategory.outerwear,
    _Noun('пиджак', _Gender.masculine),
  ),
  _PathNoun(
    'puffer',
    ItemCategory.outerwear,
    _Noun('пуховик', _Gender.masculine),
  ),
  _PathNoun(
    'пуховик',
    ItemCategory.outerwear,
    _Noun('пуховик', _Gender.masculine),
  ),
  _PathNoun('trench', ItemCategory.outerwear, _Noun('плащ', _Gender.masculine)),
  _PathNoun('плащ', ItemCategory.outerwear, _Noun('плащ', _Gender.masculine)),
  _PathNoun('backpack', ItemCategory.bag, _Noun('рюкзак', _Gender.masculine)),
  _PathNoun('рюкзак', ItemCategory.bag, _Noun('рюкзак', _Gender.masculine)),
  _PathNoun('bag', ItemCategory.bag, _Noun('сумка', _Gender.feminine)),
  _PathNoun('сумк', ItemCategory.bag, _Noun('сумка', _Gender.feminine)),
  _PathNoun('beanie', ItemCategory.headwear, _Noun('шапка', _Gender.feminine)),
  _PathNoun('hat', ItemCategory.headwear, _Noun('шапка', _Gender.feminine)),
  _PathNoun('шапк', ItemCategory.headwear, _Noun('шапка', _Gender.feminine)),
  _PathNoun('cap', ItemCategory.headwear, _Noun('кепка', _Gender.feminine)),
  _PathNoun('кепк', ItemCategory.headwear, _Noun('кепка', _Gender.feminine)),
  _PathNoun('sunglass', ItemCategory.accessory, _Noun('очки', _Gender.plural)),
  _PathNoun('glasses', ItemCategory.accessory, _Noun('очки', _Gender.plural)),
  _PathNoun('очк', ItemCategory.accessory, _Noun('очки', _Gender.plural)),
  _PathNoun('belt', ItemCategory.accessory, _Noun('ремень', _Gender.masculine)),
  _PathNoun(
    'ремен',
    ItemCategory.accessory,
    _Noun('ремень', _Gender.masculine),
  ),
  _PathNoun('scarf', ItemCategory.accessory, _Noun('шарф', _Gender.masculine)),
  _PathNoun('шарф', ItemCategory.accessory, _Noun('шарф', _Gender.masculine)),
];

const List<_ColorWord> _palette = <_ColorWord>[
  _ColorWord(255, 255, 255, 'Белый', 'Белая', 'Белое', 'Белые'),
  _ColorWord(28, 27, 26, 'Чёрный', 'Чёрная', 'Чёрное', 'Чёрные'),
  _ColorWord(128, 128, 128, 'Серый', 'Серая', 'Серое', 'Серые'),
  _ColorWord(200, 30, 40, 'Красный', 'Красная', 'Красное', 'Красные'),
  _ColorWord(122, 31, 43, 'Бордовый', 'Бордовая', 'Бордовое', 'Бордовые'),
  _ColorWord(224, 122, 31, 'Оранжевый', 'Оранжевая', 'Оранжевое', 'Оранжевые'),
  _ColorWord(227, 197, 58, 'Жёлтый', 'Жёлтая', 'Жёлтое', 'Жёлтые'),
  _ColorWord(62, 142, 90, 'Зелёный', 'Зелёная', 'Зелёное', 'Зелёные'),
  _ColorWord(90, 169, 214, 'Голубой', 'Голубая', 'Голубое', 'Голубые'),
  _ColorWord(43, 76, 126, 'Синий', 'Синяя', 'Синее', 'Синие'),
  _ColorWord(
    123,
    79,
    163,
    'Фиолетовый',
    'Фиолетовая',
    'Фиолетовое',
    'Фиолетовые',
  ),
  _ColorWord(217, 133, 168, 'Розовый', 'Розовая', 'Розовое', 'Розовые'),
  _ColorWord(
    122,
    74,
    43,
    'Коричневый',
    'Коричневая',
    'Коричневое',
    'Коричневые',
  ),
  _ColorWord(217, 198, 165, 'Бежевый', 'Бежевая', 'Бежевое', 'Бежевые'),
];
