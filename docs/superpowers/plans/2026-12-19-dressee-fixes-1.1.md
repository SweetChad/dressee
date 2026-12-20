# Dressee fixes 1.1 Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Закрыть 7 пунктов `Dressee fixes 1.1.md`: плотная панель контекста с индикатором секций, поимённые сезонные причины с исключением при ≥2 неподходящих вещах, погода по сезону, авто-скрытие AppBar, плавающая стеклянная нижняя панель и вкладка «Оценка» с локальной оценкой комбинации.

**Architecture:** Доменные изменения (правило сезона + исключение в движке) — чистый Dart без UI. UI-правки — точечные в существующих виджетах (`ContextSelector`, `LooksScreen`, `GlassBar`) плюс один новый экран (`EvaluationScreen`) и один новый виджет (`SlideAwayBar`), собраны в 4-й вкладке навигации. Всё переиспользует существующие модели, `StyleEngine` и репозитории — новых сервисов нет.

**Tech Stack:** Flutter 3.50.3, `material_ui` (переопределённый Material), `dart:*` только. TDD: сначала падающий тест в НОВОМ файле, затем реализация.

**Spec:** `docs/superpowers/specs/2026-12-18-dressee-fixes-1.1-design.md`

## Global Constraints

- TDD: каждый шаг — сначала падающий тест, затем минимальная реализация; **существующие тесты не менять/удалять/форматировать** (новые тесты — только в новых файлах).
- Новые зависимости запрещены: только Flutter SDK и `dart:*`.
- Использовать API `material_ui` (переопределённые виджеты; например `showDialog` без `backgroundColor`).
- Русские строки UI — дословно из дизайн-дока («Подбор образа», «Выберите вещи, чтобы оценивать образ», «Оценить», «Сохранить как образ», «Образ сохранён», вердикты «Подходит» / «Есть замечания» / «Не подходит»).
- Перед каждым коммитом: `flutter test` + `flutter analyze` зелёные, показать пользователю `git status --short` (список изменённых файлов). **Push не выполнять.**
- Рабочая директория: `/mnt/c/Диск D/dressee`. Тесты: `cmd.exe /c 'cd /d C:\D6F52~1\dressee && C:\src\flutter\bin\flutter.bat test'` (workdir `/mnt/c/Диск D/dressee`); analyze — аналогично `flutter.bat analyze`.
- Пороги авто-скрытия (зафиксированы планом): скрыть при накопленном скролле вниз ≥ 60 px, показать при скролле вверх ≥ 120 px («~2 пункта»); порог scroll-spy: секция считается текущей, если её верх ≤ верх вьюпорта + 32 px.

## Review Focus

1. **Новое сообщение `SeasonRule` ломает существующие UI-тесты, рендерящие `reasons`.** Проверено: таких assert'ов нет (grep по `не подходит для сезона` в `test/` пуст, все рекомендационные тесты используют совпадающие сезоны). Закреплено тестами Task 1 + полным прогоном после каждой задачи.
2. **Исключение ≥2 вещей опустошает ленту у несезонного гардероба.** Закреплено парными тестами Task 1: ровно 1 неподходящая вещь — образ остаётся с поимённой причиной; 2 — исключён (и сохранённый, и сгенерированный).
3. **Фильтр погоды прячет чипы, которые тапают существующие тесты (`weather-snow`, `weather-hot`).** Проверено: существующие тесты тапают их только при `autumn` (разрешён все погоды). Закреплено тестами Task 2 на summer/winter/spring + полным прогоном.
4. **Авто-скрытие: панель контекста — отдельный скролл и не должен прятать меню; пороги 60/120 px.** Закреплено в Task 4: тест «скролл панели не трогает AppBar» + интеграционный тест «скролл ленты вниз прячет, вверх возвращает».
5. **`GlassBar`: тень теряется под `ClipRRect`, плавающий отступ ломает верстку нижнего меню.** Закреплено структурой `Padding → DecoratedBox(тень) → ClipRRect → BackdropFilter → DecoratedBox(градиент/кант)` и виджет-тестом Task 5 (padding/radius/альфа/кант/тень) + визуальным смоком на web.
6. **«Оценка»: смена контекста делает результат устаревшим.** Закреплено тестом Task 6 «смена сезона очищает оценку».

---

### Task 1: SeasonRule — поимённые причины + исключение в движке

**Files:**
- Modify: `lib/domain/rules/rules.dart` (`SeasonRule`, приватный `_seasonLabel`)
- Modify: `lib/domain/recommendation/recommendation_engine.dart` (`recommend`)
- Test (create): `test/rules/season_rule_named_test.dart`
- Test (create): `test/recommendation/season_exclusion_test.dart`

**Interfaces:**
- Consumes: `SeasonRule` (уже в `defaultStyleRules`), `RecommendationEngine.recommend(...)`, `Recommendation.reasons` (= `evaluation.messages` + фидбек-строки).
- Produces (для Task 6 и других):
  - `List<String> SeasonRule.offenders(List<WardrobeItem> items, OutfitContext context)` — имена неподходящих вещей, в порядке `items`.
  - `SeasonRule.evaluate` возвращает `RuleViolation(message: String)` где `message` — строки `«Имя» не подходит для <род. падеж сезона>`, соединённые `'\n'` (по строке на вещь); `ruleId: 'season'`, `severity: RuleSeverity.warning` — без изменений.
  - Исключение в движке: кандидат (сохранённый **и** сгенерированный) пропускается, если `SeasonRule().offenders(items, context).length >= 2`.

- [ ] **Step 1: Написать падающие тесты (новые файлы)**

