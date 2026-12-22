import 'package:dressee/data/data.dart';
import 'package:dressee/data/local/local_data_changes.dart';
import 'package:dressee/data/local/local_storage.dart';
import 'package:dressee/data/local/photo_storage.dart';
import 'package:dressee/domain/models/models.dart';
import 'package:dressee/services/recognition/item_name_suggester.dart';
import 'package:dressee/services/recognition/recognition_result.dart';
import 'package:dressee/services/recognition/recognition_service.dart';
import 'package:dressee/services/recognition/stub_recognition_service.dart';
import 'package:dressee/ui/theme/app_colors.dart';
import 'package:dressee/ui/theme/app_spacing.dart';
import 'package:dressee/ui/theme/glass.dart';
import 'package:material_ui/material_ui.dart';

import 'add_item_sheet.dart';
import 'batch_add_sheet.dart';
import 'category_labels.dart';
import 'photo_picker.dart';
import 'photo_preview.dart';

final RegExp _hexColorPattern = RegExp(r'^#[0-9A-Fa-f]{6}$');
const ItemNameSuggester _nameSuggester = ItemNameSuggester();

/// Catalogue screen listing wardrobe items and offering photo/manual creation.
class WardrobeScreen extends StatefulWidget {
  const WardrobeScreen({
    super.key,
    required this.repository,
    this.recognition,
    this.photoPicker,
    this.cameraPicker,
    this.multiPhotoPicker,
    this.photoStorage,
    this.dataChanges,
  });

  final WardrobeRepository repository;

  /// Recognition service used for photos; defaults to a stub offline model.
  final RecognitionService? recognition;

  /// Photo source used for photos; defaults to the system gallery picker.
  final PhotoPicker? photoPicker;

  /// Camera source used for taking photos; defaults to the system camera.
  final PhotoPicker? cameraPicker;

  /// Multi-select source used by «Быстрое добавление».
  final MultiPhotoPicker? multiPhotoPicker;

  /// Durable storage for picked photos; defaults to passthrough.
  final PhotoStorage? photoStorage;

  /// Shared change signal so other tabs refresh after mutations.
  final LocalDataChanges? dataChanges;

  @override
  State<WardrobeScreen> createState() => _WardrobeScreenState();
}

class _WardrobeScreenState extends State<WardrobeScreen> {
  late final RecognitionService _recognition =
      widget.recognition ?? StubRecognitionService();
  late final PhotoPicker _photoPicker =
      widget.photoPicker ?? pickPhotoFromGallery;
  late final PhotoPicker _cameraPicker =
      widget.cameraPicker ?? pickPhotoFromCamera;
  late final MultiPhotoPicker _multiPhotoPicker =
      widget.multiPhotoPicker ?? pickMultiplePhotosFromGallery;
  late final PhotoStorage _photoStorage =
      widget.photoStorage ?? const PassthroughPhotoStorage();

  List<WardrobeItem>? _items;
  Object? _error;
  bool _loading = true;
  bool _recognizingOutfit = false;

  @override
  void initState() {
    super.initState();
    widget.dataChanges?.addListener(_onDataChanged);
    _load();
  }

  @override
  void dispose() {
    widget.dataChanges?.removeListener(_onDataChanged);
    super.dispose();
  }

