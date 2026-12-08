/// Pure domain memory/cache coordination hook for Goals.
class MemoryManager {
  static final List<void Function()> _listeners = [];

  static void registerInvalidator(void Function() callback) {
    _listeners.add(callback);
  }

  static void clearGoalCache() {
    for (final listener in _listeners) {
      listener();
    }
  }

  static void onLogout() {
    clearGoalCache();
  }
}
