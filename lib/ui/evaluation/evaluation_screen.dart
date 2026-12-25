import 'package:dressee/data/data.dart';
import 'package:dressee/data/local/local_data_changes.dart';
import 'package:dressee/data/local/local_storage.dart';
import 'package:dressee/domain/models/models.dart';
import 'package:dressee/domain/rules/style_engine.dart';
import 'package:dressee/domain/utils/id_generator.dart';
import 'package:dressee/domain/utils/season_weather.dart';
import 'package:dressee/l10n/l10n.dart';
import 'package:dressee/ui/theme/app_colors.dart';
import 'package:dressee/ui/theme/app_spacing.dart';
import 'package:dressee/ui/theme/glass.dart';

import '../common/labels.dart';
import 'package:material_ui/material_ui.dart';

/// Local outfit scoring: pick wardrobe items, run the style engine, save.
class EvaluationScreen extends StatefulWidget {
  const EvaluationScreen({
    super.key,
    required this.wardrobe,
    required this.outfits,
    this.dataChanges,
  });

  final WardrobeRepository wardrobe;
  final OutfitRepository outfits;
  final LocalDataChanges? dataChanges;

  @override
  State<EvaluationScreen> createState() => _EvaluationScreenState();
}

class _EvaluationScreenState extends State<EvaluationScreen> {
  OutfitContext _context = const OutfitContext();
  List<WardrobeItem> _items = const <WardrobeItem>[];
  final Set<String> _selected = <String>{};
  StyleEvaluation? _evaluation;
  bool _loading = true;
  bool _saved = false;
  bool _saving = false;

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
    try {
      final items = await widget.wardrobe.getAll();
      if (!mounted) {
        return;
      }
      setState(() {
        _items = items;
        _loading = false;
      });
    } on Object catch (_) {
      if (!mounted) {
        return;
      }
      setState(() {
        _items = const <WardrobeItem>[];
        _loading = false;
      });
    }
  }

  void _onContextChanged(OutfitContext next) {
    setState(() {
      _context = next;
      _evaluation = null;
    });
  }

  void _toggle(WardrobeItem item) {
    setState(() {
      if (!_selected.remove(item.id)) {
        _selected.add(item.id);
      }
      _evaluation = null;
      _saved = false;
    });
  }

  List<WardrobeItem> get _chosen => [
    for (final item in _items)
      if (_selected.contains(item.id)) item,
  ];

  void _onEvaluate() {
    final chosen = _chosen;
    if (chosen.isEmpty) {
      return;
    }
    setState(() {
      _evaluation = StyleEngine().evaluate(chosen, _context);
      _saved = false;
    });
  }

  Future<void> _onSave() async {
    if (_saving || _saved || _evaluation == null) {
      return;
    }
    setState(() => _saving = true);
    final now = DateTime.now();
    try {
      await widget.outfits.save(
        Outfit(
          id: newEntityId('outfit'),
          name: context.l10n.myOutfitName,
          itemIds: [for (final item in _chosen) item.id],
          context: _context,
          createdAt: now,
        ),
      );
      if (!mounted) {
        return;
      }
      setState(() => _saved = true);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(context.l10n.outfitSaved)),
      );
    } on Object catch (error) {
      if (!mounted) {
        return;
      }
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            storageErrorMessage(error, context.l10n.errorSaveOutfit),
          ),
        ),
      );
    } finally {
      if (mounted) {
        setState(() => _saving = false);
      }
    }
  }

  String _verdict(StyleEvaluation evaluation) {
    if (evaluation.violations.isEmpty) {
      return context.l10n.verdictGood;
    }
    if (evaluation.score >= 60) {
      return context.l10n.verdictWarnings;
    }
    return context.l10n.verdictImprove;
  }

  static String _formatDelta(int delta) => delta > 0 ? '+$delta' : '$delta';

  @override
  Widget build(BuildContext context) {
    return GlassBackground(
      child: Scaffold(
        key: const Key('evaluation-screen'),
        backgroundColor: Colors.transparent,
        appBar: AppBar(
          title: Text(context.l10n.tabEvaluation),
          flexibleSpace: glassAppBarBackdrop(),
        ),
        body: Column(
          children: <Widget>[
            _EvaluationContextBar(
              initial: _context,
              onChanged: _onContextChanged,
            ),
            const Divider(),
            Expanded(child: _buildContent()),
          ],
        ),
      ),
    );
  }

  Widget _buildContent() {
    if (_loading) {
      return const Center(
        child: SizedBox(
          key: Key('evaluation-loading'),
          width: 32,
          height: 32,
          child: CircularProgressIndicator(),
        ),
      );
    }
    if (_items.isEmpty) {
      return Center(
        child: Text(
          key: const Key('evaluation-empty'),
          context.l10n.evaluationEmpty,
        ),
      );
    }
    final evaluation = _evaluation;
    return ListView(
      padding: const EdgeInsets.all(AppSpacing.md),
      children: <Widget>[
        if (_selected.isEmpty)
          Padding(
            padding: const EdgeInsets.only(bottom: AppSpacing.md),
            child: Text(
              key: const Key('evaluation-hint'),
              context.l10n.evaluationSelectItems,
              style: Theme.of(context).textTheme.bodyMedium,
            ),
          ),
        Wrap(
          spacing: AppSpacing.xs,
          runSpacing: AppSpacing.xs,
          children: <Widget>[
            for (final item in _items)
              ChoiceChip(
                key: Key('eval-item-${item.id}'),
                label: Text(item.name),
                selected: _selected.contains(item.id),
                onSelected: (_) => _toggle(item),
                showCheckmark: false,
                selectedColor: AppColors.accent,
                backgroundColor: AppColors.surface,
                labelStyle: Theme.of(context).textTheme.labelLarge?.copyWith(
                  color: _selected.contains(item.id)
                      ? AppColors.surface
                      : AppColors.textPrimary,
                ),
                side: BorderSide(
                  color: _selected.contains(item.id)
                      ? AppColors.accent
                      : AppColors.border,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(AppSpacing.radiusPill),
                ),
              ),
          ],
        ),
        const SizedBox(height: AppSpacing.md),
        SizedBox(
          width: double.infinity,
          child: ElevatedButton(
            key: const Key('evaluate-button'),
            onPressed: _selected.isEmpty ? null : _onEvaluate,
            child: Text(context.l10n.evaluate),
          ),
        ),
        if (evaluation != null) ...[
          const SizedBox(height: AppSpacing.md),
          GlassCard(
            useBlur: false,
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.md),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    key: const Key('evaluation-score'),
                    '${evaluation.score}',
                    style: Theme.of(context).textTheme.headlineMedium,
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  Text(
                    key: const Key('evaluation-verdict'),
                    _verdict(evaluation),
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  for (
                    var index = 0;
                    index < evaluation.contributions.length;
                    index++
                  ) ...[
                    const SizedBox(height: AppSpacing.xs),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Expanded(
                          child: Text(
                            evaluation.contributions[index].text,
                            style: Theme.of(context).textTheme.bodyMedium,
                          ),
                        ),
                        if (evaluation.contributions[index].delta != 0) ...[
                          const SizedBox(width: AppSpacing.sm),
                          Text(
                            _formatDelta(
                              evaluation.contributions[index].delta,
                            ),
                            key: Key('evaluation-impact-$index'),
                            style: Theme.of(context).textTheme.labelMedium
                                ?.copyWith(
                                  color:
                                      evaluation.contributions[index].delta < 0
                                      ? AppColors.danger
                                      : AppColors.successText,
                                  fontWeight: FontWeight.w600,
                                ),
                          ),
                        ],
                      ],
                    ),
                  ],
                ],
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              key: const Key('save-look-button'),
              onPressed: _saved || _saving ? null : _onSave,
              child: Text(context.l10n.saveAsOutfit),
            ),
          ),
        ],
      ],
    );
  }
}

