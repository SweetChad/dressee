import 'package:dressee/data/local/photo_storage.dart';
import 'package:dressee/domain/models/models.dart';
import 'package:dressee/domain/utils/hex_color.dart';
import 'package:dressee/domain/utils/id_generator.dart';
import 'package:dressee/l10n/l10n.dart';
import 'package:dressee/services/recognition/color_detection_flag.dart';
import 'package:dressee/services/recognition/recognition_service.dart';
import 'package:dressee/services/recognition/stub_recognition_service.dart';
import 'package:dressee/ui/theme/app_colors.dart';
import 'package:dressee/ui/theme/app_spacing.dart';
import 'package:dressee/ui/theme/glass.dart';
import 'package:material_ui/material_ui.dart';

import '../common/labels.dart';
import 'color_candidate_choices.dart';
import 'photo_picker.dart';
import 'photo_preview.dart';

/// Bottom-sheet form for adding or editing a wardrobe item by hand or by photo.
///
/// Pops a [WardrobeItem] when saved, or `null` when cancelled.
class AddItemSheet extends StatefulWidget {
  const AddItemSheet({
    super.key,
    this.initialItem,
    this.recognition,
    this.photoPicker,
    this.cameraPicker,
    this.photoStorage,
    this.useLabColors = kLabColorDetectionEnabled,
  });

  /// Existing item to edit; `null` creates a new item.
  final WardrobeItem? initialItem;

  /// Recognition service used by «Определить цвет».
  final RecognitionService? recognition;

  /// Gallery photo source used by «Определить цвет».
  final PhotoPicker? photoPicker;

  /// Camera photo source used by the camera action.
  final PhotoPicker? cameraPicker;

  /// Durable storage for picked photos; defaults to passthrough.
  final PhotoStorage? photoStorage;

  /// Whether to show detected colors as selectable Lab-named candidates.
  final bool useLabColors;

  @override
  State<AddItemSheet> createState() => _AddItemSheetState();
}

class _AddItemSheetState extends State<AddItemSheet> {
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _colorController = TextEditingController(
    text: '#1C1B1A',
  );
  final TextEditingController _tagsController = TextEditingController();
  final GlobalKey<FormFieldState<ItemCategory>> _categoryFieldKey =
      GlobalKey<FormFieldState<ItemCategory>>();
  final GlobalKey<FormFieldState<Pattern>> _patternFieldKey =
      GlobalKey<FormFieldState<Pattern>>();

  late final RecognitionService _recognition =
      widget.recognition ?? StubRecognitionService();
  late final PhotoPicker _photoPicker =
      widget.photoPicker ?? pickPhotoFromGallery;
  late final PhotoPicker _cameraPicker =
      widget.cameraPicker ?? pickPhotoFromCamera;
  late final PhotoStorage _photoStorage =
      widget.photoStorage ?? const PassthroughPhotoStorage();

  ItemCategory? _category;
  Pattern _pattern = Pattern.solid;
  Formality _formality = Formality.casual;
  Set<Season> _seasons = Season.values.toSet();
  String? _photoPath;
  String? _nameError;
  String? _categoryError;
  String? _colorError;
  String? _photoError;
  String? _recognitionError;
  bool _recognizing = false;
  List<String> _colorCandidates = const <String>[];
  String? _selectedColorCandidate;