  void _onDataChanged() {
    if (!mounted) {
      return;
    }
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final items = await widget.repository.getAll();
      if (!mounted) {
        return;
      }
      setState(() {
        _items = items;
        _loading = false;
      });
    } catch (error) {
      if (!mounted) {
        return;
      }
      setState(() {
        _error = error;
        _loading = false;
      });
    }
  }

  Future<void> _openAddItem() async {
    final item = await showModalBottomSheet<WardrobeItem>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      elevation: 0,
      builder: (_) => AddItemSheet(
        recognition: _recognition,
        photoPicker: _photoPicker,
        cameraPicker: _cameraPicker,
        photoStorage: _photoStorage,
      ),
    );
    if (item == null) {
      return;
    }
    await _saveItem(item);
  }

  Future<void> _openEditItem(WardrobeItem item) async {
    final updated = await showModalBottomSheet<WardrobeItem>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      elevation: 0,
      builder: (_) => AddItemSheet(
        initialItem: item,
        recognition: _recognition,
        photoPicker: _photoPicker,
        cameraPicker: _cameraPicker,
        photoStorage: _photoStorage,
      ),
    );
    if (updated == null) {
      return;
    }
    await _saveItem(updated);
  }

  Future<void> _openBatchAdd() async {
    final items = await showModalBottomSheet<List<WardrobeItem>>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      elevation: 0,
      builder: (_) => BatchAddSheet(
        recognition: _recognition,
        multiPhotoPicker: _multiPhotoPicker,
        photoStorage: _photoStorage,
      ),
    );
    if (items == null || items.isEmpty) {
      return;
    }
    try {
      for (final item in items) {
        await widget.repository.save(item);
      }
    } catch (error) {
      if (!mounted) {
        return;
      }
      await _load();
      if (!mounted) {
        return;
      }
      _showMessage(storageErrorMessage(error, 'Не удалось сохранить вещи'));
      return;
    }
    if (!mounted) {
      return;
    }
    await _load();
    if (!mounted) {
      return;
    }
    _showMessage('Добавлено ${items.length} вещей');
  }

  Future<void> _saveItem(WardrobeItem item) async {
    try {
      await widget.repository.save(item);
    } catch (error) {
      if (!mounted) {
        return;
      }
      _showMessage(storageErrorMessage(error, 'Не удалось сохранить вещь'));
      return;
    }
    if (!mounted) {
      return;
    }
    await _load();
  }

  Future<void> _confirmDelete(WardrobeItem item) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => GlassPanel(
        borderRadius: const BorderRadius.all(
          Radius.circular(AppSpacing.radiusLg),
        ),
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.lg,
          AppSpacing.lg,
          AppSpacing.lg,
          AppSpacing.xs,
        ),
        child: AlertDialog(
          backgroundColor: Colors.transparent,
          surfaceTintColor: Colors.transparent,
          elevation: 0,
          insetPadding: EdgeInsets.zero,
          title: const Text('Удалить вещь?'),
          content: Text('«${item.name}» будет удалена из гардероба.'),
          actions: <Widget>[
            TextButton(
              key: const Key('wardrobe-delete-cancel'),
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: const Text('Отмена'),
            ),
            FilledButton(
              key: const Key('wardrobe-delete-confirm'),
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: const Text('Удалить'),
            ),
          ],
        ),
      ),
    );
    if (confirmed != true) {
      return;
    }
    try {
      await widget.repository.delete(item.id);
    } catch (error) {
      if (!mounted) {
        return;
      }
      _showMessage(storageErrorMessage(error, 'Не удалось удалить вещь'));
      return;
    }
    if (!mounted) {
      return;
    }
    await _load();
  }

  /// Adds every garment recognized in a single outfit photo.
  Future<void> _addOutfitFromPhoto() async {
    if (_recognizingOutfit) {
      return;
    }
    setState(() => _recognizingOutfit = true);

    try {
      final String? pickedPath;
      final RecognitionResult result;
      try {
        pickedPath = await _photoPicker();
        if (pickedPath == null) {
          return;
        }
        result = await _recognition.recognizeOutfit(pickedPath);
      } catch (_) {
        if (!mounted) {
          return;
        }
        _showMessage('Не удалось распознать образ');
        return;
      }

      final String path;
      try {
        path = await _photoStorage.persist(pickedPath);
      } catch (_) {
        if (!mounted) {
          return;
        }
        _showMessage('Не удалось сохранить фото');
        return;
      }

      final now = DateTime.now();
      final items = <WardrobeItem>[
        for (var index = 0; index < result.items.length; index++)
          _buildPhotoItem(
            recognized: result.items[index],
            id: 'photo-${now.microsecondsSinceEpoch}-$index',
            photoPath: path,
            sourcePath: pickedPath,
            createdAt: now,
            fallbackName: 'Вещь ${index + 1}',
          ),
      ];
      try {
        for (final item in items) {
          await widget.repository.save(item);
        }
      } catch (_) {
        if (!mounted) {
          return;
        }
        await _load();
        if (!mounted) {
          return;
        }
        _showMessage('Не удалось сохранить вещи');
        return;
      }
      if (!mounted) {
        return;
      }
      await _load();
      if (!mounted) {
        return;
      }
      _showMessage(
        items.length == 1
            ? 'Добавлена 1 вещь'
            : 'Добавлено ${items.length} вещей',
      );
    } finally {
      if (mounted) {
        setState(() => _recognizingOutfit = false);
      }
    }
  }

  WardrobeItem _buildPhotoItem({
    required RecognizedItem recognized,
    required String id,
    required String photoPath,
    required String sourcePath,
    required DateTime createdAt,
    required String fallbackName,
  }) {
    final suggested = _nameSuggester.suggest(
      category: recognized.category,
      colors: recognized.colors,
      sourcePath: sourcePath,
      suggestedName: recognized.suggestedName,
    );
    return WardrobeItem(
      id: id,
      name: suggested.isEmpty ? fallbackName : suggested,
      category: recognized.category,
      colors: recognized.colors,
      seasons: Season.values.toSet(),
      formality: Formality.casual,
      pattern: recognized.pattern,
      photoPath: photoPath,
      createdAt: createdAt,
    );
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    return GlassBackground(
      child: Scaffold(
        backgroundColor: Colors.transparent,
      appBar: AppBar(
          flexibleSpace: glassAppBarBackdrop(),
        title: const Text('Гардероб'),
        actions: <Widget>[
          IconButton(
            key: const Key('wardrobe-batch-button'),
            onPressed: _openBatchAdd,
            tooltip: 'Быстрое добавление',
            icon: const Icon(Icons.playlist_add),
          ),
          if (_recognizingOutfit)
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: AppSpacing.lg),
              child: Center(
                child: SizedBox(
                  width: AppSpacing.lg,
                  height: AppSpacing.lg,
                  child: CircularProgressIndicator(strokeWidth: 2),
                ),
              ),
            )
          else
            IconButton(
              key: const Key('wardrobe-add-outfit-photo'),
              onPressed: _addOutfitFromPhoto,
              tooltip: 'Добавить образ по фото',
              icon: const Icon(Icons.photo_camera_outlined),
            ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        key: const Key('wardrobe-add-button'),
        onPressed: _openAddItem,
        tooltip: 'Добавить вещь',
        child: const Icon(Icons.add),
      ),
      body: _buildBody(),
      ),
    );
  }

  Widget _buildBody() {
    if (_loading) {
      return const Center(
        child: CircularProgressIndicator(key: Key('wardrobe-loading')),
      );
    }
    if (_error != null) {
      return _ErrorState(onRetry: _load);
    }
    final items = _items ?? const <WardrobeItem>[];
    if (items.isEmpty) {
      return const _EmptyState();
    }
    return LayoutBuilder(
      builder: (context, constraints) {
        const horizontalPadding = AppSpacing.lg * 2;
        const spacing = AppSpacing.md;
        const minCardWidth = 320.0;
        const maxColumns = 4;
        final available = constraints.maxWidth - horizontalPadding;
        final columns = ((available + spacing) / (minCardWidth + spacing))
            .floor()
            .clamp(1, maxColumns)
            .toInt();
        final cardWidth = (available - spacing * (columns - 1)) / columns;
        return SingleChildScrollView(
          key: const Key('wardrobe-list'),
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.lg,
            AppSpacing.lg,
            AppSpacing.lg,
            AppSpacing.xxl * 2,
          ),
          child: Wrap(
            spacing: spacing,
            runSpacing: spacing,
            children: <Widget>[
              for (final item in items)
                SizedBox(
                  width: cardWidth,
                  child: _WardrobeItemCard(
                    item: item,
                    onEdit: () => _openEditItem(item),
                    onDelete: () => _confirmDelete(item),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}

class _WardrobeItemCard extends StatelessWidget {
  const _WardrobeItemCard({
    required this.item,
    required this.onEdit,
    required this.onDelete,
  });

  final WardrobeItem item;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return GlassCard(
      key: Key('wardrobe-item-${item.id}'),
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            if (item.photoPath != null) ...<Widget>[
              ClipRRect(
                borderRadius: BorderRadius.circular(AppSpacing.radiusSm),
                child: SizedBox(
                  width: 72,
                  height: 72,
                  child: PhotoPreview(
                    key: Key('wardrobe-photo-${item.id}'),
                    path: item.photoPath!,
                  ),
                ),
              ),
              const SizedBox(width: AppSpacing.md),
            ],
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(item.name, style: theme.textTheme.titleMedium),
                  const SizedBox(height: AppSpacing.xs),
                  Text(
                    itemCategoryLabel(item.category),
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: AppColors.textMuted,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  Wrap(
                    spacing: AppSpacing.xs,
                    runSpacing: AppSpacing.xs,
                    children: <Widget>[
                      _TagChip(label: patternLabel(item.pattern)),
                      _TagChip(label: formalityLabel(item.formality)),
                      for (final season in item.seasons)
                        _TagChip(label: seasonLabel(season)),
                      for (final tag in item.tags) _TagChip(label: tag),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  Wrap(
                    spacing: AppSpacing.sm,
                    runSpacing: AppSpacing.sm,
                    children: item.colors
                        .map((color) => _ColorChip(hex: color))
                        .toList(),
                  ),
                ],
              ),
            ),
            Column(
              children: <Widget>[
                IconButton(
                  key: Key('wardrobe-edit-${item.id}'),
                  onPressed: onEdit,
                  tooltip: 'Редактировать вещь',
                  icon: const Icon(Icons.edit_outlined),
                ),
                IconButton(
                  key: Key('wardrobe-delete-${item.id}'),
                  onPressed: onDelete,
                  tooltip: 'Удалить вещь',
                  color: AppColors.danger,
                  icon: const Icon(Icons.delete_outline),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _TagChip extends StatelessWidget {
  const _TagChip({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.sm,
        vertical: AppSpacing.xs,
      ),
      decoration: BoxDecoration(
        color: AppColors.canvas,
        borderRadius: BorderRadius.circular(AppSpacing.radiusPill),
        border: Border.all(color: AppColors.border),
      ),
      child: Text(label, style: theme.textTheme.labelSmall),
    );
  }
}

class _ColorChip extends StatelessWidget {
  const _ColorChip({required this.hex});

  final String hex;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.sm,
        vertical: AppSpacing.xs,
      ),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppSpacing.radiusPill),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Container(
            width: AppSpacing.lg,
            height: AppSpacing.lg,
            decoration: BoxDecoration(
              color: _parseHexColor(hex),
              shape: BoxShape.circle,
              border: Border.all(color: AppColors.border),
            ),
          ),
          const SizedBox(width: AppSpacing.xs),
          Text(hex, style: theme.textTheme.labelMedium),
        ],
      ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  const _EmptyState();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Center(
      key: const Key('wardrobe-empty'),
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.xl),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            const Icon(
              Icons.checkroom_outlined,
              size: AppSpacing.xxl * 2,
              color: AppColors.border,
            ),
            const SizedBox(height: AppSpacing.lg),
            Text('Гардероб пока пуст', style: theme.textTheme.titleMedium),
            const SizedBox(height: AppSpacing.sm),
            Text(
              'Добавьте первую вещь кнопкой «+».',
              style: theme.textTheme.bodyMedium?.copyWith(
                color: AppColors.textMuted,
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}

class _ErrorState extends StatelessWidget {
  const _ErrorState({required this.onRetry});

  final Future<void> Function() onRetry;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Center(
      key: const Key('wardrobe-error'),
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.xl),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            const Icon(
              Icons.cloud_off_outlined,
              size: AppSpacing.xxl * 2,
              color: AppColors.danger,
            ),
            const SizedBox(height: AppSpacing.lg),
            Text(
              'Не удалось загрузить гардероб',
              style: theme.textTheme.titleMedium,
            ),
            const SizedBox(height: AppSpacing.sm),
            Text(
              'Попробуйте ещё раз.',
              style: theme.textTheme.bodyMedium?.copyWith(
                color: AppColors.textMuted,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: AppSpacing.lg),
            OutlinedButton(
              key: const Key('wardrobe-retry'),
              onPressed: onRetry,
              child: const Text('Повторить'),
            ),
          ],
        ),
      ),
    );
  }
}

Color? _parseHexColor(String hex) {
  if (!_hexColorPattern.hasMatch(hex)) {
    return null;
  }
  return Color(0xFF000000 | int.parse(hex.substring(1), radix: 16));
}
