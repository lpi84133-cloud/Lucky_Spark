/// Persisted decision the shell made on the first launch of this install.
///
/// - [overlay] — previous run resolved to the online overlay (WebView).
/// - [game]    — previous run resolved to the native game.
/// - [pending] — no decision persisted yet (fresh install).
enum BootMode {
  overlay,
  game,
  pending;

  static BootMode restore(String? raw) {
    switch (raw) {
      case 'overlay':
        return BootMode.overlay;
      case 'game':
        return BootMode.game;
      default:
        return BootMode.pending;
    }
  }

  String serialize() => name;
}
