import 'package:dressee/domain/models/models.dart';
import 'package:dressee/l10n/l10n.dart';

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
    return _defaultNouns[category] ??
        _Noun(appStrings.nounThing, _Gender.feminine);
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

enum _Gender {
  masculine('masculine'),
  feminine('feminine'),
  neuter('neuter'),
  plural('pluralForm');

  const _Gender(this.selectKey);

  final String selectKey;
}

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
  const _ColorWord(this.red, this.green, this.blue, this._word);

  final int red;
  final int green;
  final int blue;
  final String Function(String gender) _word;

  String form(_Gender gender) => _word(gender.selectKey);
}

final Map<ItemCategory, _Noun> _defaultNouns = <ItemCategory, _Noun>{
  ItemCategory.top: _Noun(appStrings.nounTop, _Gender.masculine),
  ItemCategory.bottom: _Noun(appStrings.nounTrousers, _Gender.plural),
  ItemCategory.dress: _Noun(appStrings.nounDress, _Gender.neuter),
  ItemCategory.outerwear: _Noun(appStrings.nounJacket, _Gender.feminine),
  ItemCategory.shoes: _Noun(appStrings.nounShoes, _Gender.feminine),
  ItemCategory.accessory: _Noun(appStrings.nounAccessory, _Gender.masculine),
  ItemCategory.bag: _Noun(appStrings.nounBag, _Gender.feminine),
  ItemCategory.headwear: _Noun(appStrings.nounHeadwear, _Gender.masculine),
  ItemCategory.other: _Noun(appStrings.nounThing, _Gender.feminine),
};

