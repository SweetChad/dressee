import 'package:material_ui/material_ui.dart';

import 'package:dressee/domain/models/models.dart';
import 'package:dressee/ui/theme/app_colors.dart';
import 'package:dressee/ui/theme/app_spacing.dart';

/// Manual season, weather and day-part selector for outfit context.
class ContextSelector extends StatefulWidget {
  const ContextSelector({
    super.key,
    required this.initial,
    required this.onChanged,
    this.onConfirmed,
    this.isExpanded = false,
    this.onToggleExpanded,
  });

  final OutfitContext initial;
  final ValueChanged<OutfitContext> onChanged;
  final ValueChanged<OutfitContext>? onConfirmed;

  /// Whether the host screen currently shows the panel expanded.
  final bool isExpanded;

  /// When provided, the header shows an expand/collapse control.
  final VoidCallback? onToggleExpanded;

  @override
  State<ContextSelector> createState() => _ContextSelectorState();
}

class _ContextSelectorState extends State<ContextSelector> {
  static const _sections = <({IconData icon, String title})>[
    (icon: Icons.wb_sunny_outlined, title: 'Сезон'),
    (icon: Icons.cloud_outlined, title: 'Погода'),
    (icon: Icons.schedule, title: 'Время'),
    (icon: Icons.track_changes, title: 'Повод'),
  ];

  late OutfitContext _context;
  final List<GlobalKey> _sectionKeys = List<GlobalKey>.generate(
    _sections.length,
    (_) => GlobalKey(),
  );
  final GlobalKey _scrollKey = GlobalKey();
  int _currentSection = 0;

  @override
  void initState() {
    super.initState();
    _context = widget.initial;
    if (!_allowedWeathers(_context.season).contains(_context.weather)) {
      _context = _context.copyWith(weather: Weather.cloudy);
    }
  }

  void _update(OutfitContext next) {
    var fixed = next;
    if (!_allowedWeathers(fixed.season).contains(fixed.weather)) {
      fixed = fixed.copyWith(weather: Weather.cloudy);
    }
    setState(() => _context = fixed);
    widget.onChanged(fixed);
  }

