import 'package:dressee/domain/models/models.dart';
import 'package:dressee/l10n/l10n.dart';
import 'package:dressee/ui/common/labels.dart';
import 'package:dressee/ui/theme/app_colors.dart';
import 'package:dressee/ui/theme/app_spacing.dart';
import 'package:dressee/ui/theme/glass.dart';
import 'package:dressee/ui/wardrobe/photo_preview.dart';
import 'package:material_ui/material_ui.dart';

/// Bottom sheet with the full information about a saved outfit.
class OutfitDetailsSheet extends StatelessWidget {
  const OutfitDetailsSheet({
    super.key,
    required this.outfit,
    required this.itemNames,
    this.shownAt,
  });

  final Outfit outfit;
  final Map<String, String> itemNames;
  final DateTime? shownAt;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final media = MediaQuery.of(context);
    final contextChipLabels = <String>[
      seasonLabel(outfit.context.season),
      weatherLabel(outfit.context.weather),
      dayPartLabel(outfit.context.dayPart),
      occasionLabel(outfit.context.occasion),
    ];
    final extraChipLabels = <String>[
      outfit.source == OutfitSource.generated
          ? context.l10n.pickedAutomatically
          : context.l10n.savedOutfit,
      if (outfit.favorite) context.l10n.inFavorites,
    ];
    final explicitShownAt = shownAt;
    final shown = explicitShownAt ?? outfit.lastShownAt;

    return Padding(
      padding: EdgeInsets.only(bottom: media.viewInsets.bottom),
      child: GlassSheet(
        key: const Key('outfit-details'),
        child: ConstrainedBox(
          constraints: BoxConstraints(maxHeight: media.size.height * 0.9),
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.xl,
              AppSpacing.lg,
              AppSpacing.xl,
              AppSpacing.xl,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.only(top: AppSpacing.sm),
                        child: Text(
                          outfit.name,
                          style: theme.textTheme.headlineSmall,
                        ),
                      ),
                    ),
                    IconButton(
                      key: const Key('outfit-details-close'),
                      onPressed: () => Navigator.of(context).pop(),
                      tooltip: context.l10n.close,
                      icon: const Icon(Icons.close),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.md),
                if (outfit.photoPath != null) ...<Widget>[
                  ClipRRect(
                    borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
                    child: AspectRatio(
                      aspectRatio: 4 / 3,
                      child: PhotoPreview(
                        key: Key('outfit-details-photo-${outfit.id}'),
                        path: outfit.photoPath!,
                        semanticLabel: context.l10n.outfitPhotoWithName(outfit.name),
                      ),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.lg),
                ],
                Text(
                  context.l10n.createdAt(_formatDate(outfit.createdAt)),
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: AppColors.textMuted,
                  ),
                ),
                if (shown != null) ...<Widget>[
                  const SizedBox(height: AppSpacing.xs),
                  Text(
                    explicitShownAt != null
                        ? context.l10n.shownAt(_formatDateTime(explicitShownAt))
                        : context.l10n.lastShownAt(_formatDateTime(shown)),
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: AppColors.textMuted,
                    ),
                  ),
                ],
                const SizedBox(height: AppSpacing.lg),
                Wrap(
                  spacing: AppSpacing.sm,
                  runSpacing: AppSpacing.sm,
                  children: <Widget>[
                    for (final label in contextChipLabels)
                      _InfoChip(label: label),
                    for (final label in extraChipLabels)
                      _InfoChip(label: label),
                  ],
                ),
                const SizedBox(height: AppSpacing.xl),
                Text(
                  context.l10n.outfitItemsTitle,
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: AppSpacing.sm),
                Wrap(
                  spacing: AppSpacing.sm,
                  runSpacing: AppSpacing.sm,
                  children: <Widget>[
                    for (var index = 0; index < outfit.itemIds.length; index++)
                      _InfoChip(
                        label:
                            itemNames[outfit.itemIds[index]] ??
                            context.l10n.itemFallbackName(index + 1),
                      ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _InfoChip extends StatelessWidget {
  const _InfoChip({required this.label});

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
      child: Text(label, style: theme.textTheme.labelMedium),
    );
  }
}

String _twoDigits(int value) => value.toString().padLeft(2, '0');

String _formatDate(DateTime date) =>
    '${_twoDigits(date.day)}.${_twoDigits(date.month)}.${date.year}';

String _formatDateTime(DateTime date) =>
    '${_formatDate(date)} ${_twoDigits(date.hour)}:${_twoDigits(date.minute)}';
