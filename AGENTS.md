# AGENTS — dressee

Короткие правила для любой задачи. В начале читать `SPEC.md`, `PLAN.md`,
`PROGRESS.md` и продолжать с указанного шага.

## Запуск и проверка

Flutter не в PATH. Проект: `C:\Диск D\dressee` (не-ASCII путь).

В Windows-терминале:
```
cd "C:\Диск D\dressee"
C:\src\flutter\bin\flutter.bat pub get
C:\src\flutter\bin\flutter.bat analyze
C:\src\flutter\bin\flutter.bat test
C:\src\flutter\bin\flutter.bat build web
C:\src\flutter\bin\flutter.bat build apk --debug
```

Из WSL (путь проекта с кириллицей, использовать короткий путь):
```
cmd.exe /c 'cd /d C:\D6F52~1\dressee && C:\src\flutter\bin\flutter.bat test'
```

Один тест/каталог:
```
C:\src\flutter\bin\flutter.bat test test\domain
```

## Обязательный порядок

1. Checkpoint-коммит текущего состояния перед новой задачей.
2. Сначала тест по `SPEC.md`, запустить и убедиться, что падает.
3. Затем код до зелёного теста.
4. Запустить все тесты и `analyze`.
5. Перед коммитом показать список изменённых файлов.

## Нельзя без разрешения

- Менять или удалять существующие тесты.
- Менять `SPEC.md`, `PLAN.md`, `PROGRESS.md`, `AGENTS.md`.
- Добавлять зависимости в `pubspec.yaml`.
- Пушить в GitHub/remote, публиковать, делать force-push.
- Трогать файлы вне зоны своей задачи.

## Зона задачи

Работать только в своём Git Worktree и только с файлами, указанными в `PLAN.md`
для этой задачи. `lib/main.dart` и `test/widget_test.dart` не трогать до T16.

## Возобновление после паузы

Новый чат/сессия: «Прочитай SPEC.md, PLAN.md, PROGRESS.md, AGENTS.md и продолжи
с “Следующий шаг” в PROGRESS.md». Не переделывать уже слитые задачи; сверяться с
журналом и `git log`.
