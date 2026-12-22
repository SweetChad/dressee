/// Lightweight change signal shared between local repositories and screens.
///
/// Repositories call [notifyChanged] after user-visible mutations; screens
/// listen and reload their visible data so tabs stay in sync.
class LocalDataChanges {
  final List<void Function()> _listeners = <void Function()>[];

  void addListener(void Function() listener) {
    _listeners.add(listener);
  }

  void removeListener(void Function() listener) {
    _listeners.remove(listener);
  }

  void notifyChanged() {
    for (final listener in List<void Function()>.of(_listeners)) {
      listener();
    }
  }
}