  /// Tracks which section occupies the top of the panel while it scrolls.
  bool _onPanelScroll(ScrollNotification notification) {
    final viewport = _scrollKey.currentContext?.findRenderObject();
    if (viewport is! RenderBox) {
      return false;
    }
    final top = viewport.localToGlobal(Offset.zero).dy;
    var current = 0;
    for (var i = 0; i < _sectionKeys.length; i++) {
      final box = _sectionKeys[i].currentContext?.findRenderObject();
      if (box is! RenderBox) {
        continue;
      }
      if (box.localToGlobal(Offset.zero).dy <= top + 32) {
        current = i;
      }
    }
    if (current != _currentSection) {
      setState(() => _currentSection = current);
    }
    return false;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      key: const Key('context-selector'),
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.xs,
            AppSpacing.xs,
            AppSpacing.xs,
            0,
          ),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  'Подбор образа',
                  style: theme.textTheme.titleSmall?.copyWith(
                    color: AppColors.textPrimary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              if (widget.onToggleExpanded != null)
                IconButton(
                  key: const Key('context-expand'),
                  onPressed: widget.onToggleExpanded,
                  tooltip: widget.isExpanded
                      ? 'Свернуть подбор образа'
                      : 'Развернуть подбор образа',
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints.tightFor(
                    width: 20,
                    height: 20,
                  ),
                  style: IconButton.styleFrom(
                    minimumSize: const Size(20, 20),
                    padding: EdgeInsets.zero,
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  ),
                  icon: Icon(
                    widget.isExpanded
                        ? Icons.expand_less
                        : Icons.expand_more,
                    size: 18,
                  ),
                ),
            ],
          ),
        ),
        Expanded(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                child: NotificationListener<ScrollNotification>(
                  onNotification: _onPanelScroll,
                  child: SingleChildScrollView(
                    key: _scrollKey,
                    padding: const EdgeInsets.fromLTRB(
                      AppSpacing.xs,
                      AppSpacing.xs,
                      AppSpacing.xs,
                      AppSpacing.xs,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        for (var i = 0; i < _sections.length; i++) ...[
                          if (i > 0) const SizedBox(height: AppSpacing.md),
                          KeyedSubtree(
                            key: _sectionKeys[i],
                            child: _buildSection(
                              context,
                              icon: _sections[i].icon,
                              title: _sections[i].title,
                              chips: _chipsFor(context, i),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              ),
              SizedBox(
                width: 24,
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      for (var i = 0; i < _sections.length; i++)
                        _buildMarker(context, i, _sections[i].icon),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
        if (widget.onConfirmed != null)
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.xs,
              AppSpacing.xs,
              AppSpacing.xs,
              AppSpacing.xs,
            ),
            child: SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                key: const Key('context-confirm'),
                onPressed: () => widget.onConfirmed?.call(_context),
                child: const Text('Применить'),
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildMarker(BuildContext context, int index, IconData icon) {
    final active = _currentSection == index;
    return Padding(
      key: Key('context-marker-$index'),
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: active
          ? Icon(icon, size: 16, color: AppColors.textPrimary)
          : Container(
              width: 4,
              height: 4,
              decoration: const BoxDecoration(
                color: AppColors.border,
                shape: BoxShape.circle,
              ),
            ),
    );
  }

  List<Widget> _chipsFor(BuildContext context, int index) {
    switch (index) {
      case 0:
        return [
          for (final season in Season.values)
            _buildChip(
              context,
              key: Key('season-${season.name}'),
              label: _seasonLabel(season),
              selected: _context.season == season,
              onTap: () => _update(_context.copyWith(season: season)),
            ),
        ];
      case 1:
        return [
          for (final weather in _allowedWeathers(_context.season))
            _buildChip(
              context,
              key: Key('weather-${weather.name}'),
              label: _weatherLabel(weather),
              selected: _context.weather == weather,
              onTap: () => _update(_context.copyWith(weather: weather)),
            ),
        ];
      case 2:
        return [
          for (final dayPart in DayPart.values)
            _buildChip(
              context,
              key: Key('daypart-${dayPart.name}'),
              label: _dayPartLabel(dayPart),
              selected: _context.dayPart == dayPart,
              onTap: () => _update(_context.copyWith(dayPart: dayPart)),
            ),
        ];
      case 3:
        return [
          for (final occasion in Occasion.values)
            _buildChip(
              context,
              key: Key('occasion-${occasion.name}'),
              label: _occasionLabel(occasion),
              selected: _context.occasion == occasion,
              onTap: () => _update(_context.copyWith(occasion: occasion)),
            ),
        ];
      default:
        return const <Widget>[];
    }
  }

  Widget _buildSection(
    BuildContext context, {
    required IconData icon,
    required String title,
    required List<Widget> chips,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(icon, size: 16, color: AppColors.textPrimary),
            const SizedBox(width: AppSpacing.xs),
            Text(
              title,
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                color: AppColors.textPrimary,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
        const SizedBox(height: 5),
        Wrap(spacing: 5, runSpacing: 5, children: chips),
      ],
    );
  }

  Widget _buildChip(
    BuildContext context, {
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

  static String _seasonLabel(Season season) {
    switch (season) {
      case Season.winter:
        return 'Зима';
      case Season.spring:
        return 'Весна';
      case Season.summer:
        return 'Лето';
      case Season.autumn:
        return 'Осень';
    }
  }

  static List<Weather> _allowedWeathers(Season season) {
    switch (season) {
      case Season.summer:
        return [
          for (final weather in Weather.values)
            if (weather != Weather.snow) weather,
        ];
      case Season.winter:
        return [
          for (final weather in Weather.values)
            if (weather != Weather.hot) weather,
        ];
      case Season.spring:
      case Season.autumn:
        return Weather.values;
    }
  }

  static String _weatherLabel(Weather weather) {
    switch (weather) {
      case Weather.sunny:
        return 'Солнечно';
      case Weather.cloudy:
        return 'Облачно';
      case Weather.rain:
        return 'Дождь';
      case Weather.snow:
        return 'Снег';
      case Weather.hot:
        return 'Жарко';
      case Weather.cold:
        return 'Холодно';
    }
  }

  static String _dayPartLabel(DayPart dayPart) {
    switch (dayPart) {
      case DayPart.morning:
        return 'Утро';
      case DayPart.day:
        return 'День';
      case DayPart.evening:
        return 'Вечер';
      case DayPart.night:
        return 'Ночь';
    }
  }

  static String _occasionLabel(Occasion occasion) {
    switch (occasion) {
      case Occasion.everyday:
        return 'Повседневный';
      case Occasion.work:
        return 'Работа';
      case Occasion.date:
        return 'Свидание';
      case Occasion.sport:
        return 'Спорт';
      case Occasion.evening:
        return 'Вечерний выход';
      case Occasion.travel:
        return 'Поездка';
    }
  }
}
