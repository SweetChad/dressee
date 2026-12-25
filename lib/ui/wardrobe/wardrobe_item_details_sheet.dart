import 'package:dressee/domain/models/models.dart';
import 'package:dressee/domain/utils/hex_color.dart';
import 'package:dressee/l10n/l10n.dart';
import 'package:dressee/ui/common/labels.dart';
import 'package:dressee/ui/theme/app_colors.dart';
import 'package:dressee/ui/theme/app_spacing.dart';
import 'package:dressee/ui/theme/glass.dart';
import 'package:material_ui/material_ui.dart';

import 'photo_preview.dart';

/// Action chosen on the wardrobe item details sheet.
enum WardrobeItemAction { edit, delete }

/// Full information about a wardrobe item with edit and delete actions.
class WardrobeItemDetailsSheet extends StatelessWidget {
  const WardrobeItemDetailsSheet({super.key, required this.item});

  final WardrobeItem item;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final media = MediaQuery.of(context);
    final tags = item.tags;
    final seasons = item.seasons.toList()
      ..sort((a, b) => a.index.compareTo(b.index));
    final colors = item.colors;

    return Padding(
      padding: EdgeInsets.only(bottom: media.viewInsets.bottom),
      child: GlassSheet(
        key: const Key('wardrobe-item-details'),
        child: ConstrainedBox(
          constraints: BoxConstraints(maxHeight: media.size.height * 0.9),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              Flexible(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.xl,
                    AppSpacing.lg,
                    AppSpacing.xl,
                    AppSpacing.md,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: <Widget>[
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Expanded(
                            child: Padding(
                              padding: const EdgeInsets.only(
                                top: AppSpacing.sm,
                              ),
                              child: Text(
                                item.name,
                                style: theme.textTheme.headlineSmall,
                              ),
                            ),
                          ),
                          IconButton(
                            key: const Key('wardrobe-details-close'),
                            onPressed: () => Navigator.of(context).pop(),
                            tooltip: context.l10n.close,
                            icon: const Icon(Icons.close),
                          ),
                        ],
                      ),
                      const SizedBox(height: AppSpacing.md),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(
                          AppSpacing.radiusMd,
                        ),
                        child: AspectRatio(
                          aspectRatio: 4 / 3,
                          child: item.photoPath == null
                              ? Container(
                                  key: Key(
                                    'wardrobe-detail-placeholder-${item.id}',
                                  ),
                                  color: AppColors.canvas,
                                  alignment: Alignment.center,
                                  child: const Icon(
                                    Icons.checkroom_outlined,
                                    size: AppSpacing.xxl * 2,
                                    color: AppColors.textMuted,
                                  ),
                                )
                              : PhotoPreview(
                                  key: Key('wardrobe-detail-photo-${item.id}'),
                                  path: item.photoPath!,
                                  semanticLabel:
                                      context.l10n.photoSemantics(item.name),
                                ),
                        ),
                      ),
                      const SizedBox(height: AppSpacing.lg),
                      _DetailSection(
                        label: context.l10n.fieldCategory,
                        child: Text(
                          itemCategoryLabel(item.category),
                          style: theme.textTheme.bodyLarge,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.md),
                      _DetailSection(
                        label: context.l10n.fieldPattern,
                        child: Text(
                          patternLabel(item.pattern),
                          style: theme.textTheme.bodyLarge,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.md),
                      _DetailSection(
                        label: context.l10n.fieldFormality,
                        child: Text(
                          formalityLabel(item.formality),
                          style: theme.textTheme.bodyLarge,
                        ),
                      ),
                      if (seasons.isNotEmpty) ...<Widget>[
                        const SizedBox(height: AppSpacing.md),
                        _DetailSection(
                          label: context.l10n.seasonsLabel,
                          child: Wrap(
                            spacing: AppSpacing.sm,
                            runSpacing: AppSpacing.sm,
                            children: <Widget>[
                              for (final season in seasons)
                                _InfoChip(label: seasonLabel(season)),
                            ],
                          ),
                        ),
                      ],
                      if (colors.isNotEmpty) ...<Widget>[
                        const SizedBox(height: AppSpacing.md),
                        _DetailSection(
                          label: context.l10n.fieldColors,
                          child: Wrap(
                            spacing: AppSpacing.sm,
                            runSpacing: AppSpacing.sm,
                            children: <Widget>[
                              for (final color in colors)
                                _ColorChip(hex: color),
                            ],
                          ),
                        ),
                      ],
                      if (tags.isNotEmpty) ...<Widget>[
                        const SizedBox(height: AppSpacing.md),
                        _DetailSection(
                          label: context.l10n.fieldTags,
                          child: Wrap(
                            spacing: AppSpacing.sm,
                            runSpacing: AppSpacing.sm,
                            children: <Widget>[
                              for (final tag in tags) _InfoChip(label: tag),
                            ],
                          ),
                        ),
                      ],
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
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: <Widget>[
                    OutlinedButton.icon(
                      key: Key('wardrobe-edit-${item.id}'),
                      onPressed: () =>
                          Navigator.of(context).pop(WardrobeItemAction.edit),
                      icon: const Icon(Icons.edit_outlined),
                      label: Text(context.l10n.edit),
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    OutlinedButton.icon(
                      key: Key('wardrobe-delete-${item.id}'),
                      onPressed: () =>
                          Navigator.of(context).pop(WardrobeItemAction.delete),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppColors.danger,
                      ),
                      icon: const Icon(Icons.delete_outline),
                      label: Text(context.l10n.delete),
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

class _DetailSection extends StatelessWidget {
  const _DetailSection({required this.label, required this.child});

  final String label;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Text(
          label,
          style: theme.textTheme.labelLarge?.copyWith(
            color: AppColors.textMuted,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: AppSpacing.xs),
        child,
      ],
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

class _ColorChip extends StatelessWidget {
  const _ColorChip({required this.hex});

  final String hex;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final rgb = parseHexRgb(hex);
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
              color: rgb == null ? null : Color(0xFF000000 | rgb),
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
