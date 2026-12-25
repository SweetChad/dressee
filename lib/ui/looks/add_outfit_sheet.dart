import 'package:dressee/data/local/photo_storage.dart';
import 'package:dressee/domain/models/models.dart';
import 'package:dressee/domain/utils/id_generator.dart';
import 'package:dressee/l10n/l10n.dart';
import 'package:dressee/ui/theme/app_colors.dart';
import 'package:dressee/ui/theme/app_spacing.dart';
import 'package:dressee/ui/theme/glass.dart';
import 'package:material_ui/material_ui.dart';

import '../wardrobe/photo_picker.dart';
import '../wardrobe/photo_preview.dart';

/// Bottom-sheet form for saving an outfit as a whole: photo, name and items.
///
/// The items are picked manually from the wardrobe, so no recognition step is
/// required. Pops the created [Outfit] or `null` when cancelled.
class AddOutfitSheet extends StatefulWidget {
  const AddOutfitSheet({
    super.key,
    required this.items,
    required this.context,
    this.photoPicker,
    this.photoStorage,
  });

  final List<WardrobeItem> items;
  final OutfitContext context;
  final PhotoPicker? photoPicker;
  final PhotoStorage? photoStorage;

  @override
  State<AddOutfitSheet> createState() => _AddOutfitSheetState();
}

class _AddOutfitSheetState extends State<AddOutfitSheet> {
  final TextEditingController _nameController = TextEditingController();

  late final PhotoPicker _photoPicker =
      widget.photoPicker ?? pickPhotoFromGallery;
  late final PhotoStorage _photoStorage =
      widget.photoStorage ?? const PassthroughPhotoStorage();

  final Set<String> _selectedItemIds = <String>{};
  String? _photoPath;
  String? _nameError;
  String? _photoError;
  String? _itemsError;

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  Future<void> _pickPhoto() async {
    final pickedPath = await _photoPicker();
    if (pickedPath == null || !mounted) {
      return;
    }
    final String path;
    try {
      path = await _photoStorage.persist(pickedPath);
    } on Object catch (_) {
      if (!mounted) {
        return;
      }
      setState(() => _photoError = context.l10n.errorSavePhoto);
      return;
    }
    if (!mounted) {
      return;
    }
    setState(() {
      _photoPath = path;
      _photoError = null;
    });
  }

  void _toggleItem(String id) {
    setState(() {
      if (_selectedItemIds.contains(id)) {
        _selectedItemIds.remove(id);
      } else {
        _selectedItemIds.add(id);
      }
      _itemsError = null;
    });
  }

  void _save() {
    final name = _nameController.text.trim();
    final nameError = name.isEmpty ? context.l10n.errorNameRequired : null;
    final photoError = _photoPath == null ? context.l10n.errorPhotoRequired : null;
    final itemsError = _selectedItemIds.isEmpty
        ? context.l10n.errorSelectAtLeastOneItem
        : null;

    if (nameError != null || photoError != null || itemsError != null) {
      setState(() {
        _nameError = nameError;
        _photoError = photoError;
        _itemsError = itemsError;
      });
      return;
    }

    final now = DateTime.now();
    final outfit = Outfit(
      id: newEntityId('outfit'),
      name: name,
      itemIds: <String>[
        for (final item in widget.items)
          if (_selectedItemIds.contains(item.id)) item.id,
      ],
      context: widget.context,
      createdAt: now,
      photoPath: _photoPath,
    );
    Navigator.of(context).pop(outfit);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return SafeArea(
      child: Padding(
        padding: EdgeInsets.only(
          bottom: MediaQuery.of(context).viewInsets.bottom,
        ),
        child: GlassSheet(
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.of(context).size.height * 0.9,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Flexible(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.xl,
                    AppSpacing.xl,
                    AppSpacing.xl,
                    AppSpacing.md,
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: <Widget>[
                      Text(
                        context.l10n.newOutfitTitle,
                        style: theme.textTheme.headlineSmall,
                      ),
                      const SizedBox(height: AppSpacing.lg),
                      if (_photoPath != null) ...<Widget>[
                        ClipRRect(
                          borderRadius: BorderRadius.circular(
                            AppSpacing.radiusMd,
                          ),
                          child: SizedBox(
                            height: 140,
                            child: PhotoPreview(
                              key: const Key('add-outfit-photo-preview'),
                              path: _photoPath!,
                              semanticLabel: context.l10n.outfitPhotoSemantics,
                            ),
                          ),
                        ),
                        const SizedBox(height: AppSpacing.md),
                      ],
                      OutlinedButton.icon(
                        key: const Key('add-outfit-photo'),
                        onPressed: _pickPhoto,
                        icon: const Icon(Icons.photo_camera_outlined),
                        label: Text(
                            _photoPath == null
                                ? context.l10n.addPhoto
                                : context.l10n.changePhoto,
                        ),
                      ),
                      if (_photoError != null) ...<Widget>[
                        const SizedBox(height: AppSpacing.sm),
                        Text(
                          _photoError!,
                          key: const Key('add-outfit-photo-required'),
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: AppColors.danger,
                          ),
                          textAlign: TextAlign.center,
                        ),
                      ],
                      const SizedBox(height: AppSpacing.lg),
                      TextField(
                        key: const Key('add-outfit-name'),
                        controller: _nameController,
                        textInputAction: TextInputAction.next,
                        decoration: InputDecoration(
                          labelText: context.l10n.fieldName,
                          hintText: context.l10n.outfitNameHint,
                          errorText: _nameError,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.lg),
                        Text(
                          context.l10n.itemsFromWardrobe,
                          style: theme.textTheme.labelLarge,
                        ),
                      const SizedBox(height: AppSpacing.sm),
                      if (widget.items.isEmpty)
                        Text(
                          context.l10n.wardrobeEmptyForOutfit,
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: AppColors.textMuted,
                          ),
                        )
                      else
                        Wrap(
                          spacing: AppSpacing.sm,
                          runSpacing: AppSpacing.sm,
                          children: <Widget>[
                            for (final item in widget.items)
                              FilterChip(
                                key: Key('add-outfit-item-${item.id}'),
                                label: Text(item.name),
                                selected: _selectedItemIds.contains(item.id),
                                onSelected: (_) => _toggleItem(item.id),
                              ),
                          ],
                        ),
                      if (_itemsError != null) ...<Widget>[
                        const SizedBox(height: AppSpacing.sm),
                        Text(
                          _itemsError!,
                          key: const Key('add-outfit-items-required'),
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: AppColors.danger,
                          ),
                        ),
                      ],
                      const SizedBox(height: AppSpacing.md),
                      Text(
                        context.l10n.outfitManualHint,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: AppColors.textMuted,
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
                        key: const Key('add-outfit-cancel'),
                        onPressed: () => Navigator.of(context).pop(),
                        child: Text(context.l10n.cancel),
                      ),
                    ),
                    const SizedBox(width: AppSpacing.md),
                    Expanded(
                      child: ElevatedButton(
                        key: const Key('add-outfit-save'),
                        onPressed: _save,
                        child: Text(context.l10n.save),
                      ),
                    ),
                  ],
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
