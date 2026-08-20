/// Parsed answer from the online configuration endpoint.
///
/// Wire format is `{ ok, url, expires, message }`; the field names are
/// renamed here for readability but the JSON keys stay identical so
/// the backend contract remains untouched.
class EventPass {
  const EventPass({
    required this.allowed,
    this.destination,
    this.diagnostic,
    this.expiresAt,
  });

  /// Mirrors the backend `ok` flag — true → route into the portal.
  final bool allowed;

  /// Mirrors the backend `url` — the URL to load inside the portal.
  final String? destination;

  /// Mirrors the backend `message` — diagnostic text (never shown to user).
  final String? diagnostic;

  /// Mirrors the backend `expires` — unix seconds until a refresh is needed.
  final int? expiresAt;

  factory EventPass.fromJson(Map<String, dynamic> json) {
    return EventPass(
      allowed: json['ok'] as bool? ?? false,
      destination: json['url'] as String?,
      diagnostic: json['message'] as String?,
      expiresAt: json['expires'] as int?,
    );
  }

  factory EventPass.failure(String reason) =>
      EventPass(allowed: false, diagnostic: reason);

  bool get hasDestination =>
      destination != null && destination!.isNotEmpty;
}
