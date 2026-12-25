import 'package:dressee/domain/models/models.dart';
import 'package:dressee/l10n/l10n.dart';

/// Russian labels for [ItemCategory] used across the wardrobe UI.
final Map<ItemCategory, String> itemCategoryLabels = Map.unmodifiable(<ItemCategory, String>{
  ItemCategory.top: appStrings.itemCategoryTop,
  ItemCategory.bottom: appStrings.itemCategoryBottom,
  ItemCategory.dress: appStrings.itemCategoryDress,
  ItemCategory.outerwear: appStrings.itemCategoryOuterwear,
  ItemCategory.shoes: appStrings.itemCategoryShoes,
  ItemCategory.accessory: appStrings.itemCategoryAccessory,
  ItemCategory.bag: appStrings.itemCategoryBag,
  ItemCategory.headwear: appStrings.itemCategoryHeadwear,
  ItemCategory.other: appStrings.itemCategoryOther,
});

String itemCategoryLabel(ItemCategory category) =>
    itemCategoryLabels[category] ?? category.name;

/// Russian labels for [Pattern] used across the wardrobe UI.
final Map<Pattern, String> patternLabels = Map.unmodifiable(<Pattern, String>{
  Pattern.solid: appStrings.patternSolid,
  Pattern.striped: appStrings.patternStriped,
  Pattern.checkered: appStrings.patternCheckered,
  Pattern.floral: appStrings.patternFloral,
  Pattern.graphic: appStrings.patternGraphic,
  Pattern.other: appStrings.patternOther,
});

String patternLabel(Pattern pattern) => patternLabels[pattern] ?? pattern.name;

/// Russian labels for [Season] used across the UI.
final Map<Season, String> seasonLabels = Map.unmodifiable(<Season, String>{
  Season.winter: appStrings.seasonWinter,
  Season.spring: appStrings.seasonSpring,
  Season.summer: appStrings.seasonSummer,
  Season.autumn: appStrings.seasonAutumn,
});

String seasonLabel(Season season) => seasonLabels[season] ?? season.name;

/// Russian labels for [Weather] used across the UI.
final Map<Weather, String> weatherLabels = Map.unmodifiable(<Weather, String>{
  Weather.sunny: appStrings.weatherSunny,
  Weather.cloudy: appStrings.weatherCloudy,
  Weather.rain: appStrings.weatherRain,
  Weather.snow: appStrings.weatherSnow,
  Weather.hot: appStrings.weatherHot,
  Weather.cold: appStrings.weatherCold,
});

String weatherLabel(Weather weather) => weatherLabels[weather] ?? weather.name;

/// Russian labels for [DayPart] used across the UI.
final Map<DayPart, String> dayPartLabels = Map.unmodifiable(<DayPart, String>{
  DayPart.morning: appStrings.dayPartMorning,
  DayPart.day: appStrings.dayPartDay,
  DayPart.evening: appStrings.dayPartEvening,
  DayPart.night: appStrings.dayPartNight,
});

String dayPartLabel(DayPart dayPart) => dayPartLabels[dayPart] ?? dayPart.name;

/// Russian labels for [Occasion] used across the UI.
final Map<Occasion, String> occasionLabels = Map.unmodifiable(<Occasion, String>{
  Occasion.everyday: appStrings.occasionEveryday,
  Occasion.work: appStrings.occasionWork,
  Occasion.date: appStrings.occasionDate,
  Occasion.sport: appStrings.occasionSport,
  Occasion.evening: appStrings.occasionEvening,
  Occasion.travel: appStrings.occasionTravel,
});

String occasionLabel(Occasion occasion) =>
    occasionLabels[occasion] ?? occasion.name;

/// Russian labels for [Formality] used across the wardrobe UI.
final Map<Formality, String> formalityLabels = Map.unmodifiable(<Formality, String>{
  Formality.sport: appStrings.formalitySport,
  Formality.casual: appStrings.formalityCasual,
  Formality.smartCasual: appStrings.formalitySmartCasual,
  Formality.business: appStrings.formalityBusiness,
  Formality.formal: appStrings.formalityFormal,
});

String formalityLabel(Formality formality) =>
    formalityLabels[formality] ?? formality.name;
