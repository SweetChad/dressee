import 'package:dressee/data/data.dart';
import 'package:dressee/domain/models/models.dart';
import 'package:dressee/services/recognition/recognition_result.dart';
import 'package:dressee/services/recognition/recognition_service.dart';
import 'package:dressee/services/recognition/stub_recognition_service.dart';
import 'package:dressee/ui/theme/app_colors.dart';
import 'package:dressee/ui/theme/app_spacing.dart';
import 'package:material_ui/material_ui.dart';

import 'add_item_sheet.dart';
import 'category_labels.dart';
import 'photo_picker.dart';

final RegExp _hexColorPattern = RegExp(r'^#[0-9A-Fa-f]{6}$');

/// Catalogue screen listing wardrobe items and offering photo/manual creation.
class WardrobeScreen extends StatefulWidget {
  const WardrobeScreen({
    super.key,
    required this.repository,
    this.recognition,
    this.photoPicker,
  });

  final WardrobeRepository repository;

  /// Recognition service used for photos; defaults to a stub offline model.
  final RecognitionService? recognition;

  /// Photo source used for photos; defaults to the system gallery picker.
  final PhotoPicker? photoPicker;

  @override
  State<WardrobeScreen> createState() => _WardrobeScreenState();
}

class _WardrobeScreenState extends State<WardrobeScreen> {
  late final RecognitionService _recognition =
      widget.recognition ?? StubRecognitionService();
  late final PhotoPicker _photoPicker =
      widget.photoPicker ?? pickPhotoFromGallery;

  List<WardrobeItem>? _items;
  Object? _error;
  bool _loading = true;
  bool _recognizingOutfit = false;

  @override
  void initState() {
    super.initState();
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
      builder: (_) => AddItemSheet(
        recognition: _recognition,
        photoPicker: _photoPicker,
      ),
    );
    if (item == null) {
      return;
    }
    await widget.repository.save(item);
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
      final path = await _photoPicker();
      if (path == null) {
        return;
      }
      final result = await _recognition.recognizeOutfit(path);
      final now = DateTime.now();
      final items = <WardrobeItem>[
        for (var index = 0; index < result.items.length; index++)
          _buildPhotoItem(
            recognized: result.items[index],
            id: 'photo-${now.microsecondsSinceEpoch}-$index',
            photoPath: path,
            createdAt: now,
            fallbackName: 'Вещь ${index + 1}',
          ),
      ];
      for (final item in items) {
        await widget.repository.save(item);
      }
      if (!mounted) {
        return;
      }
      await _load();
      if (!mounted) {
        return;
      }
      _showMessage('Добавлено ${items.length} вещей');
    } catch (_) {
      if (!mounted) {
        return;
      }
      _showMessage('Не удалось распознать образ');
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
    required DateTime createdAt,
    required String fallbackName,
  }) {
    final suggested = recognized.suggestedName?.trim() ?? '';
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
    return Scaffold(
      appBar: AppBar(
        title: const Text('Гардероб'),
        actions: <Widget>[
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
            TextButton.icon(
              key: const Key('wardrobe-add-outfit-photo'),
              onPressed: _addOutfitFromPhoto,
              icon: const Icon(Icons.photo_camera_outlined),
              label: const Text('Добавить образ по фото'),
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
    return ListView.separated(
      key: const Key('wardrobe-list'),
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.lg,
        AppSpacing.lg,
        AppSpacing.lg,
        AppSpacing.xxl * 2,
      ),
      itemCount: items.length,
      separatorBuilder: (_, _) => const SizedBox(height: AppSpacing.md),
      itemBuilder: (context, index) => _WardrobeItemCard(item: items[index]),
    );
  }
}

class _WardrobeItemCard extends StatelessWidget {
  const _WardrobeItemCard({required this.item});

  final WardrobeItem item;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      key: Key('wardrobe-item-${item.id}'),
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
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
            const SizedBox(height: AppSpacing.md),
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
            Text('Не удалось загрузить гардероб', style: theme.textTheme.titleMedium),
            const SizedBox(height: AppSpacing.sm),
            Text(
              'Проверьте подключение и попробуйте ещё раз.',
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
