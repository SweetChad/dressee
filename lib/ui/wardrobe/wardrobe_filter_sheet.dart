import 'package:dressee/domain/models/models.dart';
import 'package:dressee/domain/utils/hex_color.dart';
import 'package:dressee/domain/wardrobe/wardrobe_query.dart';
import 'package:dressee/l10n/l10n.dart';
import 'package:dressee/ui/common/labels.dart';
import 'package:dressee/ui/theme/app_colors.dart';
import 'package:dressee/ui/theme/app_spacing.dart';
import 'package:dressee/ui/theme/glass.dart';
import 'package:material_ui/material_ui.dart';

/// Bottom sheet editing category, season and color filters.
///
/// Pops the updated [WardrobeQuery] (keeping search and sort) when applied.
class WardrobeFilterSheet extends StatefulWidget {
  const WardrobeFilterSheet({
    super.key,
    required this.query,
    required this.items,
  });

  final WardrobeQuery query;
  final List<WardrobeItem> items;

  @override
  State<WardrobeFilterSheet> createState() => _WardrobeFilterSheetState();
}

class _WardrobeFilterSheetState extends State<WardrobeFilterSheet> {
  late ItemCategory? _category = widget.query.category;
  late Season? _season = widget.query.season;
  late String? _color = widget.query.color?.trim().toUpperCase();
  late final List<String> _colors = _availableColors();

  List<String> _availableColors() {
    final colors = <String>{
      for (final item in widget.items)
        for (final color in item.colors) color.trim().toUpperCase(),
    }.toList()..sort();
    return colors;
  }

  void _toggleCategory(ItemCategory category) {
    setState(() => _category = _category == category ? null : category);
  }

  void _toggleSeason(Season season) {
    setState(() => _season = _season == season ? null : season);
  }

  void _toggleColor(String color) {
    setState(() => _color = _color == color ? null : color);
  }

  void _reset() {
    setState(() {
      _category = null;
      _season = null;
      _color = null;
    });
  }

  void _apply() {
    Navigator.of(context).pop(
      WardrobeQuery(
        search: widget.query.search,
        category: _category,
        season: _season,
        color: _color,
        sort: widget.query.sort,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final media = MediaQuery.of(context);
    return Padding(
      padding: EdgeInsets.only(bottom: media.viewInsets.bottom),
      child: GlassSheet(
        key: const Key('wardrobe-filters'),
        child: SizedBox(
          height: media.size.height * 0.85,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.xl,
                    AppSpacing.xl,
                    AppSpacing.xl,
                    AppSpacing.md,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: <Widget>[
                      Text(
                        context.l10n.filters,
                        style: theme.textTheme.headlineSmall,
                      ),
                      const SizedBox(height: AppSpacing.md),
                      Text(
                        context.l10n.fieldCategory,
                        style: theme.textTheme.titleSmall,
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      Wrap(
                        spacing: AppSpacing.sm,
                        runSpacing: AppSpacing.sm,
                        children: <Widget>[
                          for (final category in ItemCategory.values)
                            _FilterChoiceChip(
                              key: Key(
                                'wardrobe-filter-category-${category.name}',
                              ),
                              label: itemCategoryLabel(category),
                              selected: _category == category,
                              onTap: () => _toggleCategory(category),
                            ),
                        ],
                      ),
                      const SizedBox(height: AppSpacing.lg),
                      Text(
                        context.l10n.contextSeason,
                        style: theme.textTheme.titleSmall,
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      Wrap(
                        spacing: AppSpacing.sm,
                        runSpacing: AppSpacing.sm,
                        children: <Widget>[
                          for (final season in Season.values)
                            _FilterChoiceChip(
                              key: Key('wardrobe-filter-season-${season.name}'),
                              label: seasonLabel(season),
                              selected: _season == season,
                              onTap: () => _toggleSeason(season),
                            ),
                        ],
                      ),
                      if (_colors.isNotEmpty) ...<Widget>[
                        const SizedBox(height: AppSpacing.lg),
                        Text(
                          context.l10n.filterColor,
                          style: theme.textTheme.titleSmall,
                        ),
                        const SizedBox(height: AppSpacing.sm),
                        Wrap(
                          spacing: AppSpacing.sm,
                          runSpacing: AppSpacing.sm,
                          children: <Widget>[
                            for (final color in _colors)
                              _FilterChoiceChip(
                                key: Key('wardrobe-filter-color-$color'),
                                label: color,
                                avatar: _ColorDot(color: color),
                                selected: _color == color,
                                onTap: () => _toggleColor(color),
                              ),
                          ],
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
                child: Row(
                  children: <Widget>[
                    Expanded(
                      child: OutlinedButton(
                        key: const Key('wardrobe-filter-reset'),
                        onPressed: _reset,
                        child: Text(context.l10n.reset),
                      ),
                    ),
                    const SizedBox(width: AppSpacing.md),
                    Expanded(
                      child: ElevatedButton(
                        key: const Key('wardrobe-filter-apply'),
                        onPressed: _apply,
                        child: Text(context.l10n.show),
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

class _FilterChoiceChip extends StatelessWidget {
  const _FilterChoiceChip({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
    this.avatar,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;
  final Widget? avatar;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return ChoiceChip(
      label: Text(label),
      avatar: avatar,
      selected: selected,
      onSelected: (_) => onTap(),
      showCheckmark: false,
      selectedColor: AppColors.accent,
      backgroundColor: AppColors.surface,
      labelStyle: theme.textTheme.labelLarge?.copyWith(
        color: selected ? AppColors.surface : AppColors.textPrimary,
      ),
      side: BorderSide(color: selected ? AppColors.accent : AppColors.border),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppSpacing.radiusPill),
      ),
    );
  }
}

class _ColorDot extends StatelessWidget {
  const _ColorDot({required this.color});

  final String color;

  @override
  Widget build(BuildContext context) {
    final rgb = parseHexRgb(color);
    return Container(
      width: AppSpacing.lg,
      height: AppSpacing.lg,
      decoration: BoxDecoration(
        color: rgb == null ? AppColors.surface : Color(0xFF000000 | rgb),
        shape: BoxShape.circle,
        border: Border.all(color: AppColors.border),
      ),
    );
  }
}
