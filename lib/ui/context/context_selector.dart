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
  });

  final OutfitContext initial;
  final ValueChanged<OutfitContext> onChanged;
  final ValueChanged<OutfitContext>? onConfirmed;

  @override
  State<ContextSelector> createState() => _ContextSelectorState();
}

class _ContextSelectorState extends State<ContextSelector> {
  late OutfitContext _context;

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

  @override
  Widget build(BuildContext context) {
    return Column(
      key: const Key('context-selector'),
      children: [
        Expanded(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.md,
              AppSpacing.md,
              AppSpacing.md,
              AppSpacing.xs,
            ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildSection(
            context,
            title: 'Сезон',
            chips: [
              for (final season in Season.values)
                _buildChip(
                  context,
                  key: Key('season-${season.name}'),
                  label: _seasonLabel(season),
                  selected: _context.season == season,
                  onTap: () => _update(_context.copyWith(season: season)),
                ),
            ],
          ),
                const SizedBox(height: AppSpacing.lg),
          _buildSection(
            context,
            title: 'Погода',
            chips: [
              for (final weather in _allowedWeathers(_context.season))
                _buildChip(
                  context,
                  key: Key('weather-${weather.name}'),
                  label: _weatherLabel(weather),
                  selected: _context.weather == weather,
                        onTap: () =>
                            _update(_context.copyWith(weather: weather)),
                ),
            ],
          ),
                const SizedBox(height: AppSpacing.lg),
          _buildSection(
            context,
            title: 'Время',
            chips: [
              for (final dayPart in DayPart.values)
                _buildChip(
                  context,
                  key: Key('daypart-${dayPart.name}'),
                  label: _dayPartLabel(dayPart),
                  selected: _context.dayPart == dayPart,
                        onTap: () =>
                            _update(_context.copyWith(dayPart: dayPart)),
                ),
            ],
          ),
                const SizedBox(height: AppSpacing.lg),
          _buildSection(
            context,
            title: 'Повод',
            chips: [
              for (final occasion in Occasion.values)
                _buildChip(
                  context,
                  key: Key('occasion-${occasion.name}'),
                  label: _occasionLabel(occasion),
                  selected: _context.occasion == occasion,
                        onTap: () =>
                            _update(_context.copyWith(occasion: occasion)),
                ),
            ],
          ),
              ],
            ),
          ),
        ),
        if (widget.onConfirmed != null)
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.md,
              AppSpacing.xs,
              AppSpacing.md,
              AppSpacing.md,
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

  Widget _buildSection(
    BuildContext context, {
    required String title,
    required List<Widget> chips,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: Theme.of(context).textTheme.titleMedium?.copyWith(
                color: AppColors.textPrimary,
                fontWeight: FontWeight.w600,
              ),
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
