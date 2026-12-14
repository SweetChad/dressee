import 'enums.dart';
import 'json_utils.dart';

/// The manual context an outfit is chosen for: season, weather and day part.
class OutfitContext {
  const OutfitContext({
    this.season = Season.summer,
    this.weather = Weather.sunny,
    this.dayPart = DayPart.day,
  });

  factory OutfitContext.fromJson(Map<String, dynamic> json) {
    return OutfitContext(
      season: enumFromName(Season.values, json['season'], 'season'),
      weather: enumFromName(Weather.values, json['weather'], 'weather'),
      dayPart: enumFromName(DayPart.values, json['dayPart'], 'dayPart'),
    );
  }

  final Season season;
  final Weather weather;
  final DayPart dayPart;

  OutfitContext copyWith({
    Season? season,
    Weather? weather,
    DayPart? dayPart,
  }) {
    return OutfitContext(
      season: season ?? this.season,
      weather: weather ?? this.weather,
      dayPart: dayPart ?? this.dayPart,
    );
  }

  Map<String, dynamic> toJson() => {
    'season': season.name,
    'weather': weather.name,
    'dayPart': dayPart.name,
  };

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is OutfitContext &&
          other.season == season &&
          other.weather == weather &&
          other.dayPart == dayPart;

  @override
  int get hashCode => Object.hash(season, weather, dayPart);

  @override
  String toString() =>
      'OutfitContext(season: ${season.name}, '
      'weather: ${weather.name}, dayPart: ${dayPart.name})';
}
