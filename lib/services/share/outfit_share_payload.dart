import 'package:dressee/domain/models/models.dart';

import 'share_payload.dart';

/// Builds a human-readable [SharePayload] for an [outfit].
///
/// The text starts with a Russian intro, adds a short context summary
/// (season, weather, day part) and appends [url] when one is provided.
SharePayload buildOutfitSharePayload(Outfit outfit, {String? url}) {
  final summary =
      'Сезон: ${_seasonLabel(outfit.context.season)}, '
      'погода: ${_weatherLabel(outfit.context.weather)}, '
      'время: ${_dayPartLabel(outfit.context.dayPart)}.';

  final buffer = StringBuffer()
    ..write('Образ «${outfit.name}» из dressee. ')
    ..write(summary);
  if (url != null && url.trim().isNotEmpty) {
    buffer
      ..write(' Ссылка: ')
      ..write(url);
  }

  return SharePayload(
    title: 'Образ: ${outfit.name}',
    text: buffer.toString(),
    url: url,
  );
}

String _seasonLabel(Season season) {
  switch (season) {
    case Season.winter:
      return 'Зима';
    case Season.spring:
      return 'Весна';
    case Season.summer:
      return 'Лето';
    case Season.autumn:
      return 'Осень';
  }
}

String _weatherLabel(Weather weather) {
  switch (weather) {
    case Weather.sunny:
      return 'Солнечно';
    case Weather.cloudy:
      return 'Облачно';
    case Weather.rain:
      return 'Дождь';
    case Weather.snow:
      return 'Снег';
    case Weather.hot:
      return 'Жарко';
    case Weather.cold:
      return 'Холодно';
  }
}

String _dayPartLabel(DayPart dayPart) {
  switch (dayPart) {
    case DayPart.morning:
      return 'Утро';
    case DayPart.day:
      return 'День';
    case DayPart.evening:
      return 'Вечер';
    case DayPart.night:
      return 'Ночь';
  }
}
