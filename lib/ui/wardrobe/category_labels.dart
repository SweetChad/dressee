import 'package:dressee/domain/models/models.dart';

/// Russian labels for [ItemCategory] used across the wardrobe UI.
const Map<ItemCategory, String> itemCategoryLabels = <ItemCategory, String>{
  ItemCategory.top: 'Верх',
  ItemCategory.bottom: 'Низ',
  ItemCategory.dress: 'Платье',
  ItemCategory.outerwear: 'Верхняя одежда',
  ItemCategory.shoes: 'Обувь',
  ItemCategory.accessory: 'Аксессуар',
  ItemCategory.bag: 'Сумка',
  ItemCategory.headwear: 'Головной убор',
  ItemCategory.other: 'Другое',
};

String itemCategoryLabel(ItemCategory category) =>
    itemCategoryLabels[category] ?? category.name;

/// Russian labels for [Pattern] used across the wardrobe UI.
const Map<Pattern, String> patternLabels = <Pattern, String>{
  Pattern.solid: 'Однотонный',
  Pattern.striped: 'Полоска',
  Pattern.checkered: 'Клетка',
  Pattern.floral: 'Цветочный',
  Pattern.graphic: 'Графика',
  Pattern.other: 'Другой',
};

String patternLabel(Pattern pattern) => patternLabels[pattern] ?? pattern.name;