`test/rules/season_rule_named_test.dart` — локальный helper `WardrobeItem item(String name, {ItemCategory category = ItemCategory.top, Set<Season> seasons})` (**id и name — один и тот же аргумент**, colors `['#000000']`, formality casual, pattern solid, createdAt `DateTime.utc(2026, 1, 1)`), `const winterCtx = OutfitContext(season: Season.winter)`:

```dart
test('offenders lists every wrong-season item name in input order', () {
  expect(
    const SeasonRule().offenders([
      item('Пальто', seasons: const {Season.summer}),
      item('Шорты', seasons: const {Season.winter}),
      item('Юбка', seasons: const {Season.summer}),
    ], winterCtx),
    ['Пальто', 'Юбка'],
  );
});

test('message names each item on its own line with the genitive season', () {
  final v = const SeasonRule().evaluate([
    item('Пальто', seasons: const {Season.summer}),
    item('Юбка', seasons: const {Season.summer}),
  ], winterCtx);
  expect(v, isNotNull);
  expect(v!.ruleId, 'season');
  expect(v.severity, RuleSeverity.warning);
  expect(v.message.split('\n'), const [
    '«Пальто» не подходит для зимы',
    '«Юбка» не подходит для зимы',
  ]);
});

test('a single offender yields a single genitive line for summer', () {
  final v = const SeasonRule().evaluate([
    item('Кепка', seasons: const {Season.winter}),
  ], const OutfitContext(season: Season.summer));
  expect(v!.message, '«Кепка» не подходит для лета');
});
```

`test/recommendation/season_exclusion_test.dart` — те же helpers `item(...)` (с `category:`) + `Outfit outfit(String id, List<String> itemIds)` (`createdAt: DateTime.utc(2026, 12, 1)`, context default), `const summerCtx = OutfitContext()`:

```dart
test('drops a saved outfit with two wrong-season items', () async {
  final results = await RecommendationEngine().recommend(
    wardrobe: [
      item('cold-top', category: ItemCategory.top, seasons: const {Season.winter}),
      item('cold-bottom', category: ItemCategory.bottom, seasons: const {Season.winter}),
      item('shoes', category: ItemCategory.shoes, seasons: Season.values.toSet()),
    ],
    savedOutfits: [
      outfit('bad', const ['cold-top', 'cold-bottom']),
      outfit('good', const ['shoes']),
    ],
    context: summerCtx,
    now: DateTime.utc(2026, 12, 1),
  );
  expect(results.map((r) => r.outfitId), isNot(contains('bad')));
  expect(results.map((r) => r.outfitId), contains('good'));
});

test('keeps a saved outfit with exactly one wrong-season item and names it', () async {
  final results = await RecommendationEngine().recommend(
    wardrobe: [
      item('cold-top', category: ItemCategory.top, seasons: const {Season.winter}),
      item('shoes', category: ItemCategory.shoes, seasons: Season.values.toSet()),
    ],
    savedOutfits: [outfit('one', const ['cold-top', 'shoes'])],
    context: summerCtx,
    now: DateTime.utc(2026, 12, 1),
  );
  final kept = results.singleWhere((r) => r.outfitId == 'one');
  expect(kept.reasons, contains('«cold-top» не подходит для лета'));
});

test('generated combinations with two wrong-season items are never offered', () async {
  final results = await RecommendationEngine().recommend(
    wardrobe: [
      item('cold-top', category: ItemCategory.top, seasons: const {Season.winter}),
      item('cold-bottom', category: ItemCategory.bottom, seasons: const {Season.winter}),
      item('shoes', category: ItemCategory.shoes, seasons: Season.values.toSet()),
    ],
    savedOutfits: const [],
    context: summerCtx,
    now: DateTime.utc(2026, 12, 1),
  );
  expect(results, isEmpty);
});
```

- [ ] **Step 2: Прогнать — убедиться, что падает**

Run: `cmd.exe /c 'cd /d C:\D6F52~1\dressee && C:\src\flutter\bin\flutter.bat test test/rules/season_rule_named_test.dart test/recommendation/season_exclusion_test.dart'`
Expected: FAIL — `offenders` не определён; сообщение не совпадает; исключение не работает.

- [ ] **Step 3: Реализовать `SeasonRule.offenders` и поимённое сообщение в `lib/domain/rules/rules.dart`**

- Добавить метод `List<String> offenders(List<WardrobeItem> items, OutfitContext context)` — `items.where((i) => !i.seasons.contains(context.season)).map((i) => i.name)`.
- `evaluate` строит `message` как `offenders(...).map((name) => '«$name» не подходит для ${_seasonGenitive(context.season)}').join('\n')`; при пустом списке — `null`.
- Заменить приватную `_seasonLabel` (используется только в этом сообщении) на `_seasonGenitive` с формами: `зима→зимы`, `весна→весны`, `лето→лета`, `осень→осени` (иначе `analyze` найдёт unused element).

- [ ] **Step 4: Прогнать тесты правила — зелёные; exclusion-тесты ещё падают**

Run: те же две команды. Expected: `season_rule_named_test` PASS, `season_exclusion_test` FAIL.

- [ ] **Step 5: Реализовать исключение в `lib/domain/recommendation/recommendation_engine.dart`**

В `recommend()` в обоих циклах добавления кандидатов (saved outfits и `_generatedCombinations`) — перед `candidates.add(...)`:

```dart
if (const SeasonRule().offenders(items, context).length >= 2) {
  continue;
}
```
(Вынести в приватный helper `bool _isSeasonExcluded(List<WardrobeItem> items, OutfitContext context)`, если дублирование мешает; `SeasonRule` уже импортирован через `rules.dart` — используется `OccasionRule`.)

