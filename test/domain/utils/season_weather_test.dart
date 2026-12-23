import 'package:dressee/domain/models/models.dart';
import 'package:dressee/domain/utils/season_weather.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('winter excludes hot weather but keeps snow', () {
    final weathers = allowedWeathersFor(Season.winter);
    expect(weathers, isNot(contains(Weather.hot)));
    expect(weathers, contains(Weather.snow));
    expect(weathers, contains(Weather.cold));
  });

  test('summer excludes snow but keeps hot weather', () {
    final weathers = allowedWeathersFor(Season.summer);
    expect(weathers, isNot(contains(Weather.snow)));
    expect(weathers, contains(Weather.hot));
  });

  test('spring and autumn allow every weather', () {
    expect(allowedWeathersFor(Season.spring), Weather.values);
    expect(allowedWeathersFor(Season.autumn), Weather.values);
  });
}
