/// Stable local storage keys shared by repositories and backup archives.
abstract final class LocalStorageKeys {
  static const wardrobe = 'dressee.wardrobe.v1';
  static const outfits = 'dressee.outfits.v1';
  static const library = 'dressee.library.v1';
  static const preferences = 'dressee.preferences.v1';

  static const all = <String>[wardrobe, outfits, library, preferences];
}
