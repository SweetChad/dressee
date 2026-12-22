import 'package:dressee/data/local/photo_storage.dart';
import 'package:dressee/domain/models/models.dart';
import 'package:dressee/domain/utils/id_generator.dart';
import 'package:dressee/services/recognition/item_name_suggester.dart';
import 'package:dressee/services/recognition/recognition_result.dart';
import 'package:dressee/services/recognition/recognition_service.dart';
import 'package:dressee/ui/theme/app_colors.dart';
import 'package:dressee/ui/theme/app_spacing.dart';
import 'package:dressee/ui/theme/glass.dart';
import 'package:material_ui/material_ui.dart';

import 'category_labels.dart';
import 'photo_picker.dart';
import 'photo_preview.dart';

final RegExp _hexColorPattern = RegExp(r'^#[0-9A-Fa-f]{6}$');
const ItemNameSuggester _nameSuggester = ItemNameSuggester();

/// One editable row inside [BatchAddSheet].
class _BatchDraft {
  _BatchDraft({
    required this.photoPath,
    required this.name,
    required this.color,
    required this.category,
    required this.pattern,
  });

  final String photoPath;
  final TextEditingController name;
  final TextEditingController color;
  ItemCategory category;
  Pattern pattern;
  bool expanded = false;
}

/// Bottom sheet that adds several wardrobe items from a multi-photo selection.
///
/// Each photo is recognized independently; recognition failures fall back to a
/// neutral draft so the photo is never lost. Pops the ready items when saved.
class BatchAddSheet extends StatefulWidget {
  const BatchAddSheet({
    super.key,
    required this.recognition,
    required this.multiPhotoPicker,
    required this.photoStorage,
  });

  final RecognitionService recognition;
  final MultiPhotoPicker multiPhotoPicker;
  final PhotoStorage photoStorage;

  @override
  State<BatchAddSheet> createState() => _BatchAddSheetState();
}

class _BatchAddSheetState extends State<BatchAddSheet> {
  final List<_BatchDraft> _drafts = <_BatchDraft>[];
  String? _error;
  bool _picking = false;

  @override
  void dispose() {
    for (final draft in _drafts) {
      draft.name.dispose();
      draft.color.dispose();
    }
    super.dispose();
  }

  Future<void> _pickPhotos() async {
    if (_picking) {
      return;
    }
    setState(() {
      _picking = true;
      _error = null;
    });

    try {
      final List<String> picked;
      try {
        picked = await widget.multiPhotoPicker();
      } catch (_) {
        if (!mounted) {
          return;
        }
        setState(() => _error = 'Не удалось открыть фото');
        return;
      }
      if (!mounted) {
        return;
      }

      for (final sourcePath in picked) {
        final draft = await _buildDraft(sourcePath, _drafts.length + 1);
        if (!mounted) {
          draft.name.dispose();
          draft.color.dispose();
          return;
        }
        setState(() => _drafts.add(draft));
      }
    } finally {
      if (mounted) {
        setState(() => _picking = false);
      }
    }
  }

  Future<_BatchDraft> _buildDraft(String sourcePath, int position) async {
    RecognizedItem? recognized;
    try {
      final result = await widget.recognition.recognizeItem(sourcePath);
      if (result.items.isNotEmpty) {
        recognized = result.items.first;
      }
    } catch (_) {
      recognized = null;
    }

    var photoPath = sourcePath;
    try {
      photoPath = await widget.photoStorage.persist(sourcePath);
    } catch (_) {
      photoPath = sourcePath;
    }

    final colors = recognized?.colors ?? const <String>['#1C1B1A'];
    final suggested = recognized == null
        ? ''
        : _nameSuggester.suggest(
            category: recognized.category,
            colors: recognized.colors,
            sourcePath: sourcePath,
            suggestedName: recognized.suggestedName,
          );
    return _BatchDraft(
      photoPath: photoPath,
      name: TextEditingController(
        text: suggested.isEmpty ? 'Вещь $position' : suggested,
      ),
      color: TextEditingController(text: colors.join(', ')),
      category: recognized?.category ?? ItemCategory.top,
      pattern: recognized?.pattern ?? Pattern.solid,
    );
  }

  void _removeDraft(int index) {
    final draft = _drafts.removeAt(index);
    draft.name.dispose();
    draft.color.dispose();
    setState(() => _error = null);
  }

  List<String>? _parseColors(String raw) {
    final parts = raw
        .split(',')
        .map((color) => color.trim())
        .where((color) => color.isNotEmpty)
        .toList(growable: false);
    if (parts.isEmpty) {
      return null;
    }
    for (final color in parts) {
      if (!_hexColorPattern.hasMatch(color)) {
        return null;
      }
    }
    return parts;
  }

