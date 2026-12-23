import 'package:dressee/data/data.dart';
import 'package:dressee/data/local/local_data_changes.dart';
import 'package:dressee/data/local/local_storage.dart';
import 'package:dressee/data/local/photo_storage.dart';
import 'package:dressee/domain/models/models.dart';
import 'package:dressee/domain/utils/hex_color.dart';
import 'package:dressee/domain/utils/id_generator.dart';
import 'package:dressee/domain/wardrobe/wardrobe_query.dart';
import 'package:dressee/services/recognition/item_name_suggester.dart';
import 'package:dressee/services/recognition/recognition_result.dart';
import 'package:dressee/services/recognition/recognition_service.dart';
import 'package:dressee/services/recognition/stub_recognition_service.dart';
import 'package:dressee/ui/theme/app_colors.dart';
import 'package:dressee/ui/theme/app_spacing.dart';
import 'package:dressee/ui/theme/glass.dart';
import 'package:material_ui/material_ui.dart';

import 'add_item_sheet.dart';
import '../common/labels.dart';
import 'batch_add_sheet.dart';
import 'photo_picker.dart';
import 'wardrobe_filter_sheet.dart';
import 'photo_preview.dart';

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
    this.outfits,
  });

  final WardrobeRepository repository;
  final OutfitRepository? outfits;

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

  final TextEditingController _searchController = TextEditingController();
  List<WardrobeItem>? _items;
  Object? _error;
  bool _loading = true;
  bool _recognizingOutfit = false;
  WardrobeQuery _query = const WardrobeQuery();

  @override
  void initState() {
    super.initState();
    widget.dataChanges?.addListener(_onDataChanged);
    _load();
  }

  @override
  void dispose() {
    widget.dataChanges?.removeListener(_onDataChanged);
    _searchController.dispose();
    super.dispose();
  }

  void _clearSearch() {
    _searchController.clear();
    setState(() => _query = _query.copyWith(search: ''));
  }

  void _resetSearchAndFilters() {
    _searchController.clear();
    setState(() => _query = WardrobeQuery(sort: _query.sort));
  }

  Future<void> _openFilters() async {
    final items = _items ?? const <WardrobeItem>[];
    if (items.isEmpty) {
      return;
    }
    final updated = await showModalBottomSheet<WardrobeQuery>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      elevation: 0,
      builder: (_) => WardrobeFilterSheet(query: _query, items: items),
    );
    if (updated == null || !mounted) {
      return;
    }
    setState(() => _query = updated);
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
    } on Object catch (error) {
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
    } on Object catch (error) {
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
    } on Object catch (error) {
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
    } on Object catch (error) {
      if (!mounted) {
        return;
      }
      _showMessage(storageErrorMessage(error, 'Не удалось удалить вещь'));
      return;
    }
    final photoPath = item.photoPath;
    if (photoPath != null && photoPath.isNotEmpty) {
      await _deletePhotoIfUnused(photoPath);
    }
    if (!mounted) {
      return;
    }
    await _load();
  }

  Future<void> _deletePhotoIfUnused(String photoPath) async {
    final storage = _photoStorage;
    if (storage is! PhotoStorageDeleter) {
      return;
    }
    try {
      final remaining = await widget.repository.getAll();
      if (remaining.any((candidate) => candidate.photoPath == photoPath)) {
        return;
      }
      final outfits = widget.outfits;
      if (outfits != null) {
        try {
          final savedOutfits = await outfits.getAll();
          if (savedOutfits.any((outfit) => outfit.photoPath == photoPath)) {
            return;
          }
        } on Object catch (_) {
          // If outfits cannot be checked, keep the photo rather than risk
          // deleting a file that is still in use.
          return;
        }
      }
      await (storage as PhotoStorageDeleter).delete(photoPath);
    } on Object catch (_) {
      // Cleanup is best-effort; the item itself is already removed.
    }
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
      } on Object catch (_) {
        if (!mounted) {
          return;
        }
        _showMessage('Не удалось распознать образ');
        return;
      }

      final String path;
      try {
        path = await _photoStorage.persist(pickedPath);
      } on Object catch (_) {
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
            id: newEntityId('photo'),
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
      } on Object catch (_) {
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
            PopupMenuButton<WardrobeSort>(
              key: const Key('wardrobe-sort-button'),
              tooltip: 'Сортировка',
              initialValue: _query.sort,
              onSelected: (sort) =>
                  setState(() => _query = _query.copyWith(sort: sort)),
              icon: const Icon(Icons.sort),
              itemBuilder: (_) => const <PopupMenuEntry<WardrobeSort>>[
                PopupMenuItem<WardrobeSort>(
                  key: Key('wardrobe-sort-newest'),
                  value: WardrobeSort.newest,
                  child: Text('Сначала новые'),
                ),
                PopupMenuItem<WardrobeSort>(
                  key: Key('wardrobe-sort-name'),
                  value: WardrobeSort.name,
                  child: Text('По названию'),
                ),
              ],
            ),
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
    final theme = Theme.of(context);
    final allItems = _items ?? const <WardrobeItem>[];
    if (allItems.isEmpty) {
      return const _EmptyState();
    }
    final items = _query.apply(allItems);
    final textScale =
        MediaQuery.textScalerOf(context).scale(AppSpacing.md) / AppSpacing.md;
    final cardExtent = (250 * textScale).clamp(250.0, 420.0).toDouble();
    return Column(
      children: <Widget>[
        Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.lg,
            AppSpacing.md,
            AppSpacing.lg,
            0,
          ),
          child: Row(
            children: <Widget>[
              Expanded(
                child: TextField(
                  key: const Key('wardrobe-search-field'),
                  controller: _searchController,
                  textInputAction: TextInputAction.search,
                  onChanged: (value) =>
                      setState(() => _query = _query.copyWith(search: value)),
                  decoration: InputDecoration(
                    hintText: 'Поиск по названию',
                    hintStyle: theme.textTheme.bodyMedium?.copyWith(
                      color: AppColors.textMuted,
                    ),
                    suffixIcon: _query.search.isEmpty
                        ? null
                        : IconButton(
                            key: const Key('wardrobe-search-clear'),
                            onPressed: _clearSearch,
                            tooltip: 'Очистить поиск',
                            icon: const Icon(Icons.clear),
                          ),
                  ),
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              IconButton(
                key: const Key('wardrobe-filter-button'),
                onPressed: _openFilters,
                tooltip: _query.hasActiveFilters
                    ? 'Фильтры: выбраны'
                    : 'Фильтры',
                icon: Badge(
                  isLabelVisible: _query.hasActiveFilters,
                  child: const Icon(Icons.tune),
                ),
              ),
            ],
          ),
        ),
        Expanded(
          child: items.isEmpty
              ? _NoResultsState(onReset: _resetSearchAndFilters)
              : GridView.builder(
                  key: const Key('wardrobe-list'),
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.lg,
                    AppSpacing.md,
                    AppSpacing.lg,
                    AppSpacing.xxl * 2,
                  ),
                  gridDelegate: SliverGridDelegateWithMaxCrossAxisExtent(
                    maxCrossAxisExtent: 420,
                    crossAxisSpacing: AppSpacing.md,
                    mainAxisSpacing: AppSpacing.md,
                    mainAxisExtent: cardExtent,
                  ),
                  itemCount: items.length,
                  itemBuilder: (context, index) {
                    final item = items[index];
                    return _WardrobeItemCard(
                      item: item,
                      onEdit: () => _openEditItem(item),
                      onDelete: () => _confirmDelete(item),
                    );
                  },
                ),
        ),
      ],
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
    final tags = <String>[
      patternLabel(item.pattern),
      formalityLabel(item.formality),
      for (final season in item.seasons) seasonLabel(season),
      for (final tag in item.tags) tag,
    ];
    const maxVisibleTags = 4;
    final hiddenTags = tags.length - maxVisibleTags;
    final visibleColors = item.colors.take(3).toList(growable: false);
    final hiddenColors = item.colors.length - visibleColors.length;
    return GlassCard(
      key: Key('wardrobe-item-${item.id}'),
      useBlur: false,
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
                    semanticLabel: 'Фото: ${item.name}',
                  ),
                ),
              ),
              const SizedBox(width: AppSpacing.md),
            ],
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    item.name,
                    style: theme.textTheme.titleMedium,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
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
                      for (final tag in tags.take(maxVisibleTags))
                        _TagChip(label: tag),
                      if (hiddenTags > 0) _TagChip(label: '+$hiddenTags'),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  Wrap(
                    spacing: AppSpacing.sm,
                    runSpacing: AppSpacing.sm,
                    children: <Widget>[
                      for (final color in visibleColors) _ColorChip(hex: color),
                      if (hiddenColors > 0) _TagChip(label: '+$hiddenColors'),
                    ],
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

class _NoResultsState extends StatelessWidget {
  const _NoResultsState({required this.onReset});

  final VoidCallback onReset;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Center(
      key: const Key('wardrobe-no-results'),
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.xl),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            const Icon(
              Icons.search_off,
              size: AppSpacing.xxl * 2,
              color: AppColors.textMuted,
            ),
            const SizedBox(height: AppSpacing.lg),
            Text('Ничего не найдено', style: theme.textTheme.titleMedium),
            const SizedBox(height: AppSpacing.sm),
            Text(
              'Измените запрос или сбросьте фильтры.',
              style: theme.textTheme.bodyMedium?.copyWith(
                color: AppColors.textMuted,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: AppSpacing.lg),
            OutlinedButton(
              key: const Key('wardrobe-reset-filters'),
              onPressed: onReset,
              child: const Text('Сбросить'),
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
  final rgb = parseHexRgb(hex);
  return rgb == null ? null : Color(0xFF000000 | rgb);
}
