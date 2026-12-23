import '../models/models.dart';

/// Weather options that make sense for [season].
List<Weather> allowedWeathersFor(Season season) {
  switch (season) {
    case Season.summer:
      return [
        for (final weather in Weather.values)
          if (weather != Weather.snow) weather,
      ];
    case Season.winter:
      return [
        for (final weather in Weather.values)
          if (weather != Weather.hot) weather,
      ];
    case Season.spring:
    case Season.autumn:
      return Weather.values;
  }
}
