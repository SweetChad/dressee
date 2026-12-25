import 'package:dressee/data/data.dart';
import 'package:dressee/data/library/library_repository.dart';
import 'package:dressee/data/local/local_data_changes.dart';
import 'package:dressee/data/local/local_storage.dart';
import 'package:dressee/data/local/photo_storage.dart';
import 'package:dressee/domain/models/models.dart';
import 'package:dressee/domain/utils/id_generator.dart';
import 'package:dressee/domain/wardrobe/wardrobe_query.dart';
import 'package:dressee/l10n/l10n.dart';
import 'package:dressee/services/recognition/color_detection_flag.dart';
import 'package:dressee/services/recognition/item_name_suggester.dart';
import 'package:dressee/services/recognition/recognition_result.dart';
import 'package:dressee/services/recognition/recognition_service.dart';
import 'package:dressee/services/recognition/stub_recognition_service.dart';
import 'package:dressee/ui/theme/app_colors.dart';
import 'package:dressee/ui/theme/app_spacing.dart';
import 'package:dressee/ui/theme/glass.dart';
import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

import 'add_item_sheet.dart';
import 'batch_add_sheet.dart';
import 'photo_picker.dart';
import 'photo_preview.dart';
import 'wardrobe_filter_sheet.dart';
import 'wardrobe_item_details_sheet.dart';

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
    this.hideAddButton = false,
    this.addItemTrigger,
    this.library,
    this.useLabColors = kLabColorDetectionEnabled,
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

  /// Hides the local add button when a shell-level menu owns the opener.
  final bool hideAddButton;

  /// Incrementing signal that opens the add-item sheet from the shell menu.
  final ValueListenable<int>? addItemTrigger;

  /// Favorites and history that can still reference a photo after its item
  /// is deleted.
  final LibraryRepository? library;

  /// Whether the add sheets show selectable Lab-named color candidates.
  final bool useLabColors;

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
    widget.addItemTrigger?.addListener(_onAddItemTriggered);
    _load();
  }

  @override
  void didUpdateWidget(covariant WardrobeScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.dataChanges != widget.dataChanges) {
      oldWidget.dataChanges?.removeListener(_onDataChanged);
      widget.dataChanges?.addListener(_onDataChanged);
    }
    if (oldWidget.addItemTrigger != widget.addItemTrigger) {
      oldWidget.addItemTrigger?.removeListener(_onAddItemTriggered);
      widget.addItemTrigger?.addListener(_onAddItemTriggered);
    }
  }

  @override
  void dispose() {
    widget.dataChanges?.removeListener(_onDataChanged);
    widget.addItemTrigger?.removeListener(_onAddItemTriggered);
    _searchController.dispose();
    super.dispose();
  }

  void _onAddItemTriggered() {
    if (mounted) {
      _openAddItem();
    }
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
        useLabColors: widget.useLabColors,
      ),
    );
    if (item == null) {
      return;
    }
    await _saveItem(item);
  }

  Future<void> _openItemDetails(WardrobeItem item) async {
    final action = await showModalBottomSheet<WardrobeItemAction>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      elevation: 0,
      builder: (_) => WardrobeItemDetailsSheet(item: item),
    );
    if (!mounted || action == null) {
      return;
    }
    switch (action) {
      case WardrobeItemAction.edit:
        await _openEditItem(item);
      case WardrobeItemAction.delete:
        await _confirmDelete(item);
    }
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
        useLabColors: widget.useLabColors,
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
        useLabColors: widget.useLabColors,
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
      _showMessage(storageErrorMessage(error, context.l10n.errorSaveItems));
      return;
    }
    if (!mounted) {
      return;
    }
    await _load();
    if (!mounted) {
      return;
    }
    _showMessage(context.l10n.itemsAdded(items.length));
  }

  Future<void> _saveItem(WardrobeItem item) async {
    try {
      await widget.repository.save(item);
    } on Object catch (error) {
      if (!mounted) {
        return;
      }
      _showMessage(storageErrorMessage(error, context.l10n.errorSaveItem));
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
          title: Text(context.l10n.deleteItemTitle),
          content: Text(context.l10n.deleteItemBody(item.name)),
          actions: <Widget>[
            TextButton(
              key: const Key('wardrobe-delete-cancel'),
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: Text(context.l10n.cancel),
            ),
            FilledButton(
              key: const Key('wardrobe-delete-confirm'),
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: Text(context.l10n.delete),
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
      _showMessage(storageErrorMessage(error, context.l10n.errorDeleteItem));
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
      final library = widget.library;
      if (library != null) {
        try {
          final favorites = await library.getFavorites();
          if (favorites.any((outfit) => outfit.photoPath == photoPath)) {
            return;
          }
          final history = await library.getHistory();
          if (history.any((entry) => entry.outfit.photoPath == photoPath)) {
            return;
          }
        } on Object catch (_) {
          // If the library cannot be checked, keep the photo rather than
          // risk deleting a file that is still in use.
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
        _showMessage(context.l10n.errorRecognizeOutfit);
        return;
      }

      final String path;
      try {
        path = await _photoStorage.persist(pickedPath);
      } on Object catch (_) {
        if (!mounted) {
          return;
        }
        _showMessage(context.l10n.errorSavePhoto);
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
            fallbackName: appStrings.itemFallbackName(index + 1),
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
        _showMessage(context.l10n.errorSaveItems);
        return;
      }
      if (!mounted) {
        return;
      }
      await _load();
      if (!mounted) {
        return;
      }
      _showMessage(context.l10n.itemsAdded(items.length));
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
          title: Text(context.l10n.tabWardrobe),
          actions: <Widget>[
            PopupMenuButton<WardrobeSort>(
              key: const Key('wardrobe-sort-button'),
              tooltip: context.l10n.wardrobeSortTooltip,
              initialValue: _query.sort,
              onSelected: (sort) =>
                  setState(() => _query = _query.copyWith(sort: sort)),
              icon: const Icon(Icons.sort),
              itemBuilder: (_) => <PopupMenuEntry<WardrobeSort>>[
                PopupMenuItem<WardrobeSort>(
                  key: const Key('wardrobe-sort-newest'),
                  value: WardrobeSort.newest,
                  child: Text(context.l10n.sortNewest),
                ),
                PopupMenuItem<WardrobeSort>(
                  key: const Key('wardrobe-sort-name'),
                  value: WardrobeSort.name,
                  child: Text(context.l10n.sortByName),
                ),
              ],
            ),
            IconButton(
              key: const Key('wardrobe-batch-button'),
              onPressed: _openBatchAdd,
              tooltip: context.l10n.batchAddTooltip,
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
                tooltip: context.l10n.addOutfitByPhotoTooltip,
                icon: const Icon(Icons.photo_camera_outlined),
              ),
          ],
        ),
        floatingActionButton: widget.hideAddButton
            ? null
            : FloatingActionButton(
                key: const Key('wardrobe-add-button'),
                onPressed: _openAddItem,
                tooltip: context.l10n.addItemTooltip,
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
      return _EmptyState(onAdd: _openAddItem);
    }
    final items = _query.apply(allItems);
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
                    hintText: context.l10n.searchHint,
                    hintStyle: theme.textTheme.bodyMedium?.copyWith(
                      color: AppColors.textMuted,
                    ),
                    suffixIcon: _query.search.isEmpty
                        ? null
                        : IconButton(
                            key: const Key('wardrobe-search-clear'),
                            onPressed: _clearSearch,
                            tooltip: context.l10n.clearSearchTooltip,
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
                    ? context.l10n.filtersSelected
                    : context.l10n.filters,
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
              : LayoutBuilder(
                  builder: (context, constraints) {
                    const maxGridWidth = 1100.0;
                    final gridWidth = constraints.maxWidth < maxGridWidth
                        ? constraints.maxWidth
                        : maxGridWidth;
                    final crossAxisCount = constraints.maxWidth >= 600 ? 3 : 2;
                    final cellWidth =
                        (gridWidth -
                            AppSpacing.lg * 2 -
                            AppSpacing.md * (crossAxisCount - 1)) /
                        crossAxisCount;
                    final textScale =
                        MediaQuery.textScalerOf(context).scale(AppSpacing.md) /
                        AppSpacing.md;
                    final nameArea = (64 * textScale).clamp(64.0, 116.0);
                    return Center(
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(
                          maxWidth: maxGridWidth,
                        ),
                        child: GridView.builder(
                          key: const Key('wardrobe-list'),
                          padding: const EdgeInsets.fromLTRB(
                            AppSpacing.lg,
                            AppSpacing.md,
                            AppSpacing.lg,
                            AppSpacing.xxl * 2,
                          ),
                          gridDelegate:
                              SliverGridDelegateWithFixedCrossAxisCount(
                                crossAxisCount: crossAxisCount,
                                crossAxisSpacing: AppSpacing.md,
                                mainAxisSpacing: AppSpacing.md,
                                mainAxisExtent: cellWidth + nameArea,
                              ),
                          itemCount: items.length,
                          itemBuilder: (context, index) {
                            final item = items[index];
                            return _WardrobeItemCard(
                              item: item,
                              onTap: () => _openItemDetails(item),
                            );
                          },
                        ),
                      ),
                    );
                  },
                ),
        ),
      ],
    );
  }
}