- [ ] **Step 6: Полный прогон — зелёные**

Run: `flutter.bat test` (все 446 + новые). Expected: PASS, 0 failures.

- [ ] **Step 7: Коммит**

```bash
git add lib/domain/rules/rules.dart lib/domain/recommendation/recommendation_engine.dart test/rules/season_rule_named_test.dart test/recommendation/season_exclusion_test.dart
git commit -m "feat: named season reasons and >=2 mismatch exclusion in recommendations"
```
(Перед add — показать `git status --short` пользователю.)

---

### Task 2: Погода по сезону в `ContextSelector`

**Files:**
- Modify: `lib/ui/context/context_selector.dart`
- Test (create): `test/ui/context/weather_by_season_test.dart`

**Interfaces:**
- Consumes: `Season`, `Weather`, `OutfitContext.copyWith`, существующие keys `season-*` / `weather-*`.
- Produces: приватный `List<Weather> _allowedWeathers(Season season)` — лето: все кроме `snow`; зима: все кроме `hot`; весна/осень: `Weather.values`. Смена сезона (и невалидный initial) сбрасывает погоду на `Weather.cloudy`, `onChanged` получает уже исправленный контекст.

- [ ] **Step 1: Падающий тест (новый файл)**

`test/ui/context/weather_by_season_test.dart` — локальный `pumpSelector` (копия паттерна из `test/ui/context/context_selector_test.dart`: `MaterialApp(theme: AppTheme.light(), home: Scaffold(body: ContextSelector(initial: ..., onChanged: ...)))`):

```dart
testWidgets('summer hides the snow chip and keeps hot', (tester) async {
  await pumpSelector(tester, initial: const OutfitContext());
  expect(find.byKey(const Key('weather-snow')), findsNothing);
  expect(find.byKey(const Key('weather-hot')), findsOneWidget);
});

testWidgets('winter hides the hot chip and keeps snow', (tester) async {
  await pumpSelector(tester, initial: const OutfitContext(season: Season.winter, weather: Weather.snow));
  expect(find.byKey(const Key('weather-hot')), findsNothing);
  expect(find.byKey(const Key('weather-snow')), findsOneWidget);
});

testWidgets('spring shows every weather chip', (tester) async {
  await pumpSelector(tester, initial: const OutfitContext(season: Season.spring));
  for (final w in Weather.values) {
    expect(find.byKey(Key('weather-${w.name}')), findsOneWidget);
  }
});

testWidgets('switching to winter resets hot weather to cloudy', (tester) async {
  OutfitContext? reported;
  await pumpSelector(
    tester,
    initial: const OutfitContext(season: Season.autumn, weather: Weather.hot),
    onChanged: (c) => reported = c,
  );
  await tester.tap(find.byKey(const Key('season-winter')));
  await tester.pumpAndSettle();
  expect(reported!.weather, Weather.cloudy);
});
```

- [ ] **Step 2: Прогнать — FAIL** (команда из Task 1, путь к файлу; ожидается `weather-snow` findsOneWidget и т.д.)

- [ ] **Step 3: Реализовать в `context_selector.dart`**

- `_allowedWeathers(Season)` (см. Produces).
- `initState`: после `_context = widget.initial;` — если `!_allowedWeathers(_context.season).contains(_context.weather)` → `_context = _context.copyWith(weather: Weather.cloudy)` (молча, без `onChanged`).
- `_update(next)`: перед `setState` — та же проверка-фиксация для `next`; `widget.onChanged(fixed)` вызывается с исправленным контекстом.
- Цикл чипов погоды: `for (final weather in _allowedWeathers(_context.season))`.

- [ ] **Step 4: Прогнать новый тест — PASS; затем весь `flutter.bat test` — PASS** (существующий `context_selector_test` не трогаем: его сценарии используют autumn/summer+sunny и не задевают фильтр).

- [ ] **Step 5: Коммит** (`git add lib/ui/context/context_selector.dart test/ui/context/weather_by_season_test.dart`; показать статус; сообщение `feat: filter weather chips by season with cloudy fallback`).

---

### Task 3: Панель контекста — заголовок, иконки секций, плотность, индикатор секций

**Files:**
- Modify: `lib/ui/context/context_selector.dart`
- Test (create): `test/ui/context/section_indicator_test.dart`

**Interfaces:**
- Consumes: Task 2 (файл уже изменён; порядок чипов погоды не трогаем).
- Produces (ключи для тестов):
  - Текст-заголовок `Подбор образа` сверху панели.
  - Каждая секция: `Row[Icon(size: 16), SizedBox(width: AppSpacing.xs), Text(title)]` — иконки: Сезон `Icons.wb_sunny_outlined`, Погода `Icons.cloud_outlined`, Время `Icons.schedule`, Повод `Icons.track_changes`.
  - Маркеры справа: `Key('context-marker-$i')`, i = 0..3; активный — `Icon(sectionIcon, size: 16)`, неактивный — точка `4×4` (`theme.hintColor`).
  - Плотность: padding скролла `EdgeInsets.fromLTRB(AppSpacing.xs, AppSpacing.xs, AppSpacing.xs, AppSpacing.xs)` (был `md/md/md/xs`); зазоры секций `AppSpacing.md` (были `lg`); padding кнопки «Применить» `FromLTRB(xs, xs, xs, xs)`.
  - Приватные `static const _sections` — список `({IconData icon, String title})` (4 шт., тот же порядок, что и маркеры); `List<GlobalKey> _sectionKeys` — по ключу на секцию; `int _currentSection`.

- [ ] **Step 1: Падающий тест (новый файл)**

