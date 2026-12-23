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

/// Russian labels for [Season] used across the UI.
const Map<Season, String> seasonLabels = <Season, String>{
  Season.winter: 'Зима',
  Season.spring: 'Весна',
  Season.summer: 'Лето',
  Season.autumn: 'Осень',
};

String seasonLabel(Season season) => seasonLabels[season] ?? season.name;

/// Russian labels for [Weather] used across the UI.
const Map<Weather, String> weatherLabels = <Weather, String>{
  Weather.sunny: 'Солнечно',
  Weather.cloudy: 'Облачно',
  Weather.rain: 'Дождь',
  Weather.snow: 'Снег',
  Weather.hot: 'Жарко',
  Weather.cold: 'Холодно',
};

String weatherLabel(Weather weather) => weatherLabels[weather] ?? weather.name;

/// Russian labels for [DayPart] used across the UI.
const Map<DayPart, String> dayPartLabels = <DayPart, String>{
  DayPart.morning: 'Утро',
  DayPart.day: 'День',
  DayPart.evening: 'Вечер',
  DayPart.night: 'Ночь',
};

String dayPartLabel(DayPart dayPart) => dayPartLabels[dayPart] ?? dayPart.name;

/// Russian labels for [Occasion] used across the UI.
const Map<Occasion, String> occasionLabels = <Occasion, String>{
  Occasion.everyday: 'Повседневный',
  Occasion.work: 'Работа',
  Occasion.date: 'Свидание',
  Occasion.sport: 'Спорт',
  Occasion.evening: 'Вечерний выход',
  Occasion.travel: 'Поездка',
};

String occasionLabel(Occasion occasion) =>
    occasionLabels[occasion] ?? occasion.name;

/// Russian labels for [Formality] used across the wardrobe UI.
const Map<Formality, String> formalityLabels = <Formality, String>{
  Formality.sport: 'Спортивный',
  Formality.casual: 'Повседневный',
  Formality.smartCasual: 'Смарт-кэжуал',
  Formality.business: 'Деловой',
  Formality.formal: 'Торжественный',
};

String formalityLabel(Formality formality) =>
    formalityLabels[formality] ?? formality.name;
