import 'package:dressee/domain/models/models.dart';
import 'package:dressee/services/recognition/recognition_service.dart';
import 'package:dressee/services/recognition/stub_recognition_service.dart';
import 'package:dressee/ui/theme/app_colors.dart';
import 'package:dressee/ui/theme/app_spacing.dart';
import 'package:material_ui/material_ui.dart';

import 'category_labels.dart';
import 'photo_picker.dart';

final RegExp _hexColorPattern = RegExp(r'^#[0-9A-Fa-f]{6}$');

/// Bottom-sheet form for adding a wardrobe item by hand or by photo.
///
/// Pops a [WardrobeItem] when saved, or `null` when cancelled.
class AddItemSheet extends StatefulWidget {
  const AddItemSheet({
    super.key,
    this.recognition,
    this.photoPicker,
  });

  /// Recognition service used by «Заполнить по фото».
  final RecognitionService? recognition;

  /// Photo source used by «Заполнить по фото».
  final PhotoPicker? photoPicker;

  @override
  State<AddItemSheet> createState() => _AddItemSheetState();
}

class _AddItemSheetState extends State<AddItemSheet> {
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _colorController = TextEditingController(
    text: '#1C1B1A',
  );
  final GlobalKey<FormFieldState<ItemCategory>> _categoryFieldKey =
      GlobalKey<FormFieldState<ItemCategory>>();
  final GlobalKey<FormFieldState<Pattern>> _patternFieldKey =
      GlobalKey<FormFieldState<Pattern>>();

  late final RecognitionService _recognition =
      widget.recognition ?? StubRecognitionService();
  late final PhotoPicker _photoPicker =
      widget.photoPicker ?? pickPhotoFromGallery;

  ItemCategory _category = ItemCategory.top;
  Pattern _pattern = Pattern.solid;
  String? _photoPath;
  String? _nameError;
  String? _colorError;
  String? _recognitionError;
  bool _recognizing = false;

  @override
  void dispose() {
    _nameController.dispose();
    _colorController.dispose();
    super.dispose();
  }

  Future<void> _fillFromPhoto() async {
    setState(() {
      _recognizing = true;
      _recognitionError = null;
    });

    try {
      final path = await _photoPicker();
      if (path == null) {
        return;
      }
      final result = await _recognition.recognizeItem(path);
      final primary = result.primary;
      if (primary == null) {
        throw StateError('no recognized items');
      }
      if (!mounted) {
        return;
      }
      setState(() {
        _photoPath = path;
        _nameController.text = primary.suggestedName?.trim() ?? '';
        _colorController.text = primary.colors.first;
        _category = primary.category;
        _pattern = primary.pattern;
        _nameError = null;
        _colorError = null;
      });
      _categoryFieldKey.currentState?.didChange(primary.category);
      _patternFieldKey.currentState?.didChange(primary.pattern);
    } catch (_) {
      if (!mounted) {
        return;
      }
      setState(() {
        _recognitionError = 'Не удалось распознать фото';
      });
    } finally {
      if (mounted) {
        setState(() => _recognizing = false);
      }
    }
  }

  void _save() {
    final name = _nameController.text.trim();
    final color = _colorController.text.trim();

    final nameError = name.isEmpty ? 'Укажите название' : null;
    final colorError = _hexColorPattern.hasMatch(color)
        ? null
        : 'Формат: #RRGGBB';

    if (nameError != null || colorError != null) {
      setState(() {
        _nameError = nameError;
        _colorError = colorError;
      });
      return;
    }

    final now = DateTime.now();
    final WardrobeItem item;
    try {
      item = WardrobeItem(
        id: 'item-${now.microsecondsSinceEpoch}',
        name: name,
        category: _category,
        colors: <String>[color],
        seasons: Season.values.toSet(),
        formality: Formality.casual,
        pattern: _pattern,
        photoPath: _photoPath,
        createdAt: now,
      );
    } on ArgumentError {
      setState(() => _colorError = 'Формат: #RRGGBB');
      return;
    }

    Navigator.of(context).pop(item);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom,
      ),
      child: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(AppSpacing.xl),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              Text('Новая вещь', style: theme.textTheme.headlineSmall),
              const SizedBox(height: AppSpacing.lg),
              OutlinedButton.icon(
                key: const Key('add-item-photo'),
                onPressed: _recognizing ? null : _fillFromPhoto,
                icon: _recognizing
                    ? const SizedBox(
                        width: AppSpacing.lg,
                        height: AppSpacing.lg,
                        child: CircularProgressIndicator(
                          key: Key('add-item-photo-loading'),
                          strokeWidth: 2,
                        ),
                      )
                    : const Icon(Icons.photo_camera_outlined),
                label: Text(
                  _recognizing ? 'Распознаём…' : 'Заполнить по фото',
                ),
              ),
              if (_recognitionError != null) ...<Widget>[
                const SizedBox(height: AppSpacing.sm),
                Text(
                  _recognitionError!,
                  key: const Key('add-item-photo-error'),
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: AppColors.danger,
                  ),
                  textAlign: TextAlign.center,
                ),
              ],
              const SizedBox(height: AppSpacing.lg),
              TextField(
                key: const Key('add-item-name'),
                controller: _nameController,
                textInputAction: TextInputAction.next,
                decoration: InputDecoration(
                  labelText: 'Название',
                  hintText: 'Например, белая рубашка',
                  errorText: _nameError,
                ),
              ),
              const SizedBox(height: AppSpacing.lg),
              KeyedSubtree(
                key: const Key('add-item-category'),
                child: DropdownButtonFormField<ItemCategory>(
                  key: _categoryFieldKey,
                  initialValue: _category,
                  decoration: const InputDecoration(labelText: 'Категория'),
                  items: ItemCategory.values
                      .map(
                        (category) => DropdownMenuItem<ItemCategory>(
                          value: category,
                          child: Text(itemCategoryLabel(category)),
                        ),
                      )
                      .toList(),
                  onChanged: (value) {
                    if (value != null) {
                      setState(() => _category = value);
                    }
                  },
                ),
              ),
              const SizedBox(height: AppSpacing.lg),
              TextField(
                key: const Key('add-item-color'),
                controller: _colorController,
                decoration: InputDecoration(
                  labelText: 'Цвет',
                  hintText: '#RRGGBB',
                  errorText: _colorError,
                ),
              ),
              const SizedBox(height: AppSpacing.lg),
              KeyedSubtree(
                key: const Key('add-item-pattern'),
                child: DropdownButtonFormField<Pattern>(
                  key: _patternFieldKey,
                  initialValue: _pattern,
                  decoration: const InputDecoration(labelText: 'Узор'),
                  items: Pattern.values
                      .map(
                        (pattern) => DropdownMenuItem<Pattern>(
                          value: pattern,
                          child: Text(patternLabel(pattern)),
                        ),
                      )
                      .toList(),
                  onChanged: (value) {
                    if (value != null) {
                      setState(() => _pattern = value);
                    }
                  },
                ),
              ),
              const SizedBox(height: AppSpacing.xl),
              Row(
                children: <Widget>[
                  Expanded(
                    child: OutlinedButton(
                      key: const Key('add-item-cancel'),
                      onPressed: () => Navigator.of(context).pop(),
                      child: const Text('Отмена'),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: ElevatedButton(
                      key: const Key('add-item-save'),
                      onPressed: _save,
                      child: const Text('Сохранить'),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.sm),
              Text(
                'Заполните поля по фото или введите вручную — любое '
                'предложение можно изменить.',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: AppColors.textMuted,
                ),
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