  void _save() {
    if (_drafts.isEmpty) {
      setState(() => _error = 'Добавьте хотя бы одно фото');
      return;
    }
    for (final draft in _drafts) {
      if (draft.name.text.trim().isEmpty) {
        setState(() => _error = 'Укажите название у каждой вещи');
        return;
      }
    }
    final colors = <List<String>>[];
    for (final draft in _drafts) {
      final parsed = _parseColors(draft.color.text);
      if (parsed == null) {
        setState(() => _error = 'Формат: #RRGGBB');
        return;
      }
      colors.add(parsed);
    }

    final now = DateTime.now();
    final items = <WardrobeItem>[
      for (var index = 0; index < _drafts.length; index++)
        WardrobeItem(
          id: newEntityId('batch'),
          name: _drafts[index].name.text.trim(),
          category: _drafts[index].category,
          colors: colors[index],
          seasons: Season.values.toSet(),
          formality: Formality.casual,
          pattern: _drafts[index].pattern,
          photoPath: _drafts[index].photoPath,
          createdAt: now,
        ),
    ];
    Navigator.of(context).pop(items);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final media = MediaQuery.of(context);
    return Padding(
      padding: EdgeInsets.only(bottom: media.viewInsets.bottom),
      child: GlassSheet(
      child: SizedBox(
        height: media.size.height * 0.85,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.xl,
                AppSpacing.xl,
                AppSpacing.xl,
                AppSpacing.md,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    'Быстрое добавление',
                    style: theme.textTheme.headlineSmall,
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  Text(
                    'Выберите несколько фото — поля можно поправить перед '
                    'сохранением.',
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: AppColors.textMuted,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  OutlinedButton.icon(
                    key: const Key('batch-add-pick'),
                    onPressed: _picking ? null : _pickPhotos,
                    icon: _picking
                        ? const SizedBox(
                            width: AppSpacing.lg,
                            height: AppSpacing.lg,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.add_photo_alternate_outlined),
                    label: const Text('Выбрать фото'),
                  ),
                  if (_error != null) ...<Widget>[
                    const SizedBox(height: AppSpacing.sm),
                    Text(
                      _error!,
                      key: const Key('batch-add-error'),
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: AppColors.danger,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            Expanded(
              child: SingleChildScrollView(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.xl,
                  ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: <Widget>[
                    for (var index = 0; index < _drafts.length; index++)
                      Padding(
                        padding: const EdgeInsets.only(bottom: AppSpacing.md),
                        child: _BatchDraftCard(
                          index: index,
                          draft: _drafts[index],
                          onRemove: () => _removeDraft(index),
                          onToggleDetails: () => setState(
                            () => _drafts[index].expanded =
                                !_drafts[index].expanded,
                          ),
                          onCategoryChanged: (category) => setState(
                            () => _drafts[index].category = category,
                          ),
                            onPatternChanged: (pattern) => setState(
                              () => _drafts[index].pattern = pattern,
                            ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.xl,
                AppSpacing.sm,
                AppSpacing.xl,
                AppSpacing.xl,
              ),
              child: Row(
                children: <Widget>[
                  Expanded(
                    child: OutlinedButton(
                      key: const Key('batch-add-cancel'),
                      onPressed: () => Navigator.of(context).pop(),
                      child: const Text('Отмена'),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: ElevatedButton(
                      key: const Key('batch-add-save'),
                      onPressed: _save,
                      child: const Text('Сохранить'),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
      ),
    );
  }
}

class _BatchDraftCard extends StatelessWidget {
  const _BatchDraftCard({
    required this.index,
    required this.draft,
    required this.onRemove,
    required this.onToggleDetails,
    required this.onCategoryChanged,
    required this.onPatternChanged,
  });

  final int index;
  final _BatchDraft draft;
  final VoidCallback onRemove;
  final VoidCallback onToggleDetails;
  final ValueChanged<ItemCategory> onCategoryChanged;
  final ValueChanged<Pattern> onPatternChanged;

  @override
  Widget build(BuildContext context) {
    return GlassCard(
      useBlur: false,
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            ClipRRect(
              borderRadius: BorderRadius.circular(AppSpacing.radiusSm),
              child: SizedBox(
                width: 64,
                height: 64,
                child: PhotoPreview(
                  key: Key('batch-photo-$index'),
                  path: draft.photoPath,
                ),
              ),
            ),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  TextField(
                    key: Key('batch-name-$index'),
                    controller: draft.name,
                    textInputAction: TextInputAction.next,
                    decoration: const InputDecoration(labelText: 'Название'),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  DropdownButtonFormField<ItemCategory>(
                    key: Key('batch-category-$index'),
                    initialValue: draft.category,
                    isExpanded: true,
                    decoration: const InputDecoration(labelText: 'Категория'),
                    items: ItemCategory.values
                        .map(
                          (category) => DropdownMenuItem<ItemCategory>(
                            value: category,
                            child: Text(
                              itemCategoryLabel(category),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        )
                        .toList(),
                    onChanged: (value) {
                      if (value != null) {
                        onCategoryChanged(value);
                      }
                    },
                  ),
                  if (draft.expanded) ...<Widget>[
                    const SizedBox(height: AppSpacing.sm),
                    TextField(
                      key: Key('batch-color-$index'),
                      controller: draft.color,
                      decoration: const InputDecoration(
                        labelText: 'Цвета',
                        hintText: '#RRGGBB или #RRGGBB, #RRGGBB',
                      ),
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    DropdownButtonFormField<Pattern>(
                      key: Key('batch-pattern-$index'),
                      initialValue: draft.pattern,
                      isExpanded: true,
                      decoration: const InputDecoration(labelText: 'Узор'),
                      items: Pattern.values
                          .map(
                            (pattern) => DropdownMenuItem<Pattern>(
                              value: pattern,
                              child: Text(
                                patternLabel(pattern),
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          )
                          .toList(),
                      onChanged: (value) {
                        if (value != null) {
                          onPatternChanged(value);
                        }
                      },
                    ),
                  ],
                ],
              ),
            ),
            Column(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                IconButton(
                  key: Key('batch-remove-$index'),
                  onPressed: onRemove,
                  tooltip: 'Убрать',
                  icon: const Icon(Icons.close),
                ),
                IconButton(
                  key: Key('batch-details-$index'),
                  onPressed: onToggleDetails,
                  tooltip: draft.expanded
                      ? 'Скрыть цвет и узор'
                      : 'Цвет и узор',
                  icon: const Icon(Icons.tune),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