final List<_PathNoun> _pathNouns = <_PathNoun>[
  _path('tshirt', ItemCategory.top, appStrings.nounTshirt, _Gender.feminine),
  _path('t-shirt', ItemCategory.top, appStrings.nounTshirt, _Gender.feminine),
  _path('футбол', ItemCategory.top, appStrings.nounTshirt, _Gender.feminine),
  _path('tee', ItemCategory.top, appStrings.nounTshirt, _Gender.feminine),
  _path('shirt', ItemCategory.top, appStrings.nounShirt, _Gender.feminine),
  _path('рубаш', ItemCategory.top, appStrings.nounShirt, _Gender.feminine),
  _path('blouse', ItemCategory.top, appStrings.nounBlouse, _Gender.feminine),
  _path('блуз', ItemCategory.top, appStrings.nounBlouse, _Gender.feminine),
  _path('sweater', ItemCategory.top, appStrings.nounSweater, _Gender.masculine),
  _path('jumper', ItemCategory.top, appStrings.nounSweater, _Gender.masculine),
  _path('свитер', ItemCategory.top, appStrings.nounSweater, _Gender.masculine),
  _path('джемпер', ItemCategory.top, appStrings.nounSweater, _Gender.masculine),
  _path('hoodie', ItemCategory.top, appStrings.nounHoodie, _Gender.neuter),
  _path('худи', ItemCategory.top, appStrings.nounHoodie, _Gender.neuter),
  _path('jeans', ItemCategory.bottom, appStrings.nounJeans, _Gender.plural),
  _path('джинс', ItemCategory.bottom, appStrings.nounJeans, _Gender.plural),
  _path('denim', ItemCategory.bottom, appStrings.nounJeans, _Gender.plural),
  _path(
    'trouser',
    ItemCategory.bottom,
    appStrings.nounTrousers,
    _Gender.plural,
  ),
  _path('pant', ItemCategory.bottom, appStrings.nounTrousers, _Gender.plural),
  _path('брюк', ItemCategory.bottom, appStrings.nounTrousers, _Gender.plural),
  _path('штаны', ItemCategory.bottom, appStrings.nounTrousers, _Gender.plural),
  _path('shorts', ItemCategory.bottom, appStrings.nounShorts, _Gender.plural),
  _path('шорт', ItemCategory.bottom, appStrings.nounShorts, _Gender.plural),
  _path('skirt', ItemCategory.bottom, appStrings.nounSkirt, _Gender.feminine),
  _path('юбк', ItemCategory.bottom, appStrings.nounSkirt, _Gender.feminine),
  _path('dress', ItemCategory.dress, appStrings.nounDress, _Gender.neuter),
  _path('плать', ItemCategory.dress, appStrings.nounDress, _Gender.neuter),
  _path(
    'sneaker',
    ItemCategory.shoes,
    appStrings.nounSneakers,
    _Gender.plural,
  ),
  _path(
    'trainer',
    ItemCategory.shoes,
    appStrings.nounSneakers,
    _Gender.plural,
  ),
  _path(
    'кроссов',
    ItemCategory.shoes,
    appStrings.nounSneakers,
    _Gender.plural,
  ),
  _path('boot', ItemCategory.shoes, appStrings.nounBoots, _Gender.plural),
  _path('ботин', ItemCategory.shoes, appStrings.nounBoots, _Gender.plural),
  _path(
    'сапог',
    ItemCategory.shoes,
    appStrings.nounHighBoots,
    _Gender.plural,
  ),
  _path('heel', ItemCategory.shoes, appStrings.nounHeels, _Gender.plural),
  _path('туфл', ItemCategory.shoes, appStrings.nounHeels, _Gender.plural),
  _path('loafer', ItemCategory.shoes, appStrings.nounHeels, _Gender.plural),
  _path(
    'sandals',
    ItemCategory.shoes,
    appStrings.nounSandals,
    _Gender.plural,
  ),
  _path(
    'сандал',
    ItemCategory.shoes,
    appStrings.nounSandals,
    _Gender.plural,
  ),
  _path('coat', ItemCategory.outerwear, appStrings.nounCoat, _Gender.neuter),
  _path('пальто', ItemCategory.outerwear, appStrings.nounCoat, _Gender.neuter),
  _path(
    'jacket',
    ItemCategory.outerwear,
    appStrings.nounJacket,
    _Gender.feminine,
  ),
  _path(
    'куртк',
    ItemCategory.outerwear,
    appStrings.nounJacket,
    _Gender.feminine,
  ),
  _path(
    'бомбер',
    ItemCategory.outerwear,
    appStrings.nounJacket,
    _Gender.feminine,
  ),
  _path(
    'blazer',
    ItemCategory.outerwear,
    appStrings.nounBlazer,
    _Gender.masculine,
  ),
  _path(
    'пиджак',
    ItemCategory.outerwear,
    appStrings.nounBlazer,
    _Gender.masculine,
  ),
  _path(
    'puffer',
    ItemCategory.outerwear,
    appStrings.nounPuffer,
    _Gender.masculine,
  ),
  _path(
    'пуховик',
    ItemCategory.outerwear,
    appStrings.nounPuffer,
    _Gender.masculine,
  ),
  _path(
    'trench',
    ItemCategory.outerwear,
    appStrings.nounTrench,
    _Gender.masculine,
  ),
  _path(
    'плащ',
    ItemCategory.outerwear,
    appStrings.nounTrench,
    _Gender.masculine,
  ),
  _path(
    'backpack',
    ItemCategory.bag,
    appStrings.nounBackpack,
    _Gender.masculine,
  ),
  _path(
    'рюкзак',
    ItemCategory.bag,
    appStrings.nounBackpack,
    _Gender.masculine,
  ),
  _path('bag', ItemCategory.bag, appStrings.nounBag, _Gender.feminine),
  _path('сумк', ItemCategory.bag, appStrings.nounBag, _Gender.feminine),
  _path(
    'beanie',
    ItemCategory.headwear,
    appStrings.nounBeanie,
    _Gender.feminine,
  ),
  _path('hat', ItemCategory.headwear, appStrings.nounBeanie, _Gender.feminine),
  _path(
    'шапк',
    ItemCategory.headwear,
    appStrings.nounBeanie,
    _Gender.feminine,
  ),
  _path('cap', ItemCategory.headwear, appStrings.nounCap, _Gender.feminine),
  _path('кепк', ItemCategory.headwear, appStrings.nounCap, _Gender.feminine),
  _path(
    'sunglass',
    ItemCategory.accessory,
    appStrings.nounGlasses,
    _Gender.plural,
  ),
  _path(
    'glasses',
    ItemCategory.accessory,
    appStrings.nounGlasses,
    _Gender.plural,
  ),
  _path('очк', ItemCategory.accessory, appStrings.nounGlasses, _Gender.plural),
  _path(
    'belt',
    ItemCategory.accessory,
    appStrings.nounBelt,
    _Gender.masculine,
  ),
  _path(
    'ремен',
    ItemCategory.accessory,
    appStrings.nounBelt,
    _Gender.masculine,
  ),
  _path(
    'scarf',
    ItemCategory.accessory,
    appStrings.nounScarf,
    _Gender.masculine,
  ),
  _path(
    'шарф',
    ItemCategory.accessory,
    appStrings.nounScarf,
    _Gender.masculine,
  ),
];

_PathNoun _path(
  String keyword,
  ItemCategory category,
  String noun,
  _Gender gender,
) => _PathNoun(keyword, category, _Noun(noun, gender));

final List<_ColorWord> _palette = <_ColorWord>[
  _ColorWord(255, 255, 255, appStrings.colorWordWhite),
  _ColorWord(28, 27, 26, appStrings.colorWordBlack),
  _ColorWord(128, 128, 128, appStrings.colorWordGray),
  _ColorWord(200, 30, 40, appStrings.colorWordRed),
  _ColorWord(122, 31, 43, appStrings.colorWordBurgundy),
  _ColorWord(224, 122, 31, appStrings.colorWordOrange),
  _ColorWord(227, 197, 58, appStrings.colorWordYellow),
  _ColorWord(62, 142, 90, appStrings.colorWordGreen),
  _ColorWord(90, 169, 214, appStrings.colorWordLightBlue),
  _ColorWord(43, 76, 126, appStrings.colorWordBlue),
  _ColorWord(123, 79, 163, appStrings.colorWordPurple),
  _ColorWord(217, 133, 168, appStrings.colorWordPink),
  _ColorWord(122, 74, 43, appStrings.colorWordBrown),
  _ColorWord(217, 198, 165, appStrings.colorWordBeige),
];
