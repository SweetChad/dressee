import 'package:dressee/domain/models/models.dart';
import 'package:dressee/l10n/l10n.dart';

import 'share_payload.dart';

/// Builds a human-readable [SharePayload] for an [outfit].
///
/// The text starts with a Russian intro, adds a short context summary
/// (season, weather, day part) and appends [url] when one is provided.
SharePayload buildOutfitSharePayload(Outfit outfit, {String? url}) {
  final summary = appStrings.shareSummary(
    _seasonLabel(outfit.context.season),
    _weatherLabel(outfit.context.weather),
    _dayPartLabel(outfit.context.dayPart),
  );

  final buffer = StringBuffer()
    ..write('${appStrings.shareOutfitIntro(outfit.name)} ')
    ..write(summary);
  if (url != null && url.trim().isNotEmpty) {
    buffer
      ..write(' ${appStrings.shareLinkLabel} ')
      ..write(url);
  }

  return SharePayload(
    title: appStrings.shareTitle(outfit.name),
    text: buffer.toString(),
    url: url,
  );
}

String _seasonLabel(Season season) {
  switch (season) {
    case Season.winter:
      return appStrings.seasonWinter;
    case Season.spring:
      return appStrings.seasonSpring;
    case Season.summer:
      return appStrings.seasonSummer;
    case Season.autumn:
      return appStrings.seasonAutumn;
  }
}

String _weatherLabel(Weather weather) {
  switch (weather) {
    case Weather.sunny:
      return appStrings.weatherSunny;
    case Weather.cloudy:
      return appStrings.weatherCloudy;
    case Weather.rain:
      return appStrings.weatherRain;
    case Weather.snow:
      return appStrings.weatherSnow;
    case Weather.hot:
      return appStrings.weatherHot;
    case Weather.cold:
      return appStrings.weatherCold;
  }
}

String _dayPartLabel(DayPart dayPart) {
  switch (dayPart) {
    case DayPart.morning:
      return appStrings.dayPartMorning;
    case DayPart.day:
      return appStrings.dayPartDay;
    case DayPart.evening:
      return appStrings.dayPartEvening;
    case DayPart.night:
      return appStrings.dayPartNight;
  }
}
