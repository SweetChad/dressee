# Правки из Dressee.md — план реализации

**Цель:** выполнить конкретные правки из `Dressee.md`, не нарушая SPEC,
TDD и ограничение «без новых зависимостей».

**Архитектура:**
- `ContextSelector` становится компактным (`~2/3` отступов), а «Применить»
  закрепляется внизу панели и всегда видно; в `LooksScreen` верхняя панель
  занимает `2/7` высоты вместо `3/7`.
- `DominantColorExtractor` оценивает фон по рамке изображения, заливает
  связную область фона и исключает её из палитры; если фон не доминирует или
  вещь занимает почти весь кадр — работает прежний алгоритм.
- `ItemNameSuggester` в UI заменяет заглушки `Top`/`Dress`/`Bottom` на
  русское название вида «Красное платье» / «Синие джинсы» по категории,
  цвету и ключевым словам имени файла; пользовательские названия сохраняются.
- В `BatchAddSheet` выпадающие списки получают `isExpanded: true`, карточка
  проверяется на узком телефоне.
- «Жидкое стекло» реализуется средствами Flutter (`BackdropFilter`,
  полупрозрачные градиенты, светлая кромка, мягкие блики фона) без
  подключения веб-библиотеки и без новых пакетов.

**Стек:** Flutter/Dart, `dart:ui`, `material_ui`; новых зависимостей нет.

**Спецификация:** `SPEC.md`, `Dressee.md`.

## Глобальные ограничения
- TDD: сначала падающий тест, затем реализация; все тесты проекта зелёные.
- Существующие тесты не менять и не удалять.
- Не коммитить и не пушить без показа изменённых файлов пользователю.
- Русский интерфейс; офлайн и local-first; фото не уходят в сеть.
- Документация честно описывает ограничения.

## Review Focus
- Фото с однотонным фоном и вещью в центре: фон не должен попадать в цвета.
- Однотонное фото/фон на весь кадр: палитра не должна стать пустой.
- Пользователь ввёл своё название или сервис вернул осмысленное имя — не
  перезаписывать его шаблоном.
- Узкий экран 320–360 px: быстрое добавление и раскрытые поля без overflow.
- «Применить» видно и нажимается без прокрутки на телефоне.

---

### Задача 1: Компактный контекст и закреплённая кнопка «Применить»

**Файлы:** `lib/ui/context/context_selector.dart`,
`lib/ui/looks/looks_screen.dart`,
`test/ui/looks/looks_screen_test.dart`.

- [x] Тест: на 360×640 `context-confirm` виден без `ensureVisible`, панель
  `context-selector` занимает меньше 35% экрана.
- [x] Тест падает.
- [x] `ContextSelector`: `Column` из прокручиваемой части и закреплённой
  нижней панели с кнопкой; вертикальные интервалы `xl → lg`, интервалы
  chips `sm → 5`, заголовок-чипы `sm → 5`, padding `lg → md`.
- [x] `LooksScreen`: `flex: 2` для контекста и `flex: 5` для списка.
- [x] Тест и все тесты проходят.

### Задача 2: Отделение фона от вещи в палитре

**Файлы:** `lib/services/recognition/dominant_color_extractor.dart`,
`test/services/recognition/dominant_color_extractor_test.dart`.

- [x] Тесты: белый фон + красный объект в центре → только красный;
  фон с двумя оттенками вокруг объекта; однотонный кадр и пёстрая рамка
  сохраняют прежнее поведение.
- [x] Тесты падают.
- [x] Добавить параметры `removeBackground`, `backgroundTolerance = 48`,
  `backgroundMinShare = 0.65`, `minForegroundShare = 0.10`; оценка цвета
  рамки по квантованным корзинам, BFS-заливка связного фона от рамки,
  fallback на все непрозрачные пиксели.
- [x] Тесты и все тесты проходят.

### Задача 3: Умные русские названия вещей