class _WardrobeItemCard extends StatelessWidget {
  const _WardrobeItemCard({required this.item, required this.onTap});

  final WardrobeItem item;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final photoPath = item.photoPath;
    return Semantics(
      container: true,
      button: true,
      label: context.l10n.openItemSemantics(item.name),
      child: GlassCard(
        key: Key('wardrobe-item-${item.id}'),
        useBlur: false,
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(AppSpacing.radiusLg),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                Expanded(
                  child: photoPath == null
                      ? Container(
                          key: Key('wardrobe-placeholder-${item.id}'),
                          color: AppColors.canvas,
                          alignment: Alignment.center,
                          child: const Icon(
                            Icons.checkroom_outlined,
                            size: AppSpacing.xxl,
                            color: AppColors.textMuted,
                          ),
                        )
                      : PhotoPreview(
                          key: Key('wardrobe-photo-${item.id}'),
                          path: photoPath,
                          semanticLabel: context.l10n.photoSemantics(item.name),
                        ),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.sm,
                    vertical: AppSpacing.sm,
                  ),
                  child: Text(
                    item.name,
                    style: theme.textTheme.titleSmall,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  const _EmptyState({required this.onAdd});

  final VoidCallback onAdd;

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
            Text(
              context.l10n.wardrobeEmptyTitle,
              style: theme.textTheme.titleMedium,
            ),
            const SizedBox(height: AppSpacing.sm),
            Text(
              context.l10n.wardrobeEmptyBody,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: AppColors.textMuted,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: AppSpacing.lg),
            ElevatedButton.icon(
              key: const Key('wardrobe-empty-add'),
              onPressed: onAdd,
              icon: const Icon(Icons.add),
              label: Text(context.l10n.addItemButton),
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
            Text(
              context.l10n.nothingFound,
              style: theme.textTheme.titleMedium,
            ),
            const SizedBox(height: AppSpacing.sm),
            Text(
              context.l10n.nothingFoundBody,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: AppColors.textMuted,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: AppSpacing.lg),
            OutlinedButton(
              key: const Key('wardrobe-reset-filters'),
              onPressed: onReset,
              child: Text(context.l10n.reset),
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
              context.l10n.errorLoadWardrobe,
              style: theme.textTheme.titleMedium,
            ),
            const SizedBox(height: AppSpacing.sm),
            Text(
              context.l10n.tryAgain,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: AppColors.textMuted,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: AppSpacing.lg),
            OutlinedButton(
              key: const Key('wardrobe-retry'),
              onPressed: onRetry,
              child: Text(context.l10n.retry),
            ),
          ],
        ),
      ),
    );
  }
}
