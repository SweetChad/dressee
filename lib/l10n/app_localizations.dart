import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:material_ui/material_ui.dart' show GlobalMaterialLocalizations;
import 'package:intl/intl.dart' as intl;

import 'app_localizations_ru.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations? of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations);
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegates.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        ...GlobalMaterialLocalizations.delegates,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[Locale('ru')];

  /// No description provided for @appTitle.
  ///
  /// In ru, this message translates to:
  /// **'dressee'**
  String get appTitle;

  /// No description provided for @tabWardrobe.
  ///
  /// In ru, this message translates to:
  /// **'Гардероб'**
  String get tabWardrobe;

  /// No description provided for @tabWardrobePlaceholder.
  ///
  /// In ru, this message translates to:
  /// **'Здесь появятся ваши вещи.'**
  String get tabWardrobePlaceholder;

  /// No description provided for @tabLooks.
  ///
  /// In ru, this message translates to:
  /// **'Образы'**
  String get tabLooks;

  /// No description provided for @tabLooksPlaceholder.
  ///
  /// In ru, this message translates to:
  /// **'Здесь появятся готовые образы.'**
  String get tabLooksPlaceholder;

  /// No description provided for @tabEvaluation.
  ///
  /// In ru, this message translates to:
  /// **'Оценка'**
  String get tabEvaluation;

  /// No description provided for @tabEvaluationPlaceholder.
  ///
  /// In ru, this message translates to:
  /// **'Здесь вы оцените свой образ.'**
  String get tabEvaluationPlaceholder;

  /// No description provided for @tabProfile.
  ///
  /// In ru, this message translates to:
  /// **'Профиль'**
  String get tabProfile;

  /// No description provided for @tabProfilePlaceholder.
  ///
  /// In ru, this message translates to:
  /// **'Здесь будут настройки и избранное.'**
  String get tabProfilePlaceholder;

  /// No description provided for @actionAdd.
  ///
  /// In ru, this message translates to:
  /// **'Добавить'**
  String get actionAdd;

  /// No description provided for @menuAddItem.
  ///
  /// In ru, this message translates to:
  /// **'Добавить вещь'**
  String get menuAddItem;

  /// No description provided for @menuRefreshLooks.
  ///
  /// In ru, this message translates to:
  /// **'Обновить образы'**
  String get menuRefreshLooks;

  /// No description provided for @menuEvaluateLook.
  ///
  /// In ru, this message translates to:
  /// **'Оценить образ'**
  String get menuEvaluateLook;

  /// No description provided for @menuBackup.
  ///
  /// In ru, this message translates to:
  /// **'Резервная копия'**
  String get menuBackup;

  /// No description provided for @storageUnavailableLog.
  ///
  /// In ru, this message translates to:
  /// **'Локальное хранилище недоступно: данные не сохраняются'**
  String get storageUnavailableLog;

  /// No description provided for @dataRestoredFromBackup.
  ///
  /// In ru, this message translates to:
  /// **'Данные восстановлены из копии'**
  String get dataRestoredFromBackup;

  /// No description provided for @dataFromNewerVersion.
  ///
  /// In ru, this message translates to:
  /// **'Данные созданы более новой версией приложения. Обновите приложение.'**
  String get dataFromNewerVersion;

  /// No description provided for @storageNotSavedTitle.
  ///
  /// In ru, this message translates to:
  /// **'Данные не сохраняются'**
  String get storageNotSavedTitle;

  /// No description provided for @storageNotSavedBody.
  ///
  /// In ru, this message translates to:
  /// **'Не удалось открыть локальное хранилище. Изменения пропадут после закрытия приложения.'**
  String get storageNotSavedBody;

  /// No description provided for @quickActions.
  ///
  /// In ru, this message translates to:
  /// **'Быстрые действия'**
  String get quickActions;

  /// No description provided for @closeMenu.
  ///
  /// In ru, this message translates to:
  /// **'Закрыть меню'**
  String get closeMenu;

  /// No description provided for @backupReminderTitle.
  ///
  /// In ru, this message translates to:
  /// **'Сделайте резервную копию'**
  String get backupReminderTitle;

  /// No description provided for @remindLater.
  ///
  /// In ru, this message translates to:
  /// **'Напомнить позже'**
  String get remindLater;

  /// No description provided for @hide.
  ///
  /// In ru, this message translates to:
  /// **'Скрыть'**
  String get hide;

  /// No description provided for @contextSeason.
  ///
  /// In ru, this message translates to:
  /// **'Сезон'**
  String get contextSeason;

  /// No description provided for @contextWeather.
  ///
  /// In ru, this message translates to:
  /// **'Погода'**
  String get contextWeather;

  /// No description provided for @contextTime.
  ///
  /// In ru, this message translates to:
  /// **'Время'**
  String get contextTime;

  /// No description provided for @contextOccasion.
  ///
  /// In ru, this message translates to:
  /// **'Повод'**
  String get contextOccasion;

  /// No description provided for @outfitSelection.
  ///
  /// In ru, this message translates to:
  /// **'Подбор образа'**
  String get outfitSelection;

  /// No description provided for @collapseOutfitSelection.
  ///
  /// In ru, this message translates to:
  /// **'Свернуть подбор образа'**
  String get collapseOutfitSelection;

  /// No description provided for @expandOutfitSelection.
  ///
  /// In ru, this message translates to:
  /// **'Развернуть подбор образа'**
  String get expandOutfitSelection;

  /// No description provided for @apply.
  ///
  /// In ru, this message translates to:
  /// **'Применить'**
  String get apply;

  /// No description provided for @cancel.
  ///
  /// In ru, this message translates to:
  /// **'Отмена'**
  String get cancel;

  /// No description provided for @save.
  ///
  /// In ru, this message translates to:
  /// **'Сохранить'**
  String get save;

  /// No description provided for @delete.
  ///
  /// In ru, this message translates to:
  /// **'Удалить'**
  String get delete;

  /// No description provided for @edit.
  ///
  /// In ru, this message translates to:
  /// **'Редактировать'**
  String get edit;

  /// No description provided for @close.
  ///
  /// In ru, this message translates to:
  /// **'Закрыть'**
  String get close;

  /// No description provided for @retry.
  ///
  /// In ru, this message translates to:
  /// **'Повторить'**
  String get retry;

  /// No description provided for @tryAgain.
  ///
  /// In ru, this message translates to:
  /// **'Попробуйте ещё раз.'**
  String get tryAgain;

  /// No description provided for @reset.
  ///
  /// In ru, this message translates to:
  /// **'Сбросить'**
  String get reset;

  /// No description provided for @show.
  ///
  /// In ru, this message translates to:
  /// **'Показать'**
  String get show;

  /// No description provided for @itemCategoryTop.
  ///
  /// In ru, this message translates to:
  /// **'Верх'**
  String get itemCategoryTop;

  /// No description provided for @itemCategoryBottom.
  ///
  /// In ru, this message translates to:
  /// **'Низ'**
  String get itemCategoryBottom;

  /// No description provided for @itemCategoryDress.
  ///
  /// In ru, this message translates to:
  /// **'Платье'**
  String get itemCategoryDress;

  /// No description provided for @itemCategoryOuterwear.
  ///
  /// In ru, this message translates to:
  /// **'Верхняя одежда'**
  String get itemCategoryOuterwear;

  /// No description provided for @itemCategoryShoes.
  ///
  /// In ru, this message translates to:
  /// **'Обувь'**
  String get itemCategoryShoes;

  /// No description provided for @itemCategoryAccessory.
  ///
  /// In ru, this message translates to:
  /// **'Аксессуар'**
  String get itemCategoryAccessory;

  /// No description provided for @itemCategoryBag.
  ///
  /// In ru, this message translates to:
  /// **'Сумка'**
  String get itemCategoryBag;

  /// No description provided for @itemCategoryHeadwear.
  ///
  /// In ru, this message translates to:
  /// **'Головной убор'**
  String get itemCategoryHeadwear;

  /// No description provided for @itemCategoryOther.
  ///
  /// In ru, this message translates to:
  /// **'Другое'**
  String get itemCategoryOther;

  /// No description provided for @patternSolid.
  ///
  /// In ru, this message translates to:
  /// **'Однотонный'**
  String get patternSolid;

  /// No description provided for @patternStriped.
  ///
  /// In ru, this message translates to:
  /// **'Полоска'**
  String get patternStriped;

  /// No description provided for @patternCheckered.
  ///
  /// In ru, this message translates to:
  /// **'Клетка'**
  String get patternCheckered;

  /// No description provided for @patternFloral.
  ///
  /// In ru, this message translates to:
  /// **'Цветочный'**
  String get patternFloral;

  /// No description provided for @patternGraphic.
  ///
  /// In ru, this message translates to:
  /// **'Графика'**
  String get patternGraphic;

  /// No description provided for @patternOther.
  ///
  /// In ru, this message translates to:
  /// **'Другой'**
  String get patternOther;

  /// No description provided for @seasonWinter.
  ///
  /// In ru, this message translates to:
  /// **'Зима'**
  String get seasonWinter;

  /// No description provided for @seasonSpring.
  ///
  /// In ru, this message translates to:
  /// **'Весна'**
  String get seasonSpring;

  /// No description provided for @seasonSummer.
  ///
  /// In ru, this message translates to:
  /// **'Лето'**
  String get seasonSummer;

  /// No description provided for @seasonAutumn.
  ///
  /// In ru, this message translates to:
  /// **'Осень'**
  String get seasonAutumn;

  /// No description provided for @weatherSunny.
  ///
  /// In ru, this message translates to:
  /// **'Солнечно'**
  String get weatherSunny;

  /// No description provided for @weatherCloudy.
  ///
  /// In ru, this message translates to:
  /// **'Облачно'**
  String get weatherCloudy;

  /// No description provided for @weatherRain.
  ///
  /// In ru, this message translates to:
  /// **'Дождь'**
  String get weatherRain;

  /// No description provided for @weatherSnow.
  ///
  /// In ru, this message translates to:
  /// **'Снег'**
  String get weatherSnow;

  /// No description provided for @weatherHot.
  ///
  /// In ru, this message translates to:
  /// **'Жарко'**
  String get weatherHot;

  /// No description provided for @weatherCold.
  ///
  /// In ru, this message translates to:
  /// **'Холодно'**
  String get weatherCold;

  /// No description provided for @dayPartMorning.
  ///
  /// In ru, this message translates to:
  /// **'Утро'**
  String get dayPartMorning;

  /// No description provided for @dayPartDay.
  ///
  /// In ru, this message translates to:
  /// **'День'**
  String get dayPartDay;

  /// No description provided for @dayPartEvening.
  ///
  /// In ru, this message translates to:
  /// **'Вечер'**
  String get dayPartEvening;

  /// No description provided for @dayPartNight.
  ///
  /// In ru, this message translates to:
  /// **'Ночь'**
  String get dayPartNight;

  /// No description provided for @occasionEveryday.
  ///
  /// In ru, this message translates to:
  /// **'Повседневный'**
  String get occasionEveryday;

  /// No description provided for @occasionWork.
  ///
  /// In ru, this message translates to:
  /// **'Работа'**
  String get occasionWork;

  /// No description provided for @occasionDate.
  ///
  /// In ru, this message translates to:
  /// **'Свидание'**
  String get occasionDate;

  /// No description provided for @occasionSport.
  ///
  /// In ru, this message translates to:
  /// **'Спорт'**
  String get occasionSport;

  /// No description provided for @occasionEvening.
  ///
  /// In ru, this message translates to:
  /// **'Вечерний выход'**
  String get occasionEvening;

  /// No description provided for @occasionTravel.
  ///
  /// In ru, this message translates to:
  /// **'Поездка'**
  String get occasionTravel;

  /// No description provided for @formalitySport.
  ///
  /// In ru, this message translates to:
  /// **'Спортивный'**
  String get formalitySport;

  /// No description provided for @formalityCasual.
  ///
  /// In ru, this message translates to:
  /// **'Повседневный'**
  String get formalityCasual;

  /// No description provided for @formalitySmartCasual.
  ///
  /// In ru, this message translates to:
  /// **'Смарт-кэжуал'**
  String get formalitySmartCasual;

  /// No description provided for @formalityBusiness.
  ///
  /// In ru, this message translates to:
  /// **'Деловой'**
  String get formalityBusiness;

  /// No description provided for @formalityFormal.
  ///
  /// In ru, this message translates to:
  /// **'Торжественный'**
  String get formalityFormal;

  /// No description provided for @colorWhite.
  ///
  /// In ru, this message translates to:
  /// **'Белый'**
  String get colorWhite;

  /// No description provided for @colorLightGray.
  ///
  /// In ru, this message translates to:
  /// **'Светло-серый'**
  String get colorLightGray;

  /// No description provided for @colorGray.
  ///
  /// In ru, this message translates to:
  /// **'Серый'**
  String get colorGray;

  /// No description provided for @colorDarkGray.
  ///
  /// In ru, this message translates to:
  /// **'Тёмно-серый'**
  String get colorDarkGray;

  /// No description provided for @colorBlack.
  ///
  /// In ru, this message translates to:
  /// **'Чёрный'**
  String get colorBlack;

  /// No description provided for @colorRed.
  ///
  /// In ru, this message translates to:
  /// **'Красный'**
  String get colorRed;

  /// No description provided for @colorBurgundy.
  ///
  /// In ru, this message translates to:
  /// **'Бордовый'**
  String get colorBurgundy;

  /// No description provided for @colorOrange.
  ///
  /// In ru, this message translates to:
  /// **'Оранжевый'**
  String get colorOrange;

  /// No description provided for @colorYellow.
  ///
  /// In ru, this message translates to:
  /// **'Жёлтый'**
  String get colorYellow;

  /// No description provided for @colorGreen.
  ///
  /// In ru, this message translates to:
  /// **'Зелёный'**
  String get colorGreen;

  /// No description provided for @colorTurquoise.
  ///
  /// In ru, this message translates to:
  /// **'Бирюзовый'**
  String get colorTurquoise;

  /// No description provided for @colorLightBlue.
  ///
  /// In ru, this message translates to:
  /// **'Голубой'**
  String get colorLightBlue;

  /// No description provided for @colorBlue.
  ///
  /// In ru, this message translates to:
  /// **'Синий'**
  String get colorBlue;

  /// No description provided for @colorDarkBlue.
  ///
  /// In ru, this message translates to:
  /// **'Тёмно-синий'**
  String get colorDarkBlue;

  /// No description provided for @colorPurple.
  ///
  /// In ru, this message translates to:
  /// **'Фиолетовый'**
  String get colorPurple;

  /// No description provided for @colorPink.
  ///
  /// In ru, this message translates to:
  /// **'Розовый'**
  String get colorPink;

  /// No description provided for @colorBrown.
  ///
  /// In ru, this message translates to:
  /// **'Коричневый'**
  String get colorBrown;

  /// No description provided for @colorBeige.
  ///
  /// In ru, this message translates to:
  /// **'Бежевый'**
  String get colorBeige;

  /// No description provided for @colorOptionLabel.
  ///
  /// In ru, this message translates to:
  /// **'{name} · {hex}'**
  String colorOptionLabel(String name, String hex);

  /// No description provided for @wardrobeSortTooltip.
  ///
  /// In ru, this message translates to:
  /// **'Сортировка'**
  String get wardrobeSortTooltip;

  /// No description provided for @sortNewest.
  ///
  /// In ru, this message translates to:
  /// **'Сначала новые'**
  String get sortNewest;

  /// No description provided for @sortByName.
  ///
  /// In ru, this message translates to:
  /// **'По названию'**
  String get sortByName;

  /// No description provided for @batchAddTooltip.
  ///
  /// In ru, this message translates to:
  /// **'Быстрое добавление'**
  String get batchAddTooltip;

  /// No description provided for @addOutfitByPhotoTooltip.
  ///
  /// In ru, this message translates to:
  /// **'Добавить образ по фото'**
  String get addOutfitByPhotoTooltip;

  /// No description provided for @addItemTooltip.
  ///
  /// In ru, this message translates to:
  /// **'Добавить вещь'**
  String get addItemTooltip;

  /// No description provided for @searchHint.
  ///
  /// In ru, this message translates to:
  /// **'Поиск по названию'**
  String get searchHint;

  /// No description provided for @clearSearchTooltip.
  ///
  /// In ru, this message translates to:
  /// **'Очистить поиск'**
  String get clearSearchTooltip;

  /// No description provided for @filtersSelected.
  ///
  /// In ru, this message translates to:
  /// **'Фильтры: выбраны'**
  String get filtersSelected;

  /// No description provided for @filters.
  ///
  /// In ru, this message translates to:
  /// **'Фильтры'**
  String get filters;

  /// No description provided for @openItemSemantics.
  ///
  /// In ru, this message translates to:
  /// **'Открыть вещь: {name}'**
  String openItemSemantics(String name);

  /// No description provided for @photoSemantics.
  ///
  /// In ru, this message translates to:
  /// **'Фото: {name}'**
  String photoSemantics(String name);

  /// No description provided for @wardrobeEmptyTitle.
  ///
  /// In ru, this message translates to:
  /// **'Гардероб пока пуст'**
  String get wardrobeEmptyTitle;

  /// No description provided for @wardrobeEmptyBody.
  ///
  /// In ru, this message translates to:
  /// **'Добавьте первую вещь по фото, и приложение начнёт подбирать образы.'**
  String get wardrobeEmptyBody;

  /// No description provided for @addItemButton.
  ///
  /// In ru, this message translates to:
  /// **'Добавить вещь'**
  String get addItemButton;

  /// No description provided for @nothingFound.
  ///
  /// In ru, this message translates to:
  /// **'Ничего не найдено'**
  String get nothingFound;

  /// No description provided for @nothingFoundBody.
  ///
  /// In ru, this message translates to:
  /// **'Измените запрос или сбросьте фильтры.'**
  String get nothingFoundBody;

  /// No description provided for @errorLoadWardrobe.
  ///
  /// In ru, this message translates to:
  /// **'Не удалось загрузить гардероб'**
  String get errorLoadWardrobe;

  /// No description provided for @errorSaveItems.
  ///
  /// In ru, this message translates to:
  /// **'Не удалось сохранить вещи'**
  String get errorSaveItems;

  /// No description provided for @errorSaveItem.
  ///
  /// In ru, this message translates to:
  /// **'Не удалось сохранить вещь'**
  String get errorSaveItem;

  /// No description provided for @errorDeleteItem.
  ///
  /// In ru, this message translates to:
  /// **'Не удалось удалить вещь'**
  String get errorDeleteItem;

  /// No description provided for @errorRecognizeOutfit.
  ///
  /// In ru, this message translates to:
  /// **'Не удалось распознать образ'**
  String get errorRecognizeOutfit;

  /// No description provided for @errorSavePhoto.
  ///
  /// In ru, this message translates to:
  /// **'Не удалось сохранить фото'**
  String get errorSavePhoto;

  /// No description provided for @deleteItemTitle.
  ///
  /// In ru, this message translates to:
  /// **'Удалить вещь?'**
  String get deleteItemTitle;

  /// No description provided for @deleteItemBody.
  ///
  /// In ru, this message translates to:
  /// **'«{name}» будет удалена из гардероба.'**
  String deleteItemBody(String name);

  /// No description provided for @itemFallbackName.
  ///
  /// In ru, this message translates to:
  /// **'Вещь {number}'**
  String itemFallbackName(int number);

  /// No description provided for @itemsAdded.
  ///
  /// In ru, this message translates to:
  /// **'{count, plural, one{Добавлена {count} вещь} few{Добавлено {count} вещи} many{Добавлено {count} вещей} other{Добавлено {count} вещи}}'**
  String itemsAdded(int count);

  /// No description provided for @errorDetectColor.
  ///
  /// In ru, this message translates to:
  /// **'Не удалось определить цвет'**
  String get errorDetectColor;

  /// No description provided for @errorNameRequired.
  ///
  /// In ru, this message translates to:
  /// **'Укажите название'**
  String get errorNameRequired;

  /// No description provided for @errorCategoryRequired.
  ///
  /// In ru, this message translates to:
  /// **'Выберите категорию'**
  String get errorCategoryRequired;

  /// No description provided for @errorColorFormat.
  ///
  /// In ru, this message translates to:
  /// **'Формат: #RRGGBB'**
  String get errorColorFormat;

  /// No description provided for @errorPhotoRequired.
  ///
  /// In ru, this message translates to:
  /// **'Добавьте фото'**
  String get errorPhotoRequired;

  /// No description provided for @editItemTitle.
  ///
  /// In ru, this message translates to:
  /// **'Редактировать вещь'**
  String get editItemTitle;

  /// No description provided for @newItemTitle.
  ///
  /// In ru, this message translates to:
  /// **'Новая вещь'**
  String get newItemTitle;

  /// No description provided for @itemPhotoSemantics.
  ///
  /// In ru, this message translates to:
  /// **'Фото вещи'**
  String get itemPhotoSemantics;

  /// No description provided for @detectingColor.
  ///
  /// In ru, this message translates to:
  /// **'Определяем цвет…'**
  String get detectingColor;

  /// No description provided for @detectColor.
  ///
  /// In ru, this message translates to:
  /// **'Определить цвет'**
  String get detectColor;

  /// No description provided for @takePhotoTooltip.
  ///
  /// In ru, this message translates to:
  /// **'Сделать фото'**
  String get takePhotoTooltip;

  /// No description provided for @photoSavedFillManually.
  ///
  /// In ru, this message translates to:
  /// **'Фото сохранено — заполните поля вручную.'**
  String get photoSavedFillManually;

  /// No description provided for @fieldName.
  ///
  /// In ru, this message translates to:
  /// **'Название'**
  String get fieldName;

  /// No description provided for @nameHintExample.
  ///
  /// In ru, this message translates to:
  /// **'Например, белая рубашка'**
  String get nameHintExample;

  /// No description provided for @fieldCategory.
  ///
  /// In ru, this message translates to:
  /// **'Категория'**
  String get fieldCategory;

  /// No description provided for @chooseCategoryHint.
  ///
  /// In ru, this message translates to:
  /// **'Выберите категорию'**
  String get chooseCategoryHint;

  /// No description provided for @fieldColors.
  ///
  /// In ru, this message translates to:
  /// **'Цвета'**
  String get fieldColors;

  /// No description provided for @colorsHint.
  ///
  /// In ru, this message translates to:
  /// **'#RRGGBB или #RRGGBB, #RRGGBB'**
  String get colorsHint;

  /// No description provided for @colorCandidatePrompt.
  ///
  /// In ru, this message translates to:
  /// **'Цвета с фото — выберите основной'**
  String get colorCandidatePrompt;

  /// No description provided for @fieldPattern.
  ///
  /// In ru, this message translates to:
  /// **'Узор'**
  String get fieldPattern;

  /// No description provided for @fieldFormality.
  ///
  /// In ru, this message translates to:
  /// **'Формальность'**
  String get fieldFormality;

  /// No description provided for @seasonsLabel.
  ///
  /// In ru, this message translates to:
  /// **'Сезоны'**
  String get seasonsLabel;

  /// No description provided for @fieldTags.
  ///
  /// In ru, this message translates to:
  /// **'Теги'**
  String get fieldTags;

  /// No description provided for @tagsHint.
  ///
  /// In ru, this message translates to:
  /// **'через запятую'**
  String get tagsHint;

  /// No description provided for @colorManualHint.
  ///
  /// In ru, this message translates to:
  /// **'Цвет определится по фото, а категорию, название и остальные поля выберите и заполните сами.'**
  String get colorManualHint;

  /// No description provided for @errorOpenPhoto.
  ///
  /// In ru, this message translates to:
  /// **'Не удалось открыть фото'**
  String get errorOpenPhoto;

  /// No description provided for @errorAtLeastOnePhoto.
  ///
  /// In ru, this message translates to:
  /// **'Добавьте хотя бы одно фото'**
  String get errorAtLeastOnePhoto;

  /// No description provided for @errorNameEachItem.
  ///
  /// In ru, this message translates to:
  /// **'Укажите название у каждой вещи'**
  String get errorNameEachItem;

  /// No description provided for @errorCategoryEachItem.
  ///
  /// In ru, this message translates to:
  /// **'Выберите категорию у каждой вещи'**
  String get errorCategoryEachItem;

  /// No description provided for @batchAddTitle.
  ///
  /// In ru, this message translates to:
  /// **'Быстрое добавление'**
  String get batchAddTitle;

  /// No description provided for @batchAddDescription.
  ///
  /// In ru, this message translates to:
  /// **'Выберите несколько фото — цвета определятся по фото, а категорию и название укажите сами.'**
  String get batchAddDescription;

  /// No description provided for @choosePhotos.
  ///
  /// In ru, this message translates to:
  /// **'Выбрать фото'**
  String get choosePhotos;

  /// No description provided for @removeTooltip.
  ///
  /// In ru, this message translates to:
  /// **'Убрать'**
  String get removeTooltip;

  /// No description provided for @hideColorPattern.
  ///
  /// In ru, this message translates to:
  /// **'Скрыть цвет и узор'**
  String get hideColorPattern;

  /// No description provided for @colorPattern.
  ///
  /// In ru, this message translates to:
  /// **'Цвет и узор'**
  String get colorPattern;

  /// No description provided for @filterColor.
  ///
  /// In ru, this message translates to:
  /// **'Цвет'**
  String get filterColor;

  /// No description provided for @myOutfitName.
  ///
  /// In ru, this message translates to:
  /// **'Мой образ'**
  String get myOutfitName;

  /// No description provided for @outfitSaved.
  ///
  /// In ru, this message translates to:
  /// **'Образ сохранён'**
  String get outfitSaved;

  /// No description provided for @errorSaveOutfit.
  ///
  /// In ru, this message translates to:
  /// **'Не удалось сохранить образ'**
  String get errorSaveOutfit;

  /// No description provided for @verdictGood.
  ///
  /// In ru, this message translates to:
  /// **'Подходит'**
  String get verdictGood;

  /// No description provided for @verdictWarnings.
  ///
  /// In ru, this message translates to:
  /// **'Есть замечания'**
  String get verdictWarnings;

  /// No description provided for @verdictImprove.
  ///
  /// In ru, this message translates to:
  /// **'Есть что улучшить'**
  String get verdictImprove;

  /// No description provided for @evaluationEmpty.
  ///
  /// In ru, this message translates to:
  /// **'В гардеробе пока нет вещей'**
  String get evaluationEmpty;

  /// No description provided for @evaluationSelectItems.
  ///
  /// In ru, this message translates to:
  /// **'Выберите вещи, чтобы оценивать образ'**
  String get evaluationSelectItems;

  /// No description provided for @evaluate.
  ///
  /// In ru, this message translates to:
  /// **'Оценить'**
  String get evaluate;

  /// No description provided for @saveAsOutfit.
  ///
  /// In ru, this message translates to:
  /// **'Сохранить как образ'**
  String get saveAsOutfit;

  /// No description provided for @errorSelectAtLeastOneItem.
  ///
  /// In ru, this message translates to:
  /// **'Выберите хотя бы одну вещь'**
  String get errorSelectAtLeastOneItem;

  /// No description provided for @newOutfitTitle.
  ///
  /// In ru, this message translates to:
  /// **'Новый образ'**
  String get newOutfitTitle;

  /// No description provided for @outfitPhotoSemantics.
  ///
  /// In ru, this message translates to:
  /// **'Фото образа'**
  String get outfitPhotoSemantics;

  /// No description provided for @addPhoto.
  ///
  /// In ru, this message translates to:
  /// **'Добавить фото'**
  String get addPhoto;

  /// No description provided for @changePhoto.
  ///
  /// In ru, this message translates to:
  /// **'Сменить фото'**
  String get changePhoto;

  /// No description provided for @outfitNameHint.
  ///
  /// In ru, this message translates to:
  /// **'Например, образ для офиса'**
  String get outfitNameHint;

  /// No description provided for @itemsFromWardrobe.
  ///
  /// In ru, this message translates to:
  /// **'Вещи из гардероба'**
  String get itemsFromWardrobe;

  /// No description provided for @wardrobeEmptyForOutfit.
  ///
  /// In ru, this message translates to:
  /// **'В гардеробе пока нет вещей.'**
  String get wardrobeEmptyForOutfit;

  /// No description provided for @outfitManualHint.
  ///
  /// In ru, this message translates to:
  /// **'Выберите вещи вручную — распознавание не обязательно. Фото и название помогут узнать образ позже.'**
  String get outfitManualHint;

  /// No description provided for @savedOutfit.
  ///
  /// In ru, this message translates to:
  /// **'Сохранённый образ'**
  String get savedOutfit;

  /// No description provided for @styleScoreLabel.
  ///
  /// In ru, this message translates to:
  /// **'Оценка стиля: {score}'**
  String styleScoreLabel(int score);

  /// No description provided for @reasons.
  ///
  /// In ru, this message translates to:
  /// **'Причины'**
  String get reasons;

  /// No description provided for @like.
  ///
  /// In ru, this message translates to:
  /// **'Нравится'**
  String get like;

  /// No description provided for @dislike.
  ///
  /// In ru, this message translates to:
  /// **'Не нравится'**
  String get dislike;

  /// No description provided for @addToFavorites.
  ///
  /// In ru, this message translates to:
  /// **'В избранное'**
  String get addToFavorites;

  /// No description provided for @addToHistory.
  ///
  /// In ru, this message translates to:
  /// **'В историю'**
  String get addToHistory;

  /// No description provided for @share.
  ///
  /// In ru, this message translates to:
  /// **'Поделиться'**
  String get share;

  /// No description provided for @selectionContext.
  ///
  /// In ru, this message translates to:
  /// **'Контекст подбора'**
  String get selectionContext;

  /// No description provided for @errorLoadItems.
  ///
  /// In ru, this message translates to:
  /// **'Не удалось загрузить вещи'**
  String get errorLoadItems;

  /// No description provided for @errorAddItemsFirst.
  ///
  /// In ru, this message translates to:
  /// **'Сначала добавьте вещи в гардероб'**
  String get errorAddItemsFirst;

  /// No description provided for @addedToFavorites.
  ///
  /// In ru, this message translates to:
  /// **'Добавлено в избранное'**
  String get addedToFavorites;

  /// No description provided for @errorAddToFavorites.
  ///
  /// In ru, this message translates to:
  /// **'Не удалось добавить в избранное'**
  String get errorAddToFavorites;

  /// No description provided for @addedToHistory.
  ///
  /// In ru, this message translates to:
  /// **'Добавлено в историю'**
  String get addedToHistory;

  /// No description provided for @errorAddToHistory.
  ///
  /// In ru, this message translates to:
  /// **'Не удалось добавить в историю'**
  String get errorAddToHistory;

  /// No description provided for @shareFailed.
  ///
  /// In ru, this message translates to:
  /// **'Не удалось поделиться'**
  String get shareFailed;

  /// No description provided for @errorSaveFeedback.
  ///
  /// In ru, this message translates to:
  /// **'Не удалось сохранить оценку'**
  String get errorSaveFeedback;

  /// No description provided for @feedbackLiked.
  ///
  /// In ru, this message translates to:
  /// **'Учтём: образ нравится'**
  String get feedbackLiked;

  /// No description provided for @feedbackDisliked.
  ///
  /// In ru, this message translates to:
  /// **'Учтём: образ не нравится'**
  String get feedbackDisliked;

  /// No description provided for @addOutfitTooltip.
  ///
  /// In ru, this message translates to:
  /// **'Добавить образ'**
  String get addOutfitTooltip;

  /// No description provided for @refreshLooksTooltip.
  ///
  /// In ru, this message translates to:
  /// **'Обновить образы'**
  String get refreshLooksTooltip;

  /// No description provided for @looksEmptyTitle.
  ///
  /// In ru, this message translates to:
  /// **'Пока нет образов'**
  String get looksEmptyTitle;

  /// No description provided for @looksEmptyBody.
  ///
  /// In ru, this message translates to:
  /// **'Добавьте вещи в гардероб и обновите рекомендации.'**
  String get looksEmptyBody;

  /// No description provided for @errorGenerateLooks.
  ///
  /// In ru, this message translates to:
  /// **'Не удалось подобрать образы'**
  String get errorGenerateLooks;

  /// No description provided for @pickedAutomatically.
  ///
  /// In ru, this message translates to:
  /// **'Подобран автоматически'**
  String get pickedAutomatically;

  /// No description provided for @inFavorites.
  ///
  /// In ru, this message translates to:
  /// **'В избранном'**
  String get inFavorites;

  /// No description provided for @outfitPhotoWithName.
  ///
  /// In ru, this message translates to:
  /// **'Фото образа: {name}'**
  String outfitPhotoWithName(String name);

  /// No description provided for @createdAt.
  ///
  /// In ru, this message translates to:
  /// **'Создан: {date}'**
  String createdAt(String date);

  /// No description provided for @shownAt.
  ///
  /// In ru, this message translates to:
  /// **'Показан: {date}'**
  String shownAt(String date);

  /// No description provided for @lastShownAt.
  ///
  /// In ru, this message translates to:
  /// **'Последний показ: {date}'**
  String lastShownAt(String date);

  /// No description provided for @outfitItemsTitle.
  ///
  /// In ru, this message translates to:
  /// **'Вещи в образе'**
  String get outfitItemsTitle;

  /// No description provided for @errorRemoveFavorite.
  ///
  /// In ru, this message translates to:
  /// **'Не удалось удалить из избранного'**
  String get errorRemoveFavorite;

  /// No description provided for @errorClearHistory.
  ///
  /// In ru, this message translates to:
  /// **'Не удалось очистить историю'**
  String get errorClearHistory;

  /// No description provided for @errorSaveFile.
  ///
  /// In ru, this message translates to:
  /// **'Не удалось сохранить файл'**
  String get errorSaveFile;

  /// No description provided for @backupSaved.
  ///
  /// In ru, this message translates to:
  /// **'Резервная копия сохранена'**
  String get backupSaved;

  /// No description provided for @backupSavedWithoutPhotos.
  ///
  /// In ru, this message translates to:
  /// **'Резервная копия сохранена без {count} фото'**
  String backupSavedWithoutPhotos(int count);

  /// No description provided for @errorCreateBackup.
  ///
  /// In ru, this message translates to:
  /// **'Не удалось создать резервную копию'**
  String get errorCreateBackup;

  /// No description provided for @replaceDataTitle.
  ///
  /// In ru, this message translates to:
  /// **'Заменить локальные данные?'**
  String get replaceDataTitle;

  /// No description provided for @replaceDataBody.
  ///
  /// In ru, this message translates to:
  /// **'Импорт заменит гардероб, образы, избранное, историю и оценки. Текущие данные будут перезаписаны.'**
  String get replaceDataBody;

  /// No description provided for @replace.
  ///
  /// In ru, this message translates to:
  /// **'Заменить'**
  String get replace;

  /// No description provided for @importedSummary.
  ///
  /// In ru, this message translates to:
  /// **'Импортировано: {wardrobeCount, plural, one{{wardrobeCount} вещь} few{{wardrobeCount} вещи} many{{wardrobeCount} вещей} other{{wardrobeCount} вещи}}, {outfitCount, plural, one{{outfitCount} образ} few{{outfitCount} образа} many{{outfitCount} образов} other{{outfitCount} образа}}'**
  String importedSummary(int wardrobeCount, int outfitCount);

  /// No description provided for @errorImportBackup.
  ///
  /// In ru, this message translates to:
  /// **'Не удалось импортировать резервную копию'**
  String get errorImportBackup;

  /// No description provided for @backupTooltip.
  ///
  /// In ru, this message translates to:
  /// **'Резервная копия'**
  String get backupTooltip;

  /// No description provided for @saveBackup.
  ///
  /// In ru, this message translates to:
  /// **'Сохранить резервную копию'**
  String get saveBackup;

  /// No description provided for @restoreFromFile.
  ///
  /// In ru, this message translates to:
  /// **'Восстановить из файла'**
  String get restoreFromFile;

  /// No description provided for @tabFavorites.
  ///
  /// In ru, this message translates to:
  /// **'Избранное'**
  String get tabFavorites;

  /// No description provided for @tabHistory.
  ///
  /// In ru, this message translates to:
  /// **'История'**
  String get tabHistory;

  /// No description provided for @favoritesEmptyTitle.
  ///
  /// In ru, this message translates to:
  /// **'Образов пока нет'**
  String get favoritesEmptyTitle;

  /// No description provided for @favoritesEmptyBody.
  ///
  /// In ru, this message translates to:
  /// **'Сохраните готовый образ, чтобы вернуться к нему позже.'**
  String get favoritesEmptyBody;

  /// No description provided for @favoritesTabEmptyTitle.
  ///
  /// In ru, this message translates to:
  /// **'В избранном пока пусто'**
  String get favoritesTabEmptyTitle;

  /// No description provided for @favoritesTabEmptyBody.
  ///
  /// In ru, this message translates to:
  /// **'Добавляйте образы в избранное, чтобы вернуться к ним позже.'**
  String get favoritesTabEmptyBody;

  /// No description provided for @clearHistory.
  ///
  /// In ru, this message translates to:
  /// **'Очистить историю'**
  String get clearHistory;

  /// No description provided for @historyEmptyTitle.
  ///
  /// In ru, this message translates to:
  /// **'История пока пуста'**
  String get historyEmptyTitle;

  /// No description provided for @historyEmptyBody.
  ///
  /// In ru, this message translates to:
  /// **'Показанные образы появятся здесь с датой показа.'**
  String get historyEmptyBody;

  /// No description provided for @removeFromFavoritesTooltip.
  ///
  /// In ru, this message translates to:
  /// **'Убрать из избранного'**
  String get removeFromFavoritesTooltip;

  /// No description provided for @itemsCountLabel.
  ///
  /// In ru, this message translates to:
  /// **'Вещей: {count}'**
  String itemsCountLabel(int count);

  /// No description provided for @errorLoadProfile.
  ///
  /// In ru, this message translates to:
  /// **'Не удалось загрузить профиль'**
  String get errorLoadProfile;

  /// No description provided for @seasonWinterGenitive.
  ///
  /// In ru, this message translates to:
  /// **'зимы'**
  String get seasonWinterGenitive;

  /// No description provided for @seasonSpringGenitive.
  ///
  /// In ru, this message translates to:
  /// **'весны'**
  String get seasonSpringGenitive;

  /// No description provided for @seasonSummerGenitive.
  ///
  /// In ru, this message translates to:
  /// **'лета'**
  String get seasonSummerGenitive;

  /// No description provided for @seasonAutumnGenitive.
  ///
  /// In ru, this message translates to:
  /// **'осени'**
  String get seasonAutumnGenitive;

  /// No description provided for @weatherSunnyLower.
  ///
  /// In ru, this message translates to:
  /// **'солнечно'**
  String get weatherSunnyLower;

  /// No description provided for @weatherCloudyLower.
  ///
  /// In ru, this message translates to:
  /// **'облачно'**
  String get weatherCloudyLower;

  /// No description provided for @weatherRainLower.
  ///
  /// In ru, this message translates to:
  /// **'дождь'**
  String get weatherRainLower;

  /// No description provided for @weatherSnowLower.
  ///
  /// In ru, this message translates to:
  /// **'снег'**
  String get weatherSnowLower;

  /// No description provided for @weatherHotLower.
  ///
  /// In ru, this message translates to:
  /// **'жарко'**
  String get weatherHotLower;

  /// No description provided for @weatherColdLower.
  ///
  /// In ru, this message translates to:
  /// **'холодно'**
  String get weatherColdLower;

  /// No description provided for @formalitySportLower.
  ///
  /// In ru, this message translates to:
  /// **'спортивный'**
  String get formalitySportLower;

  /// No description provided for @formalityCasualLower.
  ///
  /// In ru, this message translates to:
  /// **'повседневный'**
  String get formalityCasualLower;

  /// No description provided for @formalitySmartCasualLower.
  ///
  /// In ru, this message translates to:
  /// **'смарт-кэжуал'**
  String get formalitySmartCasualLower;

  /// No description provided for @formalityBusinessLower.
  ///
  /// In ru, this message translates to:
  /// **'деловой'**
  String get formalityBusinessLower;

  /// No description provided for @formalityFormalLower.
  ///
  /// In ru, this message translates to:
  /// **'формальный'**
  String get formalityFormalLower;

  /// No description provided for @ruleMissingTopBottom.
  ///
  /// In ru, this message translates to:
  /// **'верх и низ или платье'**
  String get ruleMissingTopBottom;

  /// No description provided for @ruleMissingShoes.
  ///
  /// In ru, this message translates to:
  /// **'обувь'**
  String get ruleMissingShoes;

  /// No description provided for @ruleMissingJoin.
  ///
  /// In ru, this message translates to:
  /// **' и '**
  String get ruleMissingJoin;

  /// No description provided for @ruleHotOuterwear.
  ///
  /// In ru, this message translates to:
  /// **'Жарко для верхней одежды.'**
  String get ruleHotOuterwear;

  /// No description provided for @ruleIncomplete.
  ///
  /// In ru, this message translates to:
  /// **'Образ неполный: не хватает {missing}.'**
  String ruleIncomplete(String missing);

  /// No description provided for @ruleFormalityMix.
  ///
  /// In ru, this message translates to:
  /// **'Слишком разный уровень формальности: от «{low}» до «{high}».'**
  String ruleFormalityMix(String low, String high);

  /// No description provided for @rulePatternTooMany.
  ///
  /// In ru, this message translates to:
  /// **'Слишком много узоров ({count}). Оставьте не больше одного узорчатого элемента.'**
  String rulePatternTooMany(int count);

  /// No description provided for @ruleColorTooMany.
  ///
  /// In ru, this message translates to:
  /// **'Слишком много акцентных цветов ({count}). Используйте не больше двух цветов, кроме нейтральных.'**
  String ruleColorTooMany(int count);

  /// No description provided for @ruleSeasonMismatch.
  ///
  /// In ru, this message translates to:
  /// **'«{name}» не подходит для {season}'**
  String ruleSeasonMismatch(String name, String season);

  /// No description provided for @ruleWeatherNeedsOuterwear.
  ///
  /// In ru, this message translates to:
  /// **'Для погоды «{weather}» нужна верхняя одежда.'**
  String ruleWeatherNeedsOuterwear(String weather);

  /// No description provided for @ruleOccasionMismatch.
  ///
  /// In ru, this message translates to:
  /// **'Не подходит для повода «{occasion}»: {details}.'**
  String ruleOccasionMismatch(String occasion, String details);

  /// No description provided for @reasonOccasionFit.
  ///
  /// In ru, this message translates to:
  /// **'Подходит для повода «{occasion}».'**
  String reasonOccasionFit(String occasion);

  /// No description provided for @reasonLikedOutfit.
  ///
  /// In ru, this message translates to:
  /// **'Вы отметили этот образ как подходящий.'**
  String get reasonLikedOutfit;

  /// No description provided for @reasonDislikedOutfit.
  ///
  /// In ru, this message translates to:
  /// **'Вы отметили этот образ как неподходящий.'**
  String get reasonDislikedOutfit;

  /// No description provided for @reasonSimilarLiked.
  ///
  /// In ru, this message translates to:
  /// **'Похожие вещи вам нравились.'**
  String get reasonSimilarLiked;

  /// No description provided for @reasonSimilarDisliked.
  ///
  /// In ru, this message translates to:
  /// **'Похожие вещи вам не нравились.'**
  String get reasonSimilarDisliked;

  /// No description provided for @shareOutfitIntro.
  ///
  /// In ru, this message translates to:
  /// **'Образ «{name}» из dressee.'**
  String shareOutfitIntro(String name);

  /// No description provided for @shareSummary.
  ///
  /// In ru, this message translates to:
  /// **'Сезон: {season}, погода: {weather}, время: {dayPart}.'**
  String shareSummary(String season, String weather, String dayPart);

  /// No description provided for @shareLinkLabel.
  ///
  /// In ru, this message translates to:
  /// **'Ссылка:'**
  String get shareLinkLabel;

  /// No description provided for @shareTitle.
  ///
  /// In ru, this message translates to:
  /// **'Образ: {name}'**
  String shareTitle(String name);

  /// No description provided for @shareSent.
  ///
  /// In ru, this message translates to:
  /// **'Образ отправлен'**
  String get shareSent;

  /// No description provided for @shareLinkCopied.
  ///
  /// In ru, this message translates to:
  /// **'Ссылка скопирована'**
  String get shareLinkCopied;

  /// No description provided for @shareTextCopied.
  ///
  /// In ru, this message translates to:
  /// **'Текст скопирован'**
  String get shareTextCopied;

  /// No description provided for @backupNewerVersion.
  ///
  /// In ru, this message translates to:
  /// **'Данные созданы более новой версией приложения'**
  String get backupNewerVersion;

  /// No description provided for @backupArchiveCorrupt.
  ///
  /// In ru, this message translates to:
  /// **'Архив повреждён'**
  String get backupArchiveCorrupt;

  /// No description provided for @backupNotDressee.
  ///
  /// In ru, this message translates to:
  /// **'Это не резервная копия dressee'**
  String get backupNotDressee;

  /// No description provided for @backupVersionUnsupported.
  ///
  /// In ru, this message translates to:
  /// **'Версия резервной копии не поддерживается'**
  String get backupVersionUnsupported;

  /// No description provided for @backupPhotosFieldCorrupt.
  ///
  /// In ru, this message translates to:
  /// **'Поле \"photos\" повреждено'**
  String get backupPhotosFieldCorrupt;

  /// No description provided for @backupPhotoCorrupt.
  ///
  /// In ru, this message translates to:
  /// **'Фото в резервной копии повреждено'**
  String get backupPhotoCorrupt;

  /// No description provided for @backupMissingPhotoFile.
  ///
  /// In ru, this message translates to:
  /// **'В архиве отсутствует файл фото'**
  String get backupMissingPhotoFile;

  /// No description provided for @backupManifestCorrupt.
  ///
  /// In ru, this message translates to:
  /// **'Манифест архива повреждён'**
  String get backupManifestCorrupt;

  /// No description provided for @backupExpectedJsonObject.
  ///
  /// In ru, this message translates to:
  /// **'Ожидался объект JSON'**
  String get backupExpectedJsonObject;

  /// No description provided for @backupHistoryRecordCorrupt.
  ///
  /// In ru, this message translates to:
  /// **'Запись истории повреждена'**
  String get backupHistoryRecordCorrupt;

  /// No description provided for @backupPhotoLinkCorrupt.
  ///
  /// In ru, this message translates to:
  /// **'Ссылка на фото повреждена'**
  String get backupPhotoLinkCorrupt;

  /// No description provided for @backupPhotoMissingInArchive.
  ///
  /// In ru, this message translates to:
  /// **'Фото отсутствует в архиве'**
  String get backupPhotoMissingInArchive;

  /// No description provided for @backupLocalDataCorrupt.
  ///
  /// In ru, this message translates to:
  /// **'Локальные данные повреждены'**
  String get backupLocalDataCorrupt;

  /// No description provided for @backupLocalRecordCorrupt.
  ///
  /// In ru, this message translates to:
  /// **'Локальная запись повреждена'**
  String get backupLocalRecordCorrupt;

  /// No description provided for @backupLocalLibraryCorrupt.
  ///
  /// In ru, this message translates to:
  /// **'Локальная библиотека повреждена'**
  String get backupLocalLibraryCorrupt;

  /// No description provided for @backupFavoritesCorrupt.
  ///
  /// In ru, this message translates to:
  /// **'Избранное повреждено'**
  String get backupFavoritesCorrupt;

  /// No description provided for @backupHistoryCorrupt.
  ///
  /// In ru, this message translates to:
  /// **'История повреждена'**
  String get backupHistoryCorrupt;

  /// No description provided for @backupHistoryDateCorrupt.
  ///
  /// In ru, this message translates to:
  /// **'Дата истории повреждена'**
  String get backupHistoryDateCorrupt;

  /// No description provided for @fileImportSnapshotMissing.
  ///
  /// In ru, this message translates to:
  /// **'Снимок импорта не найден'**
  String get fileImportSnapshotMissing;

  /// No description provided for @fileImportSnapshotCorrupt.
  ///
  /// In ru, this message translates to:
  /// **'Снимок импорта повреждён'**
  String get fileImportSnapshotCorrupt;

  /// No description provided for @migrationExpectedList.
  ///
  /// In ru, this message translates to:
  /// **'Ожидался список'**
  String get migrationExpectedList;

  /// No description provided for @migrationExpectedObject.
  ///
  /// In ru, this message translates to:
  /// **'Ожидался объект'**
  String get migrationExpectedObject;

  /// No description provided for @migrationLibraryCorrupt.
  ///
  /// In ru, this message translates to:
  /// **'Библиотека повреждена'**
  String get migrationLibraryCorrupt;

  /// No description provided for @storageQuotaError.
  ///
  /// In ru, this message translates to:
  /// **'Недостаточно места в браузере. Удалите лишние фото и сделайте резервную копию.'**
  String get storageQuotaError;

  /// No description provided for @storageUnavailableError.
  ///
  /// In ru, this message translates to:
  /// **'Хранилище браузера недоступно. Проверьте настройки приватности.'**
  String get storageUnavailableError;

  /// No description provided for @storagePlatformUnsupported.
  ///
  /// In ru, this message translates to:
  /// **'Платформа не поддерживает постоянное локальное хранилище'**
  String get storagePlatformUnsupported;

  /// No description provided for @zipEncryptedUnsupported.
  ///
  /// In ru, this message translates to:
  /// **'Зашифрованные файлы не поддерживаются'**
  String get zipEncryptedUnsupported;

  /// No description provided for @zipCompressionUnsupported.
  ///
  /// In ru, this message translates to:
  /// **'Сжатие в архиве не поддерживается'**
  String get zipCompressionUnsupported;

  /// No description provided for @photoFormatInvalid.
  ///
  /// In ru, this message translates to:
  /// **'Неверный формат фото'**
  String get photoFormatInvalid;

  /// No description provided for @backupCorruptWithError.
  ///
  /// In ru, this message translates to:
  /// **'Резервная копия повреждена: {error}'**
  String backupCorruptWithError(String error);

  /// No description provided for @backupFieldCorrupt.
  ///
  /// In ru, this message translates to:
  /// **'Поле \"{key}\" повреждено'**
  String backupFieldCorrupt(String key);

  /// No description provided for @backupRecordCorrupt.
  ///
  /// In ru, this message translates to:
  /// **'Запись в \"{key}\" повреждена'**
  String backupRecordCorrupt(String key);

  /// No description provided for @storageReadOnlyError.
  ///
  /// In ru, this message translates to:
  /// **'Данные в хранилище ({key}) не читаются. Репозиторий переведён в режим «только чтение»: сохранение и удаление отключены, файл не изменяется.'**
  String storageReadOnlyError(String key);

  /// No description provided for @nounTop.
  ///
  /// In ru, this message translates to:
  /// **'топ'**
  String get nounTop;

  /// No description provided for @nounTrousers.
  ///
  /// In ru, this message translates to:
  /// **'брюки'**
  String get nounTrousers;

  /// No description provided for @nounDress.
  ///
  /// In ru, this message translates to:
  /// **'платье'**
  String get nounDress;

  /// No description provided for @nounJacket.
  ///
  /// In ru, this message translates to:
  /// **'куртка'**
  String get nounJacket;

  /// No description provided for @nounShoes.
  ///
  /// In ru, this message translates to:
  /// **'обувь'**
  String get nounShoes;

  /// No description provided for @nounAccessory.
  ///
  /// In ru, this message translates to:
  /// **'аксессуар'**
  String get nounAccessory;

  /// No description provided for @nounBag.
  ///
  /// In ru, this message translates to:
  /// **'сумка'**
  String get nounBag;

  /// No description provided for @nounHeadwear.
  ///
  /// In ru, this message translates to:
  /// **'головной убор'**
  String get nounHeadwear;

  /// No description provided for @nounThing.
  ///
  /// In ru, this message translates to:
  /// **'вещь'**
  String get nounThing;

  /// No description provided for @nounTshirt.
  ///
  /// In ru, this message translates to:
  /// **'футболка'**
  String get nounTshirt;

  /// No description provided for @nounShirt.
  ///
  /// In ru, this message translates to:
  /// **'рубашка'**
  String get nounShirt;

  /// No description provided for @nounBlouse.
  ///
  /// In ru, this message translates to:
  /// **'блузка'**
  String get nounBlouse;

  /// No description provided for @nounSweater.
  ///
  /// In ru, this message translates to:
  /// **'свитер'**
  String get nounSweater;

  /// No description provided for @nounHoodie.
  ///
  /// In ru, this message translates to:
  /// **'худи'**
  String get nounHoodie;

  /// No description provided for @nounJeans.
  ///
  /// In ru, this message translates to:
  /// **'джинсы'**
  String get nounJeans;

  /// No description provided for @nounShorts.
  ///
  /// In ru, this message translates to:
  /// **'шорты'**
  String get nounShorts;

  /// No description provided for @nounSkirt.
  ///
  /// In ru, this message translates to:
  /// **'юбка'**
  String get nounSkirt;

  /// No description provided for @nounSneakers.
  ///
  /// In ru, this message translates to:
  /// **'кроссовки'**
  String get nounSneakers;

  /// No description provided for @nounBoots.
  ///
  /// In ru, this message translates to:
  /// **'ботинки'**
  String get nounBoots;

  /// No description provided for @nounHighBoots.
  ///
  /// In ru, this message translates to:
  /// **'сапоги'**
  String get nounHighBoots;

  /// No description provided for @nounHeels.
  ///
  /// In ru, this message translates to:
  /// **'туфли'**
  String get nounHeels;

  /// No description provided for @nounSandals.
  ///
  /// In ru, this message translates to:
  /// **'сандалии'**
  String get nounSandals;

  /// No description provided for @nounCoat.
  ///
  /// In ru, this message translates to:
  /// **'пальто'**
  String get nounCoat;

  /// No description provided for @nounBlazer.
  ///
  /// In ru, this message translates to:
  /// **'пиджак'**
  String get nounBlazer;

  /// No description provided for @nounPuffer.
  ///
  /// In ru, this message translates to:
  /// **'пуховик'**
  String get nounPuffer;

  /// No description provided for @nounTrench.
  ///
  /// In ru, this message translates to:
  /// **'плащ'**
  String get nounTrench;

  /// No description provided for @nounBackpack.
  ///
  /// In ru, this message translates to:
  /// **'рюкзак'**
  String get nounBackpack;

  /// No description provided for @nounBeanie.
  ///
  /// In ru, this message translates to:
  /// **'шапка'**
  String get nounBeanie;

  /// No description provided for @nounCap.
  ///
  /// In ru, this message translates to:
  /// **'кепка'**
  String get nounCap;

  /// No description provided for @nounGlasses.
  ///
  /// In ru, this message translates to:
  /// **'очки'**
  String get nounGlasses;

  /// No description provided for @nounBelt.
  ///
  /// In ru, this message translates to:
  /// **'ремень'**
  String get nounBelt;

  /// No description provided for @nounScarf.
  ///
  /// In ru, this message translates to:
  /// **'шарф'**
  String get nounScarf;

  /// No description provided for @colorWordWhite.
  ///
  /// In ru, this message translates to:
  /// **'{gender, select, masculine{Белый} feminine{Белая} neuter{Белое} pluralForm{Белые} other{Белые}}'**
  String colorWordWhite(String gender);

  /// No description provided for @colorWordBlack.
  ///
  /// In ru, this message translates to:
  /// **'{gender, select, masculine{Чёрный} feminine{Чёрная} neuter{Чёрное} pluralForm{Чёрные} other{Чёрные}}'**
  String colorWordBlack(String gender);

  /// No description provided for @colorWordGray.
  ///
  /// In ru, this message translates to:
  /// **'{gender, select, masculine{Серый} feminine{Серая} neuter{Серое} pluralForm{Серые} other{Серые}}'**
  String colorWordGray(String gender);

  /// No description provided for @colorWordRed.
  ///
  /// In ru, this message translates to:
  /// **'{gender, select, masculine{Красный} feminine{Красная} neuter{Красное} pluralForm{Красные} other{Красные}}'**
  String colorWordRed(String gender);

  /// No description provided for @colorWordBurgundy.
  ///
  /// In ru, this message translates to:
  /// **'{gender, select, masculine{Бордовый} feminine{Бордовая} neuter{Бордовое} pluralForm{Бордовые} other{Бордовые}}'**
  String colorWordBurgundy(String gender);

  /// No description provided for @colorWordOrange.
  ///
  /// In ru, this message translates to:
  /// **'{gender, select, masculine{Оранжевый} feminine{Оранжевая} neuter{Оранжевое} pluralForm{Оранжевые} other{Оранжевые}}'**
  String colorWordOrange(String gender);

  /// No description provided for @colorWordYellow.
  ///
  /// In ru, this message translates to:
  /// **'{gender, select, masculine{Жёлтый} feminine{Жёлтая} neuter{Жёлтое} pluralForm{Жёлтые} other{Жёлтые}}'**
  String colorWordYellow(String gender);

  /// No description provided for @colorWordGreen.
  ///
  /// In ru, this message translates to:
  /// **'{gender, select, masculine{Зелёный} feminine{Зелёная} neuter{Зелёное} pluralForm{Зелёные} other{Зелёные}}'**
  String colorWordGreen(String gender);

  /// No description provided for @colorWordLightBlue.
  ///
  /// In ru, this message translates to:
  /// **'{gender, select, masculine{Голубой} feminine{Голубая} neuter{Голубое} pluralForm{Голубые} other{Голубые}}'**
  String colorWordLightBlue(String gender);

  /// No description provided for @colorWordBlue.
  ///
  /// In ru, this message translates to:
  /// **'{gender, select, masculine{Синий} feminine{Синяя} neuter{Синее} pluralForm{Синие} other{Синие}}'**
  String colorWordBlue(String gender);

  /// No description provided for @colorWordPurple.
  ///
  /// In ru, this message translates to:
  /// **'{gender, select, masculine{Фиолетовый} feminine{Фиолетовая} neuter{Фиолетовое} pluralForm{Фиолетовые} other{Фиолетовые}}'**
  String colorWordPurple(String gender);

  /// No description provided for @colorWordPink.
  ///
  /// In ru, this message translates to:
  /// **'{gender, select, masculine{Розовый} feminine{Розовая} neuter{Розовое} pluralForm{Розовые} other{Розовые}}'**
  String colorWordPink(String gender);

  /// No description provided for @colorWordBrown.
  ///
  /// In ru, this message translates to:
  /// **'{gender, select, masculine{Коричневый} feminine{Коричневая} neuter{Коричневое} pluralForm{Коричневые} other{Коричневые}}'**
  String colorWordBrown(String gender);

  /// No description provided for @colorWordBeige.
  ///
  /// In ru, this message translates to:
  /// **'{gender, select, masculine{Бежевый} feminine{Бежевая} neuter{Бежевое} pluralForm{Бежевые} other{Бежевые}}'**
  String colorWordBeige(String gender);
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['ru'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'ru':
      return AppLocalizationsRu();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