  @override
  void initState() {
    super.initState();
    final item = widget.initialItem;
    if (item != null) {
      _nameController.text = item.name;
      _colorController.text = item.colors.join(', ');
      _tagsController.text = item.tags.join(', ');
      _category = item.category;
      _pattern = item.pattern;
      _formality = item.formality;
      _seasons = item.seasons.toSet();
      _photoPath = item.photoPath;
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _colorController.dispose();
    _tagsController.dispose();
    super.dispose();
  }

  Future<void> _pickAndRecognize(PhotoPicker picker) async {
    setState(() {
      _recognizing = true;
      _recognitionError = null;
      _photoError = null;
    });

    try {
      final pickedPath = await picker();
      if (pickedPath == null) {
        return;
      }
      if (!mounted) {
        return;
      }
      final String path;
      try {
        path = await _photoStorage.persist(pickedPath);
      } on Object catch (_) {
        if (!mounted) {
          return;
        }
        setState(
          () => _photoError = context.l10n.errorSavePhoto,
        );
        return;
      }
      if (!mounted) {
        return;
      }
      // Keep the picked photo even if recognition fails, so the user can
      // still save the item manually.
      setState(() {
        _photoPath = path;
        _colorCandidates = const <String>[];
        _selectedColorCandidate = null;
      });
      final result = await _recognition.recognizeItem(pickedPath);
      final primary = result.primary;
      if (primary == null) {
        throw StateError('no recognized items');
      }
      if (!mounted) {
        return;
      }
      // Only colors are genuinely read from the photo. Category, name and
      // pattern stay manual so the UI never pretends to recognize them.
      setState(() {
        if (widget.useLabColors) {
          final candidates = primary.colors
              .take(3)
              .toList(growable: false);
          _colorCandidates = candidates;
          _selectedColorCandidate = candidates.first;
          _colorController.text = candidates.first;
        } else {
          _colorCandidates = const <String>[];
          _selectedColorCandidate = null;
          _colorController.text = primary.colors.join(', ');
        }
        _colorError = null;
      });
    } on Object catch (_) {
      if (!mounted) {
        return;
      }
      setState(() {
        _recognitionError = context.l10n.errorDetectColor;
      });
    } finally {
      if (mounted) {
        setState(() => _recognizing = false);
      }
    }
  }

  void _selectColorCandidate(String hex) {
    setState(() {
      _selectedColorCandidate = hex;
      _colorController.text = hex;
      _colorError = null;
    });
  }

  void _onColorChanged(String value) {
    if (!widget.useLabColors) {
      return;
    }
    final parsed = parseHexColors(value);
    setState(() {
      _selectedColorCandidate = parsed != null && parsed.length == 1
          ? parsed.single
          : null;
    });
  }

  List<String> _parseTags(String raw) {
    return raw
        .split(',')
        .map((tag) => tag.trim())
        .where((tag) => tag.isNotEmpty)
        .toList(growable: false);
  }

  void _save() {
    final name = _nameController.text.trim();
    final colors = parseHexColors(_colorController.text);

    final nameError = name.isEmpty ? context.l10n.errorNameRequired : null;
    final categoryError =
        _category == null ? context.l10n.errorCategoryRequired : null;
    final colorError = colors == null ? context.l10n.errorColorFormat : null;
    final photoError = _photoPath == null ? context.l10n.errorPhotoRequired : null;

    if (nameError != null ||
        categoryError != null ||
        colorError != null ||
        photoError != null) {
      setState(() {
        _nameError = nameError;
        _categoryError = categoryError;
        _colorError = colorError;
        _photoError = photoError;
      });
      return;
    }

    final now = DateTime.now();
    final existing = widget.initialItem;
    final WardrobeItem item;
    try {
      item = WardrobeItem(
        id: existing?.id ?? newEntityId('item'),
        name: name,
        category: _category!,
        colors: colors!,
        seasons: _seasons,
        formality: _formality,
        pattern: _pattern,
        photoPath: _photoPath,
        createdAt: existing?.createdAt ?? now,
        tags: _parseTags(_tagsController.text),
      );
    } on ArgumentError {
      setState(
        () => _colorError = context.l10n.errorColorFormat,
      );
      return;
    }

    Navigator.of(context).pop(item);
  }

  void _toggleSeason(Season season) {
    setState(() {
      if (_seasons.contains(season)) {
        _seasons.remove(season);
      } else {
        _seasons.add(season);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isEditing = widget.initialItem != null;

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
                        isEditing
                            ? context.l10n.editItemTitle
                            : context.l10n.newItemTitle,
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
                              key: const Key('add-item-photo-preview'),
                              path: _photoPath!,
                              semanticLabel: context.l10n.itemPhotoSemantics,
                            ),
                          ),
                        ),
                        const SizedBox(height: AppSpacing.md),
                      ],
                      Row(
                        children: <Widget>[
                          Expanded(
                            child: OutlinedButton.icon(
                              key: const Key('add-item-photo'),
                              onPressed: _recognizing
                                  ? null
                                  : () => _pickAndRecognize(_photoPicker),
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
                                _recognizing
                                    ? context.l10n.detectingColor
                                    : context.l10n.detectColor,
                              ),
                            ),
                          ),
                          const SizedBox(width: AppSpacing.sm),
                          IconButton.outlined(
                            key: const Key('add-item-camera'),
                            onPressed: _recognizing
                                ? null
                                : () => _pickAndRecognize(_cameraPicker),
                            tooltip: context.l10n.takePhotoTooltip,
                            icon: const Icon(Icons.camera_alt_outlined),
                          ),
                        ],
                      ),
                      if (_photoError != null) ...<Widget>[
                        const SizedBox(height: AppSpacing.sm),
                        Text(
                          _photoError!,
                          key: const Key('add-item-photo-required'),
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: AppColors.danger,
                          ),
                          textAlign: TextAlign.center,
                        ),
                      ],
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
                        const SizedBox(height: AppSpacing.xs),
                        Text(
                          context.l10n.photoSavedFillManually,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: AppColors.textMuted,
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
                          labelText: context.l10n.fieldName,
                          hintText: context.l10n.nameHintExample,
                          errorText: _nameError,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.lg),
                      KeyedSubtree(
                        key: const Key('add-item-category'),
                        child: DropdownButtonFormField<ItemCategory>(
                          key: _categoryFieldKey,
                          initialValue: _category,
                          decoration: InputDecoration(
                            labelText: context.l10n.fieldCategory,
                            errorText: _categoryError,
                          ),
                          hint: Text(context.l10n.chooseCategoryHint),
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
                              setState(() {
                                _category = value;
                                _categoryError = null;
                              });
                            }
                          },
                        ),
                      ),
                      const SizedBox(height: AppSpacing.lg),
                      TextField(
                        key: const Key('add-item-color'),
                        controller: _colorController,
                        onChanged: _onColorChanged,
                        decoration: InputDecoration(
                          labelText: context.l10n.fieldColors,
                          hintText: context.l10n.colorsHint,
                          errorText: _colorError,
                        ),
                      ),
                      if (_colorCandidates.isNotEmpty) ...<Widget>[
                        const SizedBox(height: AppSpacing.sm),
                        ColorCandidateChoices(
                          keyPrefix: 'add-item-color-option',
                          colors: _colorCandidates,
                          selectedHex: _selectedColorCandidate,
                          onSelected: _selectColorCandidate,
                        ),
                      ],
                      const SizedBox(height: AppSpacing.lg),
                      KeyedSubtree(
                        key: const Key('add-item-pattern'),
                        child: DropdownButtonFormField<Pattern>(
                          key: _patternFieldKey,
                          initialValue: _pattern,
                            decoration: InputDecoration(
                              labelText: context.l10n.fieldPattern,
                            ),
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
                      const SizedBox(height: AppSpacing.lg),
                      KeyedSubtree(
                        key: const Key('add-item-formality'),
                        child: DropdownButtonFormField<Formality>(
                          initialValue: _formality,
                          decoration: InputDecoration(
                            labelText: context.l10n.fieldFormality,
                          ),
                          items: Formality.values
                              .map(
                                  (formality) => DropdownMenuItem<Formality>(
                                      value: formality,
                                      child: Text(formalityLabel(formality)),
                                    ),
                              )
                              .toList(),
                          onChanged: (value) {
                            if (value != null) {
                              setState(() => _formality = value);
                            }
                          },
                        ),
                      ),
                      const SizedBox(height: AppSpacing.lg),
                      Text(
                        context.l10n.seasonsLabel,
                        style: theme.textTheme.labelLarge,
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      Wrap(
                        spacing: AppSpacing.sm,
                        runSpacing: AppSpacing.sm,
                        children: <Widget>[
                          for (final season in Season.values)
                            FilterChip(
                              key: Key('add-item-season-${season.name}'),
                              label: Text(seasonLabel(season)),
                              selected: _seasons.contains(season),
                              onSelected: (_) => _toggleSeason(season),
                            ),
                        ],
                      ),
                      const SizedBox(height: AppSpacing.lg),
                      TextField(
                        key: const Key('add-item-tags'),
                        controller: _tagsController,
                        decoration: InputDecoration(
                          labelText: context.l10n.fieldTags,
                          hintText: context.l10n.tagsHint,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.md),
                      Text(
                        context.l10n.colorManualHint,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: AppColors.textMuted,
                        ),
                        textAlign: TextAlign.center,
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
                        key: const Key('add-item-cancel'),
                        onPressed: () => Navigator.of(context).pop(),
                        child: Text(context.l10n.cancel),
                      ),
                    ),
                    const SizedBox(width: AppSpacing.md),
                    Expanded(
                      child: ElevatedButton(
                        key: const Key('add-item-save'),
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
