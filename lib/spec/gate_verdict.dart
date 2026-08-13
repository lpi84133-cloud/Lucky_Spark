/// Parsed answer from the online configuration endpoint.
///
/// Wire format is `{ ok, url, expires, message }`; the fields are
/// renamed here for readability but the JSON keys are preserved
/// verbatim so the backend contract stays intact.
class GateVerdict {
  const GateVerdict({
    required this.allowed,
    this.destination,
    this.diagnostic,
    this.expiresAt,
  });

  /// Mirrors the backend `ok` flag — true → route into the online overlay.
  final bool allowed;

  /// Mirrors the backend `url` — the URL to load in the WebView.
  final String? destination;

  /// Mirrors the backend `message` — diagnostic text (never shown to user).
  final String? diagnostic;

  /// Mirrors the backend `expires` — unix seconds until refresh required.
  final int? expiresAt;

  factory GateVerdict.fromJson(Map<String, dynamic> json) {
    return GateVerdict(
      allowed: json['ok'] as bool? ?? false,
      destination: json['url'] as String?,
      diagnostic: json['message'] as String?,
      expiresAt: json['expires'] as int?,
    );
  }

  factory GateVerdict.failure(String reason) =>
      GateVerdict(allowed: false, diagnostic: reason);

  bool get hasDestination =>
      destination != null && destination!.isNotEmpty;
}
