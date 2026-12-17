import 'enums.dart';
import 'json_utils.dart';

/// The manual context an outfit is chosen for: season, weather, day part and
/// occasion.
class OutfitContext {
  const OutfitContext({
    this.season = Season.summer,
    this.weather = Weather.sunny,
    this.dayPart = DayPart.day,
    this.occasion = Occasion.everyday,
  });

  factory OutfitContext.fromJson(Map<String, dynamic> json) {
    return OutfitContext(
      season: enumFromName(Season.values, json['season'], 'season'),
      weather: enumFromName(Weather.values, json['weather'], 'weather'),
      dayPart: enumFromName(DayPart.values, json['dayPart'], 'dayPart'),
      occasion: json['occasion'] == null
          ? Occasion.everyday
          : enumFromName(Occasion.values, json['occasion'], 'occasion'),
    );
  }

  final Season season;
  final Weather weather;
  final DayPart dayPart;

  /// The occasion the outfit is meant for. Older stored contexts default to
  /// [Occasion.everyday].
  final Occasion occasion;

  OutfitContext copyWith({
    Season? season,
    Weather? weather,
    DayPart? dayPart,
    Occasion? occasion,
  }) {
    return OutfitContext(
      season: season ?? this.season,
      weather: weather ?? this.weather,
      dayPart: dayPart ?? this.dayPart,
      occasion: occasion ?? this.occasion,
    );
  }

  /// Keeps the legacy three-field shape for [Occasion.everyday] so existing
  /// stored JSON stays unchanged, while persisting any explicit occasion.
  Map<String, dynamic> toJson() => {
    'season': season.name,
    'weather': weather.name,
    'dayPart': dayPart.name,
    if (occasion != Occasion.everyday) 'occasion': occasion.name,
  };

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is OutfitContext &&
          other.season == season &&
          other.weather == weather &&
          other.dayPart == dayPart &&
          other.occasion == occasion;

  @override
  int get hashCode => Object.hash(season, weather, dayPart, occasion);

  @override
  String toString() =>
      'OutfitContext(season: ${season.name}, '
      'weather: ${weather.name}, dayPart: ${dayPart.name}, '
      'occasion: ${occasion.name})';
}
