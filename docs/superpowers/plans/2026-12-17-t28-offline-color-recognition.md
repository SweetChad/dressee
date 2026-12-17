# T28 step 1 — офлайн-определение доминирующих цветов по фото

## Цель и границы

Закрыть первую часть F3 SPEC: сервис распознавания предлагает реальные
доминирующие цвета по пикселям фото без сети, аккаунта и новых зависимостей.
Категория/название/узор пока берутся из существующей эвристики по имени файла
(`StubRecognitionService`), а модель для категории/узора — следующий шаг T28.

- Данные не покидают устройство/браузер.
- Фото декодируется через встроенный `dart:ui`; для скорости анализ идёт по
  уменьшенной копии (ширина 64 px).
- Любое предложение остаётся редактируемым в существующих формах.
- Если файл фото недоступен/повреждён, сервис бросает ошибку, а UI уже
  показывает «Не удалось распознать фото», сохраняет фото и оставляет ручной
  ввод — fallback F3 без падения.
- В тестах по умолчанию (`WardrobeScreen`/`AddItemSheet`) остаётся
  `StubRecognitionService`, чтобы не ломать существующие тесты; в `main.dart`
  подключается `LocalRecognitionService`.

## Файлы и интерфейсы

1. `lib/services/recognition/dominant_color_extractor.dart`
   - `class ColorAnalysis { List<String> colors; double dominantShare; }`
   - `class DominantColorExtractor`:
     - `extract(Uint8List rgba, {required int width, required int height})`
       возвращает до 3 цветов `#RRGGBB` по убыванию доли пикселей.
     - игнорирует пиксели с alpha < 128;
     - квантует RGB по 5 битам, усредняет исходные цвета корзины;
     - объединяет близкие цвета (евклидово расстояние < 48);
     - отбрасывает цвета с долей < 5%, всегда оставляя самый частый;
     - `dominantShare` — доля самого частого кластера среди непрозрачных
       пикселей;
     - некорректные размеры/буфер — `ArgumentError`, нет непрозрачных пикселей —
       `FormatException`.
2. `lib/services/recognition/recognition_image_loader.dart` (+ `_io`, `_web`,
   `_stub`)
   - `Future<Uint8List> loadRecognitionImageBytes(String path)`.
   - IO: `data:` URL через base64 или файл `File(path).readAsBytes()`.
   - Web: `data:` URL через base64 или XHR `arraybuffer` для `blob:`/URL.
   - Stub: `UnsupportedError`.
3. `lib/services/recognition/local_recognition_service.dart`
   - `LocalRecognitionService implements RecognitionService`
     с внедряемыми `fallback`, `DominantColorExtractor`, `loadBytes`.
   - Валидирует непустой путь (`ArgumentError`).
   - Берёт категорию/название/узор у `fallback`, заменяет цвета результатами
     анализа; уверенность `clamp(0.5 + 0.4 * dominantShare, 0, 1)`.
   - `recognizeOutfit`: цвета применяются ко всем элементам базового образа.
4. `lib/main.dart`
   - `DresseeApp` принимает необязательный `RecognitionService? recognition` и
     передаёт его в `WardrobeScreen`; `main()` передаёт
     `LocalRecognitionService()`.

## Тесты (сначала падающие)

1. `test/services/recognition/dominant_color_extractor_test.dart`
   - однотонный цвет, порядок частот, игнор прозрачности, слияние близких
     оттенков, лимит 3 цветов и порог 5%, ошибки размеров/пустого изображения.
2. `test/services/recognition/local_recognition_service_test.dart`
   - реальный PNG-файл (и `data:` URL) даёт цвет пикселей, категорию/имя из
     пути; уверенность однотонного выше смешанного; outfit из 2 вещей;
     пустой путь — `ArgumentError`; повреждённый файл — ошибка.
3. `test/ui/wardrobe/photo_color_recognition_test.dart`
   - `WardrobeScreen` + `LocalRecognitionService` с реальным PNG
     предзаполняет поле цвета; пользователь меняет цвет вручную, сохраняет —
     в репозиторий уходит исправленное значение.

## Проверка и завершение

- Целевые тесты → все тесты → `flutter analyze`.
- Обновить `USER_GUIDE.md`, `README.md`, `PROGRESS.md` (цвета по фото офлайн,
  категория/узор пока эвристика, ограничения).
- Показать изменённые файлы, закоммитить, слить в `main`, удалить worktree,
  прогнать все тесты и `analyze` на `main`, пересобрать web и debug APK.