`test/ui/context/section_indicator_test.dart` — pumpSelector оборачивает `ContextSelector` в `SizedBox(height: 160, ...)` (контент ~340 px → скролл обязателен), `onConfirmed` не передаём:

```dart
testWidgets('shows the group header above the sections', (tester) async {
  await pumpSelector(tester, initial: const OutfitContext());
  expect(find.text('Подбор образа'), findsOneWidget);
});

testWidgets('each section title is prefixed with its icon', (tester) async {
  await pumpSelector(tester, initial: const OutfitContext());
  expect(find.ancestor(of: find.text('Сезон'), matching: find.byIcon(Icons.wb_sunny_outlined)), findsOneWidget);
  expect(find.ancestor(of: find.text('Погода'), matching: find.byIcon(Icons.cloud_outlined)), findsOneWidget);
  expect(find.ancestor(of: find.text('Время'), matching: find.byIcon(Icons.schedule)), findsOneWidget);
  expect(find.ancestor(of: find.text('Повод'), matching: find.byIcon(Icons.track_changes)), findsOneWidget);
});

testWidgets('renders four markers; the current section shows its icon', (tester) async {
  await pumpSelector(tester, initial: const OutfitContext());
  for (var i = 0; i < 4; i++) {
    expect(find.byKey(Key('context-marker-$i')), findsOneWidget);
  }
  expect(
    find.descendant(of: find.byKey(const Key('context-marker-0')), matching: find.byType(Icon)),
    findsOneWidget,
  );
  expect(
    find.descendant(of: find.byKey(const Key('context-marker-1')), matching: find.byType(Icon)),
    findsNothing,
  );
});

testWidgets('scrolling the panel moves the indicator to a later section', (tester) async {
  await pumpSelector(tester, initial: const OutfitContext());
  await tester.drag(find.byType(SingleChildScrollView), const Offset(0, -400));
  await tester.pumpAndSettle();
  expect(
    find.descendant(of: find.byKey(const Key('context-marker-0')), matching: find.byType(Icon)),
    findsNothing,
  );
  final active = [
    for (var i = 0; i < 4; i++)
      if (find.descendant(of: find.byKey(Key('context-marker-$i')), matching: find.byType(Icon)).evaluate().isNotEmpty) i,
  ];
  expect(active, isNotEmpty);
  expect(active.first, greaterThan(0));
});
```

- [ ] **Step 2: Прогнать — FAIL** (нет заголовка/маркеров/иконок секций).

- [ ] **Step 3: Реализовать в `context_selector.dart`**

- `static const _sections` (иконки+названия, см. Produces); `_sectionKeys` в инициализации поля (`List.generate(_sections.length, (_) => GlobalKey())`); `_currentSection = 0`.
- Собрать список секций циклом по `_sections`: `KeyedSubtree(key: _sectionKeys[i], child: _buildSection(context, icon: ..., title: ..., chips: _chipsFor(i)))` + `SizedBox(height: AppSpacing.md)` между секциями; `_chipsFor(int i)` — `switch (i)` с существующим кодом чипов (сезон/погода/время/повод), погода — через `_allowedWeathers` из Task 2.
- `_buildSection`: добавить `required IconData icon`, заголовок → `Row(children: [Icon(icon, size: 16), SizedBox(width: AppSpacing.xs), Text(title)])`.
- Структура `build`: `Column(key: context-selector)` → [заголовок `Подбор образа` (`Padding(FromLTRB(xs, xs, xs, 0))`, `theme.textTheme.titleSmall`), `Expanded(child: Row([Expanded(scroll), маркеры]))`, кнопка]. Маркеры: `SizedBox(width: 24, child: Column(mainAxisAlignment: center, children: [for (i, s in _sections.asMap()) Padding(padding: EdgeInsets.symmetric(vertical: 6), child: ...marker...)]))`, маркер — `Key('context-marker-$i')` на `Padding`/`SizedBox`-обёртке.
- Скролл: `GlobalKey _scrollKey` на `SingleChildScrollView`, обернуть в `NotificationListener<ScrollNotification>(onNotification: _onPanelScroll, ...)`; `_onPanelScroll` — по `RenderBox.localToGlobal` найти последнюю секцию с `top <= viewportTop + 32`, при смене — `setState`. Позиции брать из `_sectionKeys`; вьюпорт — `_scrollKey`.
- Отступы: см. Produces (плотность).

- [ ] **Step 4: Прогнать новый тест — PASS; весь `flutter.bat test` — PASS** (phone-тест `selector height < 35%` обязан пройти — панель стала только меньше).

- [ ] **Step 5: Коммит** (`context_selector.dart` + новый тест; `feat: context panel header, section icons and scroll-spy indicator`).

---

### Task 4: Лента «Образы» — плотность 2/10 и авто-скрытие AppBar

**Files:**
- Create: `lib/ui/looks/slide_away_bar.dart`
- Modify: `lib/ui/looks/looks_screen.dart`
- Test (create): `test/ui/looks/slide_away_bar_test.dart`
- Test (create): `test/ui/looks/looks_density_test.dart`

