import 'package:dressee/domain/utils/hex_color.dart';
import 'package:dressee/l10n/l10n.dart';
import 'package:dressee/services/recognition/color_names.dart';
import 'package:dressee/ui/theme/app_colors.dart';
import 'package:dressee/ui/theme/app_spacing.dart';
import 'package:material_ui/material_ui.dart';

/// Lets the user pick which detected color should be used for an item.
class ColorCandidateChoices extends StatelessWidget {
  const ColorCandidateChoices({
    super.key,
    required this.colors,
    required this.selectedHex,
    required this.onSelected,
    this.keyPrefix = 'color-option',
  });

  final List<String> colors;
  final String? selectedHex;
  final ValueChanged<String> onSelected;
  final String keyPrefix;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final normalizedSelected = selectedHex?.trim().toUpperCase();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Text(
          context.l10n.colorCandidatePrompt,
          style: theme.textTheme.bodySmall?.copyWith(
            color: AppColors.textMuted,
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        Wrap(
          spacing: AppSpacing.sm,
          runSpacing: AppSpacing.sm,
          children: <Widget>[
            for (var index = 0; index < colors.length; index++)
              ChoiceChip(
                key: Key('$keyPrefix-$index'),
                selected: colors[index].toUpperCase() == normalizedSelected,
                onSelected: (_) => onSelected(colors[index]),
                avatar: _ColorSwatch(hex: colors[index]),
                label: Text(
                  context.l10n.colorOptionLabel(
                    colorNameForHex(colors[index]),
                    colors[index],
                  ),
                ),
              ),
          ],
        ),
      ],
    );
  }
}

class _ColorSwatch extends StatelessWidget {
  const _ColorSwatch({required this.hex});

  final String hex;

  @override
  Widget build(BuildContext context) {
    final rgb = parseHexRgb(hex);
    return Container(
      width: 18,
      height: 18,
      decoration: BoxDecoration(
        color: rgb == null ? AppColors.border : Color(0xFF000000 | rgb),
        shape: BoxShape.circle,
        border: Border.all(color: AppColors.border),
      ),
    );
  }
}
