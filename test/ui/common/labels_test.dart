import 'package:dressee/domain/models/models.dart';
import 'package:dressee/ui/common/labels.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('keeps the Russian UI labels exact', () {
    expect(seasonLabel(Season.winter), 'Зима');
    expect(weatherLabel(Weather.sunny), 'Солнечно');
    expect(weatherLabel(Weather.rain), 'Дождь');
    expect(dayPartLabel(DayPart.evening), 'Вечер');
    expect(occasionLabel(Occasion.evening), 'Вечерний выход');
    expect(occasionLabel(Occasion.travel), 'Поездка');
    expect(itemCategoryLabel(ItemCategory.outerwear), 'Верхняя одежда');
    expect(patternLabel(Pattern.checkered), 'Клетка');
    expect(formalityLabel(Formality.formal), 'Торжественный');
  });
}