**Interfaces:**
- Consumes: существующий `LooksScreen` (поля `_context`, `_buildContent`, `looks-list`), паттерн stub-сервиса `RecordingRecommendationService extends RecommendationService` из `test/ui/looks/looks_screen_test.dart` (скопировать в новый тест-файл), helper `wrap()` оттуда же.
- Produces:
  - `class SlideAwayBar extends StatelessWidget implements PreferredSizeWidget` — `{required Animation<double> animation /* 1 = видно, 0 = скрыто */, required Widget child /* AppBar */}`; `preferredSize => Size.fromHeight(kToolbarHeight * animation.value)`; build: `AnimatedBuilder(animation: ...)` → `SizedBox(height: preferredSize.height, child: ClipRect(child: OverflowBox(alignment: Alignment.topCenter, maxHeight: kToolbarHeight, child: Transform.translate(offset: Offset(0, -kToolbarHeight * (1 - animation.value)), child: child))))`. (OverflowBox даёт AppBar его естественные 56 px, Transform сдвигает вверх, ClipRect стрижёт — slot анимируется через `preferredSize`, потому что `LooksScreen` перестраивает Scaffold на каждый тик контроллера.)
  - `LooksScreen`: `Expanded(flex: 5` → `Expanded(flex: 8)` (итого панель 2/10); ключ `Key('looks-appbar')` на `SlideAwayBar`; пороги `_hideAfterPx = 60`, `_showAfterPx = 120`.
  - `appBar:` — `SlideAwayBar(key: Key('looks-appbar'), animation: _menuAnim, child: AppBar(...существующий...))`.

- [ ] **Step 1: Падающие тесты (новые файлы)**

`test/ui/looks/slide_away_bar_test.dart` — harness: `StatefulWidget` + `SingleTickerProviderStateMixin`, `AnimationController(vsync: this)`; `initState` — `value = widget.shown ? 1 : 0`; `didUpdateWidget` — `animateTo(shown ? 1 : 0)`; `build`: `Scaffold(appBar: SlideAwayBar(key: Key('slide-bar'), animation: _ctrl, child: AppBar(title: Text('Образы'))), body: Text('тело'))`:

```dart
testWidgets('takes full toolbar height when visible', (tester) async {
  await pumpHarness(tester, shown: true);
  expect(tester.getSize(find.byKey(const Key('slide-bar'))).height, kToolbarHeight);
  expect(
    tester.widget<SlideAwayBar>(find.byKey(const Key('slide-bar'))).preferredSize.height,
    kToolbarHeight,
  );
});

testWidgets('collapses to zero when hidden and restores back', (tester) async {
  await pumpHarness(tester, shown: true);
  await pumpHarness(tester, shown: false);
  await tester.pumpAndSettle();
  expect(tester.getSize(find.byKey(const Key('slide-bar'))).height, 0);

  await pumpHarness(tester, shown: true);
  await tester.pumpAndSettle();
  expect(tester.getSize(find.byKey(const Key('slide-bar'))).height, kToolbarHeight);
});
```

`test/ui/looks/looks_density_test.dart` — скопировать из `looks_screen_test.dart`: helpers `buildWardrobe()` (все сезоны), `wrap()` (сигнатура `LooksScreen(...)` — взять из файла), stub-сервис с `results:` из 8 × `Recommendation(itemIds: ['a','b'], styleScore: 90, reasons: const [], isNew: false)`:

```dart
testWidgets('panel takes 2/10 and the feed 8/10 of the body', (tester) async {
  await tester.pumpWidget(wrap(stubWith8()));
  await tester.pumpAndSettle();
  final selector = tester.getRect(find.byKey(const Key('context-selector')));
  final list = tester.getRect(find.byKey(const Key('looks-list')));
  expect(list.height / selector.height, inInclusiveRange(3.6, 4.4));
});

testWidgets('menu hides after scrolling down and returns after scrolling up', (tester) async {
  await tester.pumpWidget(wrap(stubWith8()));
  await tester.pumpAndSettle();
  expect(tester.getSize(find.byKey(const Key('looks-appbar'))).height, kToolbarHeight);

  await tester.drag(find.byKey(const Key('looks-list')), const Offset(0, -80));
  await tester.pumpAndSettle();
  expect(tester.getSize(find.byKey(const Key('looks-appbar'))).height, 0);

  await tester.drag(find.byKey(const Key('looks-list')), const Offset(0, 130));
  await tester.pumpAndSettle();
  expect(tester.getSize(find.byKey(const Key('looks-appbar'))).height, kToolbarHeight);
});

testWidgets('scrolling the context panel does not hide the menu', (tester) async {
  await tester.pumpWidget(wrap(stubWith8()));
  await tester.pumpAndSettle();
  await tester.drag(find.byType(SingleChildScrollView), const Offset(0, -80));
  await tester.pumpAndSettle();
  expect(tester.getSize(find.byKey(const Key('looks-appbar'))).height, kToolbarHeight);
});
```

- [ ] **Step 2: Прогнать — FAIL** (нет `slide_away_bar.dart` → compilation error теста; flex-тест — ratio ≈ 2/7 ≈ 2.8).

- [ ] **Step 3: Реализовать `lib/ui/looks/slide_away_bar.dart`** по сигнатуре из Produces.

- [ ] **Step 4: Реализовать в `looks_screen.dart`**

- `late final AnimationController _menuAnim = AnimationController(vsync: this, duration: const Duration(milliseconds: 200));` + `initState`: `value = 1` и `_menuAnim.addListener(() => setState(() {}))` (перестройка Scaffold = перечитывание `preferredSize` каждый кадр → плавный reflow); в `dispose` — снять слушатель и `dispose()`.
- Счётчики скролла: `double? _lastListPixels; double _downAccum = 0; double _upAccum = 0; bool _menuVisible = true;`
- `bool _onListScroll(ScrollNotification n)`: вычислить `delta = n.metrics.pixels - (_lastListPixels ?? n.metrics.pixels)`; `delta > 0` → `_upAccum = 0; _downAccum += delta;` если `_downAccum >= 60 && _menuVisible` → `_menuVisible = false; _menuAnim.animateTo(0);`; `delta < 0` — симметрично с `_showAfterPx = 120` и `animateTo(1)`; аккумуляторы сбрасывать при смене направления. Всегда `return false`.
- Обернуть список: `Expanded(flex: 8, child: NotificationListener<ScrollNotification>(onNotification: _onListScroll, child: _buildContent()))` (панель контекста — сосед, уведомления списка её не задевают).
- `appBar:` → `SlideAwayBar(key: const Key('looks-appbar'), animation: _menuAnim, child: AppBar(...))`.

