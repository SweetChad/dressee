import 'package:dressee/domain/models/models.dart';
import 'package:dressee/ui/theme/app_colors.dart';
import 'package:dressee/ui/theme/app_spacing.dart';
import 'package:material_ui/material_ui.dart';

import 'category_labels.dart';

final RegExp _hexColorPattern = RegExp(r'^#[0-9A-Fa-f]{6}$');

/// Bottom-sheet form for adding a wardrobe item by hand.
///
/// Pops a [WardrobeItem] when saved, or `null` when cancelled.
class AddItemSheet extends StatefulWidget {
  const AddItemSheet({super.key});

  @override
  State<AddItemSheet> createState() => _AddItemSheetState();
}

class _AddItemSheetState extends State<AddItemSheet> {
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _colorController = TextEditingController(
    text: '#1C1B1A',
  );

  ItemCategory _category = ItemCategory.top;
  String? _nameError;
  String? _colorError;

  @override
  void dispose() {
    _nameController.dispose();
    _colorController.dispose();
    super.dispose();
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
        pattern: Pattern.solid,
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
              DropdownButtonFormField<ItemCategory>(
                key: const Key('add-item-category'),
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
                'Фото и распознавание появятся позже — пока добавьте вещь вручную.',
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
