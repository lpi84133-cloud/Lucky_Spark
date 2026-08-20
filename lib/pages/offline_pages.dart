import '../atlas/app_atlas.dart';

/// Bundled copies of the Privacy Policy and Support pages so both remain
/// available without a network connection. Rendered as black text on white.
///
/// URLs and the contact email are interpolated from [AppAtlas] at call time
/// so no plaintext link string ever appears as a literal in the Dart
/// snapshot — the bytes stay encoded through `packed_strings.dart`.
class OfflinePages {
  OfflinePages._();

  static const String _head = '''
<!DOCTYPE html>
<html lang="en">
<head>
<meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1">
<style>
  html, body { background:#FFFFFF; color:#000000; }
  body {
    margin:18px;
    font-family:-apple-system, "Segoe UI", Roboto, Arial, sans-serif;
    font-size:16px;
    line-height:1.62;
  }
  h1 { font-size:24px; margin:0 0 6px; color:#000000; }
  h2 { font-size:18px; margin:22px 0 6px; color:#000000; }
  p, li { color:#000000; }
  ul { padding-left:20px; }
  .meta { color:#333333; font-size:14px; margin-bottom:18px; }
  .box {
    border:1px solid #CCCCCC; border-radius:10px;
    padding:12px 14px; margin:16px 0; background:#F7F7F7; color:#000000;
  }
  .email { font-weight:700; color:#000000; word-break:break-all; }
</style>
</head>
<body>
''';

  static const String _foot = '</body></html>';

  static String get privacy {
    final String email = AppAtlas.supportEmail;
    final String privacyUrl = AppAtlas.privacyUrl;
    return '''$_head
<h1>Privacy Policy</h1>
<div class="meta">Effective date: June 2026 &middot; ${AppAtlas.displayName}</div>

<p>Developer ("we", "us", or "our") operates the <strong>${AppAtlas.displayName}</strong>
mobile application ("Service"). This Privacy Policy explains how information is
collected, used, and protected when you use the Service.</p>

<h2>Information We Collect</h2>
<p>The Service may collect limited technical information necessary for
operation and improvement of the application, including:</p>
<ul>
  <li>Device type and model</li>
  <li>Operating system version</li>
  <li>Anonymous usage statistics</li>
  <li>Diagnostic and crash information</li>
  <li>IP address (when required for security and analytics purposes)</li>
</ul>
<p>We do not intentionally collect sensitive personal information such as
financial account details, government-issued identification numbers, or
biometric data.</p>

<h2>Information Stored On Your Device</h2>
<p>Your game progress, settings and player name are stored locally on your
device only. They are not uploaded to us or to any third party. Uninstalling
the application deletes this data from the device.</p>

<h2>How We Use Information</h2>
<ul>
  <li>Provide and maintain the Service</li>
  <li>Improve app functionality and user experience</li>
  <li>Monitor application performance and stability</li>
  <li>Detect, prevent, and resolve technical issues</li>
  <li>Comply with legal obligations</li>
</ul>

<h2>Data Storage and Security</h2>
<p>We take reasonable measures to protect information from unauthorized access,
alteration, disclosure, or destruction. However, no method of electronic
transmission or storage is completely secure.</p>

<h2>Third-Party Services</h2>
<p>The Service may use third-party providers for analytics, crash reporting,
hosting, or other operational purposes. These providers may process information
solely to provide services on our behalf.</p>

<h2>Data Retention</h2>
<p>We retain information only for as long as necessary to provide the Service,
comply with legal obligations, resolve disputes, and enforce agreements.</p>

<h2>Data Deletion</h2>
<p>Users have the right to request deletion of their personal data. To request
deletion of data associated with ${AppAtlas.displayName}, please contact us at:</p>
<div class="box">Email: <span class="email">$email</span></div>
<p>When submitting a deletion request, please provide sufficient information to
identify your account or device. Verified requests will be processed within a
reasonable timeframe.</p>
<p>Because the application stores game data only on the user's device, you may
permanently delete all stored data by uninstalling the application or by using
the "Reset progress" option in the app settings.</p>

<h2>Your Rights</h2>
<p>Depending on your location, you may have rights regarding access,
correction, deletion, restriction, or portability of your personal data under
applicable privacy laws, including the GDPR.</p>

<h2>Children's Privacy</h2>
<p>The Service is not intended for children under the age of 18, and we do not
knowingly collect personal information from children.</p>

<h2>Changes to This Privacy Policy</h2>
<p>We may update this Privacy Policy from time to time. Changes become
effective when posted. Users are encouraged to review this policy
periodically.</p>

<h2>Contact Us</h2>
<p>If you have questions about this Privacy Policy or wish to exercise your
privacy rights, please contact:</p>
<div class="box">
  Developer: ${AppAtlas.displayName}<br>
  Email: <span class="email">$email</span><br>
  Web: $privacyUrl
</div>
$_foot''';
  }

  static String get support {
    final String email = AppAtlas.supportEmail;
    final String supportUrl = AppAtlas.supportUrl;
    return '''$_head
<h1>Support</h1>
<div class="meta">${AppAtlas.displayName} &middot; help &amp; frequently asked questions</div>

<p>Need a hand? Send us a message and include your device model and a short
description of the problem so we can help faster.</p>
<div class="box">
  Email: <span class="email">$email</span><br>
  Support page: $supportUrl
</div>

<h2>How do I control the coin?</h2>
<p>Swipe left or right, or tap the left and right half of the screen. The coin
moves forward automatically; you only choose the lane.</p>

<h2>What is Lucky Charge and Lucky Burst?</h2>
<p>Collecting clovers, stars, fruit, berries and energy crystals fills the
Lucky Charge bar at the top of the screen. When the bar is full, Lucky Burst
activates: you become invincible for a few seconds, nearby coins are attracted
to you and weak obstacles break for bonus coins.</p>

<h2>How do I unlock the other zones?</h2>
<p>Zones unlock by beating distance records: Ruby Circuit at 500 m, Star
District at 1500 m and Golden Core at 3000 m. Your best distance is shown in
the main menu.</p>

<h2>What do the coins do?</h2>
<p>Coins are earned during runs and spent on permanent upgrades such as a
longer Lucky Burst, a stronger magnet or a higher coin value. Upgrades apply to
every following run.</p>

<h2>The game feels too hard</h2>
<p>Buy the "Head Start" and "Start Energy" upgrades first, stay in the middle
lane while you learn the patterns, and use the R symbol shields to survive one
extra collision.</p>

<h2>Does the game need an internet connection?</h2>
<p>No. The whole game runs offline. A connection is only used to open the
latest version of these information pages.</p>

<h2>How can I delete my data?</h2>
<p>Use "Reset progress" in Settings to erase your local progress, or uninstall
the app to remove everything. For any other request write to
<span class="email">$email</span>.</p>
$_foot''';
  }
}
