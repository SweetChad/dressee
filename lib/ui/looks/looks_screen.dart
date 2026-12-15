import 'package:dressee/data/data.dart';
import 'package:dressee/domain/models/models.dart';
import 'package:dressee/domain/recommendation/recommendation.dart';
import 'package:dressee/domain/recommendation/recommendation_service.dart';
import 'package:dressee/ui/context/context_selector.dart';
import 'package:dressee/ui/theme/app_colors.dart';
import 'package:dressee/ui/theme/app_spacing.dart';
import 'package:material_ui/material_ui.dart';

/// Recommendations screen showing saved and freshly generated outfits.
class LooksScreen extends StatefulWidget {
  const LooksScreen({
    super.key,
    required this.recommendationService,
    required this.wardrobe,
    this.initialContext = const OutfitContext(),
  });

  final RecommendationService recommendationService;
  final WardrobeRepository wardrobe;
  final OutfitContext initialContext;

  @override
  State<LooksScreen> createState() => _LooksScreenState();
}

class _LooksScreenState extends State<LooksScreen> {
  late OutfitContext _context;
  List<Recommendation>? _recommendations;
  Map<String, String> _itemNames = const <String, String>{};
  Object? _error;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _context = widget.initialContext;
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final recommendations = await widget.recommendationService.recommend(
        _context,
      );
      final items = await widget.wardrobe.getAll();
      if (!mounted) {
        return;
      }
      setState(() {
        _recommendations = recommendations;
        _itemNames = <String, String>{
          for (final item in items) item.id: item.name,
        };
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

  void _onContextChanged(OutfitContext context) {
    setState(() => _context = context);
  }

  void _onContextConfirmed(OutfitContext context) {
    setState(() => _context = context);
    _load();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Образы'),
        actions: [
          IconButton(
            key: const Key('looks-refresh'),
            onPressed: _load,
            tooltip: 'Обновить образы',
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: Column(
        children: <Widget>[
          Flexible(
            flex: 3,
            child: ContextSelector(
              initial: _context,
              onChanged: _onContextChanged,
              onConfirmed: _onContextConfirmed,
            ),
          ),
          const Divider(),
          Expanded(flex: 4, child: _buildContent()),
        ],
      ),
    );
  }

  Widget _buildContent() {
    if (_loading) {
      return const Center(
        child: CircularProgressIndicator(key: Key('looks-loading')),
      );
    }
    if (_error != null) {
      return _LooksErrorState(onRetry: _load);
    }
    final recommendations = _recommendations ?? const <Recommendation>[];
    if (recommendations.isEmpty) {
      return const _LooksEmptyState();
    }
    return ListView.separated(
      key: const Key('looks-list'),
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.lg,
        AppSpacing.lg,
        AppSpacing.lg,
        AppSpacing.xxl,
      ),
      itemCount: recommendations.length,
      separatorBuilder: (_, _) => const SizedBox(height: AppSpacing.md),
      itemBuilder: (context, index) => _LookCard(
        index: index,
        recommendation: recommendations[index],
        itemNames: _itemNames,
      ),
    );
  }
}

class _LookCard extends StatelessWidget {
  const _LookCard({
    required this.index,
    required this.recommendation,
    required this.itemNames,
  });

  final int index;
  final Recommendation recommendation;
  final Map<String, String> itemNames;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isSaved = recommendation.outfitId != null;
    final itemLabels = recommendation.itemIds
        .map((id) => itemNames[id] ?? id)
        .toList(growable: false);

    return Card(
      key: Key('looks-item-$index'),
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Expanded(
                  child: Text(
                    isSaved ? 'Сохранённый образ' : 'Новый образ',
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                Container(
                  key: Key('looks-score-$index'),
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.sm,
                    vertical: AppSpacing.xs,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.accent,
                    borderRadius: BorderRadius.circular(AppSpacing.radiusPill),
                  ),
                  child: Text(
                    'Оценка стиля: ${recommendation.styleScore}',
                    style: theme.textTheme.labelMedium?.copyWith(
                      color: AppColors.surface,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.md),
            Wrap(
              spacing: AppSpacing.sm,
              runSpacing: AppSpacing.sm,
              children: <Widget>[
                for (final label in itemLabels)
                  Container(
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
                  ),
              ],
            ),
            if (recommendation.reasons.isNotEmpty) ...<Widget>[
              const SizedBox(height: AppSpacing.md),
              Text(
                'Причины',
                style: theme.textTheme.labelLarge?.copyWith(
                  color: AppColors.textMuted,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: AppSpacing.xs),
              for (final reason in recommendation.reasons)
                Padding(
                  padding: const EdgeInsets.only(bottom: AppSpacing.xs),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      const Padding(
                        padding: EdgeInsets.only(top: AppSpacing.xs),
                        child: Icon(
                          Icons.circle,
                          size: AppSpacing.xs,
                          color: AppColors.textMuted,
                        ),
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      Expanded(
                        child: Text(
                          reason,
                          style: theme.textTheme.bodyMedium,
                        ),
                      ),
                    ],
                  ),
                ),
            ],
            const _ReferenceSlot(),
          ],
        ),
      ),
    );
  }
}

/// Placeholder for the F8 reference images; renders nothing until wired.
class _ReferenceSlot extends StatelessWidget {
  const _ReferenceSlot();

  @override
  Widget build(BuildContext context) => const SizedBox.shrink();
}

class _LooksEmptyState extends StatelessWidget {
  const _LooksEmptyState();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Center(
      key: const Key('looks-empty'),
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.xl),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            const Icon(
              Icons.auto_awesome_outlined,
              size: AppSpacing.xxl * 2,
              color: AppColors.border,
            ),
            const SizedBox(height: AppSpacing.lg),
            Text('Пока нет образов', style: theme.textTheme.titleMedium),
            const SizedBox(height: AppSpacing.sm),
            Text(
              'Добавьте вещи в гардероб и обновите рекомендации.',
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

class _LooksErrorState extends StatelessWidget {
  const _LooksErrorState({required this.onRetry});

  final Future<void> Function() onRetry;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Center(
      key: const Key('looks-error'),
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
              'Не удалось подобрать образы',
              style: theme.textTheme.titleMedium,
            ),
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
              key: const Key('looks-retry'),
              onPressed: onRetry,
              child: const Text('Повторить'),
            ),
          ],
        ),
      ),
    );
  }
}
