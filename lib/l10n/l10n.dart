import 'package:dressee/l10n/app_localizations.dart';
import 'package:flutter/widgets.dart';

export 'package:dressee/l10n/app_localizations.dart';

final AppLocalizations _fallbackLocalizations = lookupAppLocalizations(
  const Locale('ru'),
);

/// Russian ARB strings for code that has no [BuildContext] (rules, services).
AppLocalizations get appStrings => _fallbackLocalizations;

/// Localization lookup that also works in widget tests without delegates.
extension AppLocalizationsContext on BuildContext {
  AppLocalizations get l10n =>
      AppLocalizations.of(this) ?? _fallbackLocalizations;
}