- [ ] **Step 5: Прогнать оба новых тест-файла — PASS; весь `flutter.bat test` — PASS** (phone-тест `keeps Apply visible...` обязан пройти).

- [ ] **Step 6: Коммит** (`slide_away_bar.dart`, `looks_screen.dart`, 2 теста; `feat: denser looks panel and auto-hiding app bar`).

---

### Task 5: Плавающая стеклянная нижняя панель (`GlassBar`)

**Files:**
- Modify: `lib/ui/theme/glass.dart` (`GlassBar`)
- Test (create): `test/ui/theme/glass_bar_floating_test.dart`

**Interfaces:**
- Consumes: токены `AppSpacing.md` (12), `AppColors.glassEdge`, `AppColors.glassShadow` (`0x14000000`).
- Produces: `GlassBar` — `borderRadius` default `BorderRadius.all(Radius.circular(28))`; корневой `Padding(EdgeInsets.fromLTRB(12, 0, 12, 12))`; стеко `Padding → DecoratedBox(boxShadow: [BoxShadow(color: AppColors.glassShadow, blurRadius: 16, offset: Offset(0, 6))]) → ClipRRect(borderRadius) → BackdropFilter(blur 22) → DecoratedBox(gradient: [0x99FFFFFF, 0x66FFFFFF] top→bottom, border: Border.all(glassEdge)) → child`. Тень — ДО ClipRRect (иначе обрежется).

- [ ] **Step 1: Падающий тест (новый файл)**

```dart
testWidgets('GlassBar floats: margin 12, full radius, softer gradient, rim and shadow', (tester) async {
  await tester.pumpWidget(
    MaterialApp(home: Scaffold(body: GlassBar(child: const SizedBox(height: 56)))),
  );
  final padding = tester.widget<Padding>(
    find.descendant(of: find.byType(GlassBar), matching: find.byType(Padding)).first,
  );
  expect(padding.padding, const EdgeInsets.fromLTRB(12, 0, 12, 12));

  final clip = tester.widget<ClipRRect>(
    find.descendant(of: find.byType(GlassBar), matching: find.byType(ClipRRect)).first,
  );
  expect((clip.borderRadius as BorderRadius).topLeft, const Radius.circular(28));

  final boxes = tester
      .widgetList<DecoratedBox>(find.descendant(of: find.byType(GlassBar), matching: find.byType(DecoratedBox)))
      .map((w) => w.decoration! as BoxDecoration)
      .toList();
  expect(boxes.any((d) => (d.boxShadow?.isNotEmpty ?? false)), isTrue);
  final glass = boxes.firstWhere((d) => d.gradient != null);
  final colors = (glass.gradient! as LinearGradient).colors;
  expect(colors.first.a, closeTo(0x99 / 255, 0.001));
  expect(colors.last.a, closeTo(0x66 / 255, 0.001));
  expect(glass.border!.top.width, 1);
  expect(glass.border!.bottom.width, 1);
  expect(glass.border!.left.width, 1);
  expect(glass.border!.right.width, 1);
});
```

- [ ] **Step 2: Прогнать — FAIL** (padding/radius/альфа не те).

- [ ] **Step 3: Реализовать `GlassBar` по Produces** (тело build переписать, параметры `child`/`borderRadius` сохранить).

- [ ] **Step 4: Прогнать новый тест — PASS; весь `flutter.bat test` — PASS** (существующий `glass_test.dart` не трогаем — он про `GlassCard`/`GlassSheet`).

- [ ] **Step 5: Коммит** (`glass.dart` + тест; `feat: floating translucent bottom glass bar`).

---

### Task 6: Экран «Оценка»

**Files:**
- Create: `lib/ui/evaluation/evaluation_screen.dart`
- Test (create): `test/ui/evaluation/evaluation_screen_test.dart`

**Interfaces:**
- Consumes: `WardrobeRepository.getAll()`, `OutfitRepository.save(Outfit)`, `const StyleEngine().evaluate(items, context) → StyleEvaluation` (`score`, `passes`, `messages`, `violations`), `ContextSelector(initial:, onChanged:)` (без `onConfirmed` — без кнопки «Применить»), `GlassBackground`, `glassAppBarBackdrop()`, `GlassCard`, `Outfit(id:, name:, itemIds:, context:, createdAt:)`.
- Produces:
  - `class EvaluationScreen extends StatefulWidget` — `{required WardrobeRepository wardrobe, required OutfitRepository outfits}`; root `Scaffold` c `key: Key('evaluation-screen')`.
  - Keys: `evaluation-loading`, `evaluation-empty` («В гардеробе пока нет вещей»), `evaluation-hint` («Выберите вещи, чтобы оценивать образ»), `evaluate-button`, `eval-item-$id` (ChoiceChip), `evaluation-score`, `evaluation-verdict`, `save-look-button`.
  - Вердикт: `!passes` → «Не подходит»; `violations.isEmpty` → «Подходит»; иначе → «Есть замечания».
  - Сохранение: без диалога — `Outfit(id: 'outfit-${now.microsecondsSinceEpoch}', name: 'Мой образ', itemIds: выбранные (в порядке гардероба), context: _context, createdAt: now)` + снекбар «Образ сохранён»; повторный тап заблокирован (`_saved`).
  - Смена контекста через `ContextSelector.onChanged` очищает `_evaluation` (`_saved` не трогает).
  - Раскладка — как в «Образах»: `Column[Flexible(flex: 2, ContextSelector), Divider, Expanded(flex: 8, _buildContent)]`; `appBar: AppBar(title: Text('Оценка'), flexibleSpace: glassAppBarBackdrop())` (без авто-скрытия).

