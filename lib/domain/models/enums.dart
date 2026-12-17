/// Categories of clothing items tracked in the wardrobe.
enum ItemCategory {
  top,
  bottom,
  dress,
  outerwear,
  shoes,
  accessory,
  bag,
  headwear,
  other,
}

/// Seasons used when reasoning about an outfit.
enum Season { winter, spring, summer, autumn }

/// Weather conditions used when reasoning about an outfit.
enum Weather { sunny, cloudy, rain, snow, hot, cold }

/// Parts of the day used when reasoning about an outfit.
enum DayPart { morning, day, evening, night }

/// The occasion an outfit is picked for.
enum Occasion { everyday, work, date, sport, evening, travel }

/// Formality level of a clothing item or outfit.
enum Formality { sport, casual, smartCasual, business, formal }

/// Surface pattern of a clothing item.
enum Pattern { solid, striped, checkered, floral, graphic, other }

/// Where an outfit came from.
enum OutfitSource { existing, generated }
