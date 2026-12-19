import 'package:dressee/data/data.dart';
import 'package:dressee/domain/models/models.dart';
import 'package:dressee/domain/rules/style_engine.dart';
import 'package:dressee/ui/context/context_selector.dart';
import 'package:dressee/ui/theme/app_colors.dart';
import 'package:dressee/ui/theme/app_spacing.dart';
import 'package:dressee/ui/theme/glass.dart';
import 'package:material_ui/material_ui.dart';

/// Local outfit scoring: pick wardrobe items, run the style engine, save.
class EvaluationScreen extends StatefulWidget {
  const EvaluationScreen({
    super.key,
    required this.wardrobe,
    required this.outfits,
  });

  final WardrobeRepository wardrobe;
  final OutfitRepository outfits;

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

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final items = await widget.wardrobe.getAll();
    if (!mounted) {
      return;
    }
    setState(() {
      _items = items;
      _loading = false;
    });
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
    if (_saved || _evaluation == null) {
      return;
    }
    _saved = true;
    final now = DateTime.now();
    await widget.outfits.save(
      Outfit(
        id: 'outfit-${now.microsecondsSinceEpoch}',
        name: 'Мой образ',
        itemIds: [for (final item in _chosen) item.id],
        context: _context,
        createdAt: now,
      ),
    );
    if (!mounted) {
      return;
    }
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Образ сохранён')),
    );
    setState(() {});
  }

  static String _verdict(StyleEvaluation evaluation) {
    if (!evaluation.passes) {
      return 'Не подходит';
    }
    if (evaluation.violations.isEmpty) {
      return 'Подходит';
    }
    return 'Есть замечания';
  }

  @override
  Widget build(BuildContext context) {
    return GlassBackground(
      child: Scaffold(
        key: const Key('evaluation-screen'),
        backgroundColor: Colors.transparent,
        appBar: AppBar(
          title: const Text('Оценка'),
          flexibleSpace: glassAppBarBackdrop(),
        ),
        body: Column(
          children: <Widget>[
            Flexible(
              flex: 2,
              child: ContextSelector(
                initial: _context,
                onChanged: _onContextChanged,
              ),
            ),
            const Divider(),
            Expanded(flex: 8, child: _buildContent()),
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
      return const Center(
        child: Text(
          key: Key('evaluation-empty'),
          'В гардеробе пока нет вещей',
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
              'Выберите вещи, чтобы оценивать образ',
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
            child: const Text('Оценить'),
          ),
        ),
        if (evaluation != null) ...[
          const SizedBox(height: AppSpacing.md),
          GlassCard(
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
                  for (final message in evaluation.messages) ...[
                    const SizedBox(height: AppSpacing.xs),
                    Text(
                      message,
                      style: Theme.of(context).textTheme.bodyMedium,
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
              onPressed: _saved ? null : _onSave,
              child: const Text('Сохранить как образ'),
            ),
          ),
        ],
      ],
    );
  }
}