- [ ] **Step 1: Падающий тест (новый файл)**

Helpers: `WardrobeItem item(String name, {ItemCategory category = ItemCategory.top, Set<Season> seasons = Season.values.toSet()})` (casual/solid, colors `['#000000']`, `createdAt: DateTime.utc(2026, 12, 1)`, id `id-$name`); `pumpEval(tester, {wardrobe, outfits})` → `MaterialApp(theme: AppTheme.light(), home: EvaluationScreen(wardrobe: ..., outfits: ...))` + `pumpAndSettle`.

```dart
testWidgets('empty selection shows the hint and disables evaluate', (tester) async {
  await pumpEval(tester, wardrobe: InMemoryWardrobeRepository(initialItems: [item('Рубашка')]));
  expect(find.byKey(const Key('evaluation-hint')), findsOneWidget);
  expect(tester.widget<ElevatedButton>(find.byKey(const Key('evaluate-button'))).onPressed, isNull);
  expect(find.byKey(const Key('evaluation-score')), findsNothing);
});

testWidgets('evaluates a complete matching combination with verdict Podkhodit', (tester) async {
  await pumpEval(tester, wardrobe: InMemoryWardrobeRepository(initialItems: [
    item('Рубашка', category: ItemCategory.top),
    item('Брюки', category: ItemCategory.bottom),
    item('Туфли', category: ItemCategory.shoes),
  ]));
  await tester.tap(find.byKey(const Key('eval-item-id-Рубашка')));
  await tester.tap(find.byKey(const Key('eval-item-id-Брюки')));
  await tester.tap(find.byKey(const Key('eval-item-id-Туфли')));
  await tester.tap(find.byKey(const Key('evaluate-button')));
  await tester.pumpAndSettle();
  expect(tester.widget<Text>(find.byKey(const Key('evaluation-score'))).data, '100');
  expect(tester.widget<Text>(find.byKey(const Key('evaluation-verdict'))).data, 'Подходит');
});

testWidgets('one wrong-season item yields named reason and Est zamечania', (tester) async {
  await pumpEval(tester, wardrobe: InMemoryWardrobeRepository(initialItems: [
    item('Рубашка', category: ItemCategory.top, seasons: const {Season.winter}),
    item('Брюки', category: ItemCategory.bottom),
    item('Туфли', category: ItemCategory.shoes),
  ]));
  await tester.tap(find.byKey(const Key('eval-item-id-Рубашка')));
  await tester.tap(find.byKey(const Key('eval-item-id-Брюки')));
  await tester.tap(find.byKey(const Key('eval-item-id-Туфли')));
  await tester.tap(find.byKey(const Key('evaluate-button')));
  await tester.pumpAndSettle();
  expect(tester.widget<Text>(find.byKey(const Key('evaluation-score'))).data, '95');
  expect(tester.widget<Text>(find.byKey(const Key('evaluation-verdict'))).data, 'Есть замечания');
  expect(find.text('«Рубашка» не подходит для лета'), findsOneWidget);
});

testWidgets('saving stores selected items with the current context', (tester) async {
  final outfits = InMemoryOutfitRepository();
  await pumpEval(
    tester,
    wardrobe: InMemoryWardrobeRepository(initialItems: [item('Рубашка'), item('Брюки')]),
    outfits: outfits,
  );
  await tester.tap(find.byKey(const Key('eval-item-id-Рубашка')));
  await tester.tap(find.byKey(const Key('eval-item-id-Брюки')));
  await tester.tap(find.byKey(const Key('evaluate-button')));
  await tester.pumpAndSettle();
  await tester.tap(find.byKey(const Key('save-look-button')));
  await tester.pumpAndSettle();

  final saved = await outfits.getAll();
  expect(saved, hasLength(1));
  expect(saved.single.itemIds, ['id-Рубашка', 'id-Брюки']);
  expect(saved.single.context, const OutfitContext());
  expect(saved.single.name, 'Мой образ');
  expect(find.text('Образ сохранён'), findsOneWidget);
});

testWidgets('changing context clears the stale evaluation', (tester) async {
  await pumpEval(tester, wardrobe: InMemoryWardrobeRepository(initialItems: [item('Кепка', seasons: const {Season.winter})]));
  await tester.tap(find.byKey(const Key('eval-item-id-Кепка')));
  await tester.tap(find.byKey(const Key('evaluate-button')));
  await tester.pumpAndSettle();
  expect(find.byKey(const Key('evaluation-score')), findsOneWidget);

  await tester.tap(find.byKey(const Key('season-winter')));
  await tester.pumpAndSettle();
  expect(find.byKey(const Key('evaluation-score')), findsNothing);
});
```

- [ ] **Step 2: Прогнать — FAIL** (файла нет → compilation error).

- [ ] **Step 3: Реализовать `lib/ui/evaluation/evaluation_screen.dart`** по Produces: загрузка `wardrobe.getAll()` в `initState` (`_loading` → `evaluation-loading`), выбор в `Set<String> _selected`, `_onEvaluate` (`const StyleEngine().evaluate` по выбранным в порядке гардероба), `_onSave` (см. Produces; `if (!mounted) return` после `await`), контент — `ListView` с `Wrap` чипов + hint + кнопка + (если оценка) `GlassCard` (score `headlineMedium` + вердикт `titleMedium` + `messages` построчно) + кнопка сохранения.

