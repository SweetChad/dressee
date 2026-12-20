# Правки

## В "образы" 
- [x] кнопку **применить** нужно сделать всегда видимой , то есть плвающей, или интуитивно намекнуть, что она снизу. 
- [x] пункты слелать ближе друг ко другу гдето на примерно 2/3 
- [x] Пробелы между строками сделать меньше на примерно 2/3 
- [x] Верхнюю половину сделать меньше, до 2/3 от текущего размера. 
- я бы немного увеличил блок гдето на 1/3
- [x] Сейчас подбор с неподходящими вещами осуществляется примитивно (текстово). Пример: некоторые вещи не подходят для сезона "зима": [*вещь* ]
  Реализовать: [*вещь*] не подходит для зимы. Или при нескольких таких вещах не предлагать образ в целом
- [x] при выборе пункта "лето" не отображать погоду Снег. При выборе "зима" не отображать "жарко". 
- [x] пункт выбора категорий подбора не имеет названия, что делает его "призрачным"))
- [x] при прокрутке предложенных образов, накрывать верхнее меню наложением. При прокрутке двух пунктов вверх — возвращать меню в видимость

# Гардероб
- Не умеет отличать фон от вещи, надо исправлять. 
- Умное предложение названий а не затычка по типу текущего dress
- замечен Баг в быстром добавлении (right owerflowed by 22 pixels)

## Глобально:
### Интерфейс 
- [x] [Скрин]({
  "image_metadata": {
    "type": "mobile_ui_annotated_screenshot",
    "screen": "outfits_feed",
    "os": "Android",
    "orientation": "portrait",
    "theme": "light_gradient_glass",
    "language": "ru",
    "has_annotations": true,
    "color_palette": {
      "background_gradient_top": "#E3EAF2",
      "background_gradient_mid": "#CFD8E3",
      "background_gradient_bottom": "#F3ECE6",
      "primary_accent_blue": "#4D6A9E",
      "pill_inactive_bg": "#F6F7F9",
      "text_primary": "#1F242B",
      "text_secondary": "#7A7E85",
      "annotation_red": "#E11D2A",
      "callout_magenta_red": "#C92A53",
      "bottom_bar_bg": "#F8F7F5",
      "active_nav_pill": "#DCE2EC"
    }
  },
  "ui_hierarchy": {
    "status_bar": {
      "bbox_normalized": [0.0, 0.0, 0.055, 1.0],
      "contrast_note": "low_contrast_light_icons_on_light_bg",
      "left_elements": [
        { "type": "clock", "text": "13:21", "bbox_normalized": [0.015, 0.12, 0.04, 0.25] }
      ],
      "right_elements": [
        { "type": "icon_bluetooth", "bbox_normalized": [0.018, 0.62, 0.042, 0.66] },
        { "type": "cellular_signal", "network_type": "4G", "bars": "full", "bbox_normalized": [0.018, 0.67, 0.042, 0.78] },
        { "type": "battery_indicator", "percentage": 87, "bbox_normalized": [0.018, 0.85, 0.042, 0.93] }
      ]
    },
    "top_app_bar": {
      "bbox_normalized": [0.055, 0.0, 0.145, 1.0],
      "title": {
        "text": "Образы",
        "color_hex": "#1F242B",
        "bbox_normalized": [0.085, 0.06, 0.125, 0.30]
      },
      "actions": [
        {
          "type": "add_outfit_from_gallery_icon",
          "color_hex": "#1F242B",
          "bbox_normalized": [0.082, 0.76, 0.128, 0.85]
        },
        {
          "type": "refresh_recommendations_icon",
          "symbol": "↻",
          "color_hex": "#1F242B",
          "bbox_normalized": [0.082, 0.89, 0.128, 0.97]
        }
      ]
    },
    "filter_section": {
      "bbox_normalized": [0.155, 0.04, 0.355, 0.96],
      "header": {
        "text": "Сезон",
        "color_hex": "#1F242B",
        "bbox_normalized": [0.175, 0.05, 0.21, 0.21]
      },
      "season_chips": [
        { "label": "Зима", "selected": false, "bbox_normalized": [0.23, 0.05, 0.30, 0.26] },
        { "label": "Весна", "selected": false, "bbox_normalized": [0.23, 0.27, 0.30, 0.46] },
        { "label": "Лето", "selected": true, "color_hex": "#4D6A9E", "bbox_normalized": [0.23, 0.47, 0.30, 0.68] },
        { "label": "Осень", "selected": false, "bbox_normalized": [0.23, 0.69, 0.30, 0.90] }
      ],
      "apply_button": {
        "label": "Применить",
        "color_hex": "#4D6A9E",
        "text_color_hex": "#FFFFFF",
        "bbox_normalized": [0.32, 0.04, 0.39, 0.96]
      }
    },
    "empty_state": {
      "bbox_normalized": [0.57, 0.15, 0.77, 0.85],
      "watermark_icon": {
        "type": "sparkles_pair",
        "color_hex": "#D5D0CC",
        "bbox_normalized": [0.575, 0.42, 0.64, 0.58]
      },
      "title": {
        "text": "Пока нет образов",
        "color_hex": "#2A2E35",
        "bbox_normalized": [0.65, 0.28, 0.685, 0.72]
      },
      "subtitle": {
        "text": "Добавьте вещи в гардероб и обновите рекомендации.",
        "lines": 2,
        "color_hex": "#7A7E85",
        "bbox_normalized": [0.70, 0.16, 0.765, 0.84]
      }
    },
    "annotations": [
      {
        "id": "note_slider_callout",
        "type": "callout_text",
        "text": "тут сделать ползунок для визуального удобства",
        "lines": 3,
        "color_hex": "#C92A53",
        "bbox_normalized": [0.43, 0.04, 0.58, 0.96]
      },
      {
        "id": "arrow_1_season_to_clock",
        "type": "red_arrow",
        "start_normalized": [0.21, 0.11],
        "end_normalized": [0.05, 0.11],
        "color_hex": "#E11D2A",
        "target_hint": "status_bar_clock_or_top_alignment"
      },
      {
        "id": "arrow_2_summer_to_status_right",
        "type": "red_arrow",
        "start_normalized": [0.25, 0.48],
        "end_normalized": [0.08, 0.76],
        "color_hex": "#E11D2A",
        "target_hint": "status_bar_right_icons_contrast_or_spacing"
      },
      {
        "id": "arrow_3_callout_to_right_edge",
        "type": "red_arrow",
        "start_normalized": [0.53, 0.46],
        "end_normalized": [0.22, 0.95],
        "color_hex": "#E11D2A",
        "target_hint": "horizontal_scroll_or_slider_area"
      }
    ],
    "bottom_navigation_bar": {
      "bbox_normalized": [0.875, 0.0, 1.0, 1.0],
      "items": [
        { "label": "Гардероб", "icon": "hanger", "selected": false, "bbox_normalized": [0.90, 0.08, 0.985, 0.25] },
        { "label": "Образы", "icon": "sparkles", "selected": true, "bbox_normalized": [0.895, 0.40, 0.985, 0.60] },
        { "label": "Профиль", "icon": "user_profile", "selected": false, "bbox_normalized": [0.90, 0.75, 0.985, 0.92] }
      ]
    }
  }
}
) 
- [x] **Реализовано только частично** Оформить под жидкое стекло https://github.com/millkivey/liquid-glass
- [x] нижнюю панель нужно сделать плавающей в стиле Apple Liquid glass

### фичи: 
- [x] добавить 4-й пункт снизу – оценка предложенного юзером аутфита
*Остальное будет указано после чёткой реализации интерфейса*
