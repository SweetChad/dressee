import 'package:dressee/domain/models/models.dart';
import 'package:dressee/services/recognition/item_name_suggester.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const suggester = ItemNameSuggester();

  test('uses color and garment keyword from the file path', () {
    expect(
      suggester.suggest(
        category: ItemCategory.dress,
        colors: const <String>['#C81E28'],
        sourcePath: '/photos/summer_dress.png',
        suggestedName: 'Dress',
      ),
      'Красное платье',
    );
  });

  test('refines a generic top using the shirt keyword', () {
    expect(
      suggester.suggest(
        category: ItemCategory.top,
        colors: const <String>['#FFFFFF'],
        sourcePath: '/photos/shirt.jpg',
        suggestedName: 'Top',
      ),
      'Белая рубашка',
    );
  });

  test('agrees plural adjectives with jeans and sneakers', () {
    expect(
      suggester.suggest(
        category: ItemCategory.bottom,
        colors: const <String>['#2B4C7E'],
        sourcePath: '/photos/jeans.jpg',
        suggestedName: 'Bottom',
      ),
      'Синие джинсы',
    );
    expect(
      suggester.suggest(
        category: ItemCategory.shoes,
        colors: const <String>['#FFFFFF'],
        sourcePath: '/photos/sneakers.jpg',
        suggestedName: 'Shoes',
      ),
      'Белые кроссовки',
    );
  });

  test('falls back to the category when the file path has no clues', () {
    expect(
      suggester.suggest(
        category: ItemCategory.dress,
        colors: const <String>['#1C1B1A'],
        sourcePath: '/DCIM/IMG_001.jpg',
        suggestedName: 'Dress',
      ),
      'Чёрное платье',
    );
  });

  test('keeps a meaningful suggested name untouched', () {
    expect(
      suggester.suggest(
        category: ItemCategory.dress,
        colors: const <String>['#C81E28'],
        sourcePath: '/photos/summer_dress.png',
        suggestedName: 'Летнее платье',
      ),
      'Летнее платье',
    );
  });

  test('handles outerwear and headwear keywords', () {
    expect(
      suggester.suggest(
        category: ItemCategory.outerwear,
        colors: const <String>['#7A4A2B'],
        sourcePath: '/photos/coat.jpg',
        suggestedName: 'Outerwear',
      ),
      'Коричневое пальто',
    );
    expect(
      suggester.suggest(
        category: ItemCategory.headwear,
        colors: const <String>['#000000'],
        sourcePath: '/photos/cap.jpg',
        suggestedName: null,
      ),
      'Чёрная кепка',
    );
  });
}