- [ ] **Step 4: Прогнать новый тест — PASS; весь `flutter.bat test` — PASS.**

- [ ] **Step 5: Коммит** (`evaluation_screen.dart` + тест; `feat: evaluation tab with local StyleEngine scoring and one-tap save`).

---

### Task 7: 4-я вкладка «Оценка» в навигации

**Files:**
- Modify: `lib/main.dart` (`_RootShell`)
- Modify: `lib/app/app_shell.dart` (placeholder-шелл — поддержать паритет; существующие assert'ы не считают destinations, ломаются только имена/ключи — их не меняем)
- Test (create): `test/app/evaluation_tab_test.dart`

**Interfaces:**
- Consumes: Task 6 `EvaluationScreen(wardrobe:, outfits:)`; существующие `widget.wardrobe`, `widget.outfits` в `_RootShell`.
- Produces: порядок вкладок **Гардероб / Образы / Оценка / Профиль** в обоих шеллах; иконки `Icons.grade_outlined` / `Icons.grade`, label `Оценка`; в `DresseeShell` — `_PlaceholderPage(key: Key('evaluation-page'), title: 'Оценка', description: 'Здесь вы оцените свой образ.')`.

- [ ] **Step 1: Падающий тест (новый файл)**

```dart
testWidgets('DresseeApp opens the Evaluation tab with its screen', (tester) async {
  await tester.pumpWidget(DresseeApp(
    wardrobe: InMemoryWardrobeRepository(),
    outfits: InMemoryOutfitRepository(),
    library: InMemoryLibraryRepository(),
  ));
  await tester.pumpAndSettle();

  for (final label in const ['Гардероб', 'Образы', 'Оценка', 'Профиль']) {
    expect(find.text(label), findsWidgets, reason: 'missing tab $label');
  }
  await tester.tap(find.text('Оценка'));
  await tester.pumpAndSettle();
  expect(find.byKey(const Key('evaluation-screen')), findsOneWidget);
});

testWidgets('DresseeShell placeholder navigates to evaluation page', (tester) async {
  await tester.pumpWidget(const MaterialApp(home: DresseeShell()));
  await tester.pumpAndSettle();
  await tester.tap(find.text('Оценка'));
  await tester.pumpAndSettle();
  expect(find.byKey(const Key('evaluation-page')), findsOneWidget);
});
```

- [ ] **Step 2: Прогнать — FAIL** (нет вкладки `Оценка`).

- [ ] **Step 3: Реализовать**

- `main.dart`: import `ui/evaluation/evaluation_screen.dart`; в `_pages` после `LooksScreen` вставить `EvaluationScreen(wardrobe: widget.wardrobe, outfits: widget.outfits)`; в `destinations` после «Образы» — `NavigationDestination(icon: Icon(Icons.grade_outlined), selectedIcon: Icon(Icons.grade), label: 'Оценка')`.
- `app_shell.dart`: `_PlaceholderPage` с `Key('evaluation-page')` на позиции 2 + destination с теми же иконками/лейблом.

- [ ] **Step 4: Прогнать новый тест — PASS; весь `flutter.bat test` — PASS** (`widget_test.dart` и `app_shell_test.dart` обязаны пройти — они не считают destinations).

- [ ] **Step 5: Коммит** (`main.dart`, `app_shell.dart`, тест; `feat: fourth Evaluation tab in navigation`).

---

### Task 8: Документация + финальная верификация

**Files:**
- Modify (вне репо): `/mnt/c/Users/Дмитрий/Downloads/Dressee.md` — отметить закрытые пункты fixes 1.1, запись в changelog.
- Commit: `docs/superpowers/specs/2026-12-18-dressee-fixes-1.1-design.md` + `docs/superpowers/plans/2026-12-19-dressee-fixes-1.1.md`.

**Interfaces:** без кода; шаги верификации ниже — общий итоговый гейт.

- [ ] **Step 1: Полный `flutter.bat test`** — все старые + новые зелёные; озвучить итоговое число.
- [ ] **Step 2: `flutter.bat analyze`** — 0 issues.
- [ ] **Step 3: Сборки:** `flutter.bat build web` и `flutter.bat build apk --debug` (debug — из основного репо; release при необходимости — только из ASCII-копии по рецепту в README, в эту задачу не входит).
- [ ] **Step 4: Headless-смок web** (порт 8077, `python3 -m http.server` в `build/web`, Playwright из `/tmp/opencode/pwtest` + `LD_LIBRARY_PATH=/tmp/opencode/pwlibs`):
  - панель контекста на «Образах» плотнее (высота панели ≈ 2/10 тела);
  - индикатор секций: активная маркер-иконка меняется после скролла панели;
  - прокрутка ленты вниз → нижнее меню/верхнее меню скрыты (AppBar высота 0), вверх — вернулось;
  - вкладка «Оценка»: выбор вещи → «Оценить» → score/вердикт → «Сохранить как образ» → снекбар.
  - Убить сервер `[h]ttp.server 8077` (экранированно).
- [ ] **Step 5: Обновить `Downloads/Dressee.md`** — галочки по закрытым пунктам + changelog-строка (показать пользователю, что изменилось).
- [ ] **Step 6: Финальный коммит доков** — показать `git status --short`, закоммитить дизайн-док и план (`docs: design and implementation plan for dressee fixes 1.1`). **Не пушить.**
- [ ] **Step 7: Итог пользователю** — список коммитов, изменённых файлов, результаты тестов/анализа/сборок/смока; ручная проверка на устройстве — на пользователя.
