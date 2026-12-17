import 'package:dressee/domain/models/models.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('Occasion', () {
    test('exposes the planned occasion values', () {
      expect(Occasion.values.map((value) => value.name).toList(), [
        'everyday',
        'work',
        'date',
        'sport',
        'evening',
        'travel',
      ]);
    });
  });

  group('OutfitContext occasion', () {
    test('defaults to everyday', () {
      const context = OutfitContext();
      expect(context.occasion, Occasion.everyday);
    });

    test('keeps the legacy JSON shape for the default occasion', () {
      const context = OutfitContext();
      expect(context.toJson(), {
        'season': 'summer',
        'weather': 'sunny',
        'dayPart': 'day',
      });
    });

    test('round-trips a non-default occasion through JSON', () {
      const context = OutfitContext(
        season: Season.autumn,
        weather: Weather.rain,
        dayPart: DayPart.evening,
        occasion: Occasion.date,
      );

      final json = context.toJson();
      expect(json['occasion'], 'date');
      expect(OutfitContext.fromJson(json), context);
    });

    test('reads legacy JSON without an occasion as everyday', () {
      final context = OutfitContext.fromJson({
        'season': 'winter',
        'weather': 'snow',
        'dayPart': 'day',
      });

      expect(context.occasion, Occasion.everyday);
    });

    test('rejects an unknown occasion in JSON', () {
      expect(
        () => OutfitContext.fromJson({
          'season': 'summer',
          'weather': 'sunny',
          'dayPart': 'day',
          'occasion': 'party',
        }),
        throwsArgumentError,
      );
    });

    test('copyWith replaces only the requested fields', () {
      const base = OutfitContext(
        season: Season.winter,
        weather: Weather.cold,
        dayPart: DayPart.morning,
        occasion: Occasion.work,
      );

      final updated = base.copyWith(occasion: Occasion.travel);

      expect(updated.season, Season.winter);
      expect(updated.weather, Weather.cold);
      expect(updated.dayPart, DayPart.morning);
      expect(updated.occasion, Occasion.travel);
    });

    test('includes occasion in equality and hashCode', () {
      const everyday = OutfitContext();
      const work = OutfitContext(occasion: Occasion.work);

      expect(work, const OutfitContext(occasion: Occasion.work));
      expect(work.hashCode, const OutfitContext(occasion: Occasion.work).hashCode);
      expect(work, isNot(everyday));
    });
  });
}