/// Compact season/weather bar for the Evaluation tab.
///
/// Mirrors the context selector's chips without the Looks panel header, so
/// the manual context control is not duplicated between the two tabs.
class _EvaluationContextBar extends StatefulWidget {
  const _EvaluationContextBar({required this.initial, required this.onChanged});

  final OutfitContext initial;
  final ValueChanged<OutfitContext> onChanged;

  @override
  State<_EvaluationContextBar> createState() => _EvaluationContextBarState();
}

class _EvaluationContextBarState extends State<_EvaluationContextBar> {
  late OutfitContext _context;

  @override
  void initState() {
    super.initState();
    _context = widget.initial;
    if (!allowedWeathersFor(_context.season).contains(_context.weather)) {
      _context = _context.copyWith(weather: Weather.cloudy);
    }
  }

  void _update(OutfitContext next) {
    var fixed = next;
    if (!allowedWeathersFor(fixed.season).contains(fixed.weather)) {
      fixed = fixed.copyWith(weather: Weather.cloudy);
    }
    setState(() => _context = fixed);
    widget.onChanged(fixed);
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      key: const Key('evaluation-context'),
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.sm,
        AppSpacing.xs,
        AppSpacing.sm,
        AppSpacing.xs,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Wrap(
            spacing: AppSpacing.xs,
            runSpacing: AppSpacing.xs,
            children: <Widget>[
              for (final season in Season.values)
                _buildChip(
                  key: Key('season-${season.name}'),
                  label: seasonLabel(season),
                  selected: _context.season == season,
                  onTap: () => _update(_context.copyWith(season: season)),
                ),
            ],
          ),
          const SizedBox(height: AppSpacing.xs),
          Wrap(
            spacing: AppSpacing.xs,
            runSpacing: AppSpacing.xs,
            children: <Widget>[
              for (final weather in allowedWeathersFor(_context.season))
                _buildChip(
                  key: Key('weather-${weather.name}'),
                  label: weatherLabel(weather),
                  selected: _context.weather == weather,
                  onTap: () => _update(_context.copyWith(weather: weather)),
                ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildChip({
    required Key key,
    required String label,
    required bool selected,
    required VoidCallback onTap,
  }) {
    return ChoiceChip(
      key: key,
      label: Text(label),
      selected: selected,
      onSelected: (_) => onTap(),
      showCheckmark: false,
      visualDensity: VisualDensity.compact,
      materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
      selectedColor: AppColors.accent,
      backgroundColor: AppColors.surface,
      labelStyle: Theme.of(context).textTheme.labelLarge?.copyWith(
        color: selected ? AppColors.surface : AppColors.textPrimary,
      ),
      side: BorderSide(color: selected ? AppColors.accent : AppColors.border),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppSpacing.radiusPill),
      ),
    );
  }
}