**Файлы:** создать `lib/services/recognition/item_name_suggester.dart`;
изменить `lib/ui/wardrobe/add_item_sheet.dart`,
`lib/ui/wardrobe/batch_add_sheet.dart`,
`lib/ui/wardrobe/wardrobe_screen.dart`;
тесты: новый `test/services/recognition/item_name_suggester_test.dart`,
новый сценарий в `test/ui/wardrobe/photo_color_recognition_test.dart`.

- [x] Юнит-тесты: «Красное платье», «Белая рубашка» по пути `shirt`,
  «Синие джинсы», «Белые кроссовки», «Чёрное платье» для `IMG_001`,
  сохранение осмысленного `suggestedName` (`Летнее платье`).
- [x] Widget-тест: сервис вернул `suggestedName: 'Dress'` и белый цвет —
  в форме появляется «Белое платье», а не `Dress`.
- [x] Тесты падают.
- [x] Реализовать `ItemNameSuggester.suggest({category, colors, sourcePath,
  suggestedName})`: палитра базовых цветов + согласование рода/числа,
  словарь ключевых слов пути, замена только пустых/шаблонных имён
  (`Top`, `Bottom`, `Dress`, `Shoes`, ...).
- [x] Подключить в `AddItemSheet`, `BatchAddSheet`, `WardrobeScreen`.
- [x] Тесты и все тесты проходят.

### Задача 4: Overflow в быстром добавлении

**Файлы:** `lib/ui/wardrobe/batch_add_sheet.dart`,
`test/ui/wardrobe/batch_add_test.dart`.

- [x] Тест: на 320×720 открыть быстрое добавление, выбрать фото, раскрыть
  поля — `tester.takeException()` равен `null`.
- [x] Тест падает с overflow.
- [x] `isExpanded: true` у `DropdownButtonFormField` категории и узора,
  компактные отступы при необходимости.
- [x] Тест и все тесты проходят.

### Задача 5: Оформление «жидкое стекло» без новых зависимостей

**Файлы:** создать `lib/ui/theme/glass.dart`;
изменить `lib/ui/theme/app_colors.dart`, `app_theme.dart`,
`lib/ui/looks/looks_screen.dart`, `lib/ui/wardrobe/wardrobe_screen.dart`,
`lib/ui/profile/profile_screen.dart`, `lib/ui/wardrobe/add_item_sheet.dart`,
`lib/ui/wardrobe/batch_add_sheet.dart`, `lib/ui/looks/add_outfit_sheet.dart`,
`lib/main.dart`; тест `test/ui/theme/glass_test.dart`.

- [x] Тесты: `GlassCard` содержит `BackdropFilter` и дочерний виджет;
  тема использует прозрачный AppBar и полупрозрачный фон полей ввода.
- [x] Тесты падают.
- [x] `GlassBackground` (мягкий градиент + цветные блики), `GlassPanel`
  (`BackdropFilter` + градиент + светлая кромка + тень), `GlassCard`,
  `GlassBar`, `GlassSheet`, `glassAppBarBackdrop()`.
- [x] Заменить `Card` на `GlassCard` в экранах, обернуть экраны в
  `GlassBackground`, AppBar — с размытой подложкой, нижнюю навигацию — в
  `GlassBar`, bottom sheets — в `GlassSheet` с прозрачным фоном route.
- [x] Тема: прозрачный AppBar, полупрозрачные поля/кнопки, стеклянная
  навигация; токены `AppColors` сохраняют существующие значения.
- [x] Тесты и все тесты проходят, `flutter analyze` без замечаний.

### Задача 6: Документация и проверка

**Файлы:** `USER_GUIDE.md`, `README.md`, `PROGRESS.md`.

- [x] Описать отделение фона (и ограничение: однотонный фон/вещь на весь
  кадр), умные названия, компактный контекст, стеклянный интерфейс.
- [x] Прогнать все тесты и `flutter analyze`.
- [x] Показать изменённые файлы пользователю; не коммитить/не пушить без
  подтверждения.
