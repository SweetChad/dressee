# PLAN — dressee

Порядок работ поSPEC. Задачи сгруппированы по волнам: внутри волны задачи
независимы и могут делаться параллельно в отдельных Git Worktree; между волнами —
зависимости.

## Правила работы

- Перед новой задачей — checkpoint-коммит текущего состояния.
- TDD: сначала падающий тест по SPEC, затем код до зелёного.
- После задачи — `flutter analyze` и **все** тесты проекта.
- Существующие тесты не менять/не удалять без разрешения.
- Не пушить на GitHub/в любой remote, ничего не публиковать.
- Файлы `SPEC.md`, `PLAN.md`, `PROGRESS.md`, `AGENTS.md` меняет только оркестратор.
- Одна задача — один worktree и одна ветка `feature/<id>-<slug>`.
- Перед коммитом показывать список изменённых файлов.

## Соглашения

- Worktree: `C:\src\wt-<id>` (WSL: `/mnt/c/src/wt-<id>`).
- Ветка: `feature/<id>-<slug>`.
- Flutter: `C:\src\flutter\bin\flutter.bat` (в PATH не добавлен).
- Проект: `C:\Диск D\dressee`; Android-сборка — только из этого пути.

## Сводная таблица задач

| ID | Задача | Функции SPEC | Зависит от | Что можно трогать | Проверка |
|----|--------|--------------|------------|-------------------|----------|
| T1 | Доменные модели и JSON | F1,F2,F4,F5,F6,F9 | — | `lib/domain/**`, `test/domain/**` | `flutter test test/domain`, `analyze` |
| T2 | Тема и токены дизайна | F12,F13 (UI-основа) | — | `lib/ui/theme/**`, `test/ui/theme_test.dart` | `flutter test test/ui/theme_test.dart`, `analyze` |
| T3 | Каркас приложения и навигация | F12,F13 | — | `lib/app/**`, `test/app/**` | `flutter test test/app`, `analyze` |
| T4 | Репозитории: интерфейсы + in-memory | F1,F2,F5,F9,F11 | T1 | `lib/data/**`, `test/data/**` | `flutter test test/data`, `analyze` |
| T5 | Движок правил стиля | F7 | T1 | `lib/domain/rules/**`, `test/rules/**` | `flutter test test/rules`, `analyze` |
| T6 | Сервис распознавания: интерфейс + заглушка | F3 | T1 | `lib/services/recognition/**`, `test/services/recognition/**` | `flutter test test/services/recognition`, `analyze` |
| T7 | Движок рекомендаций | F6 | T1,T4,T5 | `lib/domain/recommendation/**`, `test/recommendation/**` | `flutter test test/recommendation`, `analyze` |
| T8 | Экран гардероба | F1,F5 | T1,T2,T3,T4 | `lib/ui/wardrobe/**`, `test/ui/wardrobe/**` | `flutter test test/ui/wardrobe`, `analyze` |
| T9 | Выбор контекста (сезон/погода/время) | F4 | T2,T3,T4 | `lib/ui/context/**`, `test/ui/context/**` | `flutter test test/ui/context`, `analyze` |
| T10 | Экран рекомендаций | F6,F8 | T2,T3,T7,T9 | `lib/ui/looks/**`, `test/ui/looks/**` | `flutter test test/ui/looks`, `analyze` |
| T11 | Избранное и история | F9 | T4,T8 | `lib/ui/profile/**`, `lib/data/library/**`, `test/**` | `flutter test`, `analyze` |
| T12 | Шеринг образа | F10 | T1,T2,T3 | `lib/services/share/**`, `test/services/share/**` | `flutter test test/services/share`, `analyze` |
| T13 | Провайдер референсов | F8 | T1,T4,T6 | `lib/services/references/**`, `test/services/references/**` | `flutter test test/services/references`, `analyze` |
| T14 | Локальное сохранение данных | F11 | T4 | `lib/data/local/**`, `test/data/local/**` | `flutter test test/data/local`, `analyze` |
| T15 | Опциональная синхронизация | F11 | T4,T11,T14 | `lib/data/sync/**`, `test/data/sync/**` | `flutter test test/data/sync`, `analyze` |
| T16 | Интеграция в main.dart и замена шаблонного теста | F12,F13 | все | `lib/main.dart`, `test/widget_test.dart` | `flutter test`, `flutter analyze` |
| T17 | Финальная проверка DoD Android+Web | F12,F13 | T16 | только отчёты | `flutter build apk --debug`, `flutter build web`, ручной чек-лист |

## Независимые задачи (можно параллелить)

Помечены группы: задачи внутри группы не зависят друг от друга.

- **Группа A (Волна 1): T1, T2, T3.**
- **Группа B (Волна 2): T4, T5, T6** — все зависят от T1, но не друг от друга.
- **Группа C (Волна 3): T7, T8, T9** — разные зависимости, но между собой независимы.
- **Группа D (Волна 4): T10, T11, T12** — между собой независимы.
- T13, T14, T15, T16, T17 — последовательно (или после своих зависимостей).

## Порядок выполнения

1. **Волна 0 (готово):** каркас Flutter + документы, checkpoint-коммит.
2. **Волна 1 (параллельно):** T1, T2, T3 → ревью → слияние по одному → все тесты.
3. **Волна 2 (параллельно):** T4, T5, T6 → ревью → слияние → все тесты.
4. **Волна 3 (параллельно):** T7, T8, T9 → ревью → слияние → все тесты.
5. **Волна 4 (параллельно):** T10, T11, T12 → ревью → слияние → все тесты.
6. **Волна 5:** T13 → T14 → T15, после каждого — все тесты.
7. **Волна 6:** T16 (требует явного разрешения на замену шаблонного теста) → T17.

## Как проверяется каждая задача (общее)

- Падающий тест до реализации (зафиксировать вывод в отчёте).
- После реализации: целевые тесты, затем `flutter test` целиком и
  `flutter analyze` без ошибок.
- Ревью диффа: нет лишних файлов, нет правок чужих зон, тесты не удалены.
- Слияние: по одной задаче, после каждого слияния — все тесты.
