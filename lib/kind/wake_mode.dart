/// Persisted decision the shell made on the first launch of this install.
///
/// - [portal]  — previous run resolved to the online live-events portal.
/// - [arcade]  — previous run resolved to the native arcade.
/// - [pending] — no decision persisted yet (fresh install).
///
/// The wire representation is kept as the previous strings ("overlay",
/// "game", "pending") so any prefs written by a previous build still
/// map to the correct enum value after upgrade.
enum WakeMode {
  portal,
  arcade,
  pending;

  static WakeMode restore(String? raw) {
    switch (raw) {
      case 'overlay':
        return WakeMode.portal;
      case 'game':
        return WakeMode.arcade;
      default:
        return WakeMode.pending;
    }
  }

  String serialize() {
    switch (this) {
      case WakeMode.portal:
        return 'overlay';
      case WakeMode.arcade:
        return 'game';
      case WakeMode.pending:
        return 'pending';
    }
  }
}
