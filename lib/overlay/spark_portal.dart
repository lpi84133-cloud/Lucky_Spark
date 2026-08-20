import 'dart:async';
import 'dart:io';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:webview_flutter/webview_flutter.dart';
import 'package:webview_flutter_android/webview_flutter_android.dart';

import '../link/net_sensor.dart';
import '../link/spark_http.dart';
import '../link/spark_pushes.dart';
import '../link/spark_vault.dart';
import 'offline_page.dart';

// ============================================================
// SparkPortal — full-screen WebView overlay (online mode)
// ============================================================
// Hosts the config URL with:
//   • forged real-device UA (matches sparkHttp)
//   • both orientations, immersive system UI
//   • external-scheme hand-off (tel:, mailto:, tg:, whatsapp:, intent:)
//   • redirect-loop recovery (3 retries)
//   • live connectivity guard (immediate offline swap, no DNS probe)
//   • warm push URL routing
//   • native file chooser (via MethodChannel → MainActivity)
//   • third-party cookies, media autoplay, DRM permission grant
//   • safe-area CSS neutralisation (never touches site's own padding)
//   • keyboard scroll fix (auto behaviour, single delayed pass)
// ============================================================

class SparkPortal extends StatefulWidget {
  const SparkPortal({
    super.key,
    required this.destination,
    required this.vault,
    required this.pushes,
    required this.netSensor,
  });

  final String destination;
  final SparkVault vault;
  final LsPushCenter pushes;
  final NetSensor netSensor;

  @override
  State<SparkPortal> createState() => _SparkPortalState();
}

class _SparkPortalState extends State<SparkPortal>
    with WidgetsBindingObserver {
  late final WebViewController _web;
  bool _spinning = true;
  bool _offlineShown = false;
  String? _lastMainFrameUrl;
  int _redirectRetries = 0;
  StreamSubscription<List<ConnectivityResult>>? _connSub;
  static const MethodChannel _picker =
      MethodChannel('luckyspark/native_pick');

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    // Overlay screens support every orientation. The native game re-locks
    // to portrait inside its own loading screen when the router picks it.
    SystemChrome.setPreferredOrientations(<DeviceOrientation>[
      DeviceOrientation.portraitUp,
      DeviceOrientation.portraitDown,
      DeviceOrientation.landscapeLeft,
      DeviceOrientation.landscapeRight,
    ]);
    _goImmersive();
    _buildController();

    widget.pushes.onUrlIntent = (String url) {
      if (mounted) _web.loadRequest(Uri.parse(url));
    };

    _connSub = widget.netSensor.changes
        .listen((List<ConnectivityResult> results) {
      if (results.isNotEmpty &&
          results.every((ConnectivityResult r) => r == ConnectivityResult.none)) {
        // Jump to offline immediately — do NOT wait for a DNS probe
        // (it can hang up to 7 s while offline, during which the WebView
        // renders its own native error page).
        _openOffline();
      }
    });
  }

  void _goImmersive() {
    // Hide both system bars so no HUD appears on top of the content.
    // The keyboard is handled purely by JS scrollIntoView.
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _goImmersive();
  }

  void _buildController() {
    _web = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setUserAgent(sparkHttp.userAgent)
      ..setBackgroundColor(Colors.black)
      ..enableZoom(false)
      ..setNavigationDelegate(NavigationDelegate(
        onPageStarted: (_) {
          if (mounted) setState(() => _spinning = true);
        },
        onPageFinished: (_) {
          if (mounted) setState(() => _spinning = false);
          _redirectRetries = 0;
          _injectSafeAreaOverride();
          _injectKeyboardScrollFix();
        },
        onWebResourceError: (WebResourceError err) {
          if (err.isForMainFrame != true) return;
          final String desc = err.description.toLowerCase();

          final bool isLoop = desc.contains('too_many_redirects') ||
              desc.contains('too many redirects') ||
              err.errorCode == -1007 ||
              err.errorCode == -9;
          if (isLoop &&
              _lastMainFrameUrl != null &&
              _redirectRetries < 3) {
            _redirectRetries++;
            _web.loadRequest(Uri.parse(_lastMainFrameUrl!));
            return;
          }
          // Probe connectivity and swap to NoWifi if the load truly failed.
          // Never pin the spinner here — a stuck spinner would freeze any
          // subsequent in-portal navigation until the user force-quits.
          if (mounted) setState(() => _spinning = false);
          _guardOffline();
        },
        onNavigationRequest: (NavigationRequest req) {
          final Uri? uri = Uri.tryParse(req.url);
          if (uri == null) return NavigationDecision.prevent;
          const Set<String> inApp = <String>{
            'http',
            'https',
            'about',
            'data',
            'blob',
          };
          if (inApp.contains(uri.scheme)) {
            if (req.isMainFrame) _lastMainFrameUrl = req.url;
            return NavigationDecision.navigate;
          }
          _handoffExternal(uri);
          return NavigationDecision.prevent;
        },
      ));

    _tuneAndroid();
    _web.loadRequest(Uri.parse(widget.destination));
  }

  void _tuneAndroid() {
    if (!Platform.isAndroid) return;
    if (_web.platform is! AndroidWebViewController) return;
    final AndroidWebViewController controller =
        _web.platform as AndroidWebViewController;

    // Inline autoplay video (no tap-to-start). TZ §19.
    controller.setMediaPlaybackRequiresUserGesture(false);

    // Auto-grant Protected Media / DRM / MIDI permissions so partner
    // video streams (Widevine, EME) play without a modal prompt. TZ §20.
    controller.setOnPlatformPermissionRequest(
      (PlatformWebViewPermissionRequest req) => req.grant(),
    );

    // Wire <input type="file"> to the native chooser via MethodChannel
    // — no `file_picker` dependency needed. TZ §22.
    controller.setOnShowFileSelector(_pickFilesNatively);

    // Third-party cookies are required for OAuth / payment sessions to
    // survive the redirect back to the partner domain. TZ §17.
    final AndroidWebViewCookieManager cookies = AndroidWebViewCookieManager(
      AndroidWebViewCookieManagerCreationParams
          .fromPlatformWebViewCookieManagerCreationParams(
        const PlatformWebViewCookieManagerCreationParams(),
      ),
    );
    cookies.setAcceptThirdPartyCookies(controller, true);
  }

  Future<List<String>> _pickFilesNatively(FileSelectorParams params) async {
    try {
      final List<Object?>? picked =
          await _picker.invokeMethod<List<Object?>>('pick', <String, Object>{
        'multiple': params.mode == FileSelectorMode.openMultiple,
        'mimeTypes': params.acceptTypes
            .where((String t) => t.trim().isNotEmpty)
            .toList(),
      });
      if (picked == null) return const <String>[];
      return picked.whereType<String>().toList();
    } catch (_) {
      return const <String>[];
    }
  }

  Future<void> _handoffExternal(Uri uri) async {
    try {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    } catch (_) {}
  }

  // Probe-then-show — used for WebView load errors that can be transient.
  Future<void> _guardOffline() async {
    if (_offlineShown) return;
    final bool online = await widget.netSensor.isReachable();
    if (online) return;
    _openOffline();
  }

  // Synchronous swap to the offline page. Retry rebuilds the WebView at
  // the last known main-frame URL.
  void _openOffline() {
    if (_offlineShown || !mounted) return;
    _offlineShown = true;
    final String current = _lastMainFrameUrl ?? widget.destination;
    Navigator.of(context).pushReplacement(
      MaterialPageRoute<void>(
        builder: (_) => NoWifiPage(
          onRetryBuild: (_) => SparkPortal(
            destination: current,
            vault: widget.vault,
            pushes: widget.pushes,
            netSensor: widget.netSensor,
          ),
        ),
      ),
    );
  }

  // Scrolls focused inputs above the keyboard. Uses behaviour:'auto'
  // and a single delayed pass to avoid fighting the keyboard animation
  // (jitter root causes A + B per pitfalls §3).
  void _injectKeyboardScrollFix() {
    _web.runJavaScript(r'''
(function(){
  if (window.__lsKbFix) return; window.__lsKbFix = true;
  function isEditable(el){
    return el && (el.tagName==='INPUT' || el.tagName==='TEXTAREA' || el.isContentEditable);
  }
  function bring(){
    var el = document.activeElement; if(!isEditable(el)) return;
    var vp = window.visualViewport;
    if (vp){
      var r = el.getBoundingClientRect();
      var bottom = vp.offsetTop + vp.height;
      if (r.bottom > bottom - 20 || r.top < vp.offsetTop){
        el.scrollIntoView({ behavior:'auto', block:'nearest' });
      }
    } else {
      el.scrollIntoView({ behavior:'auto', block:'nearest' });
    }
  }
  document.addEventListener('focusin', function(e){
    if (isEditable(e.target)) setTimeout(bring, 350);
  });
  if (window.visualViewport){
    var prev = window.visualViewport.height;
    window.visualViewport.addEventListener('resize', function(){
      var h = window.visualViewport.height;
      if (h < prev) setTimeout(bring, 120);
      prev = h;
    });
  }
})();
''');
  }

  // Neutralises safe-area insets so notched Android devices show no
  // white bands. NEVER touches the site's own padding-left / -right on
  // html/body/#app/#root — that would squash the layout. See
  // .cursor/rules/webview_safe_area_injection.mdc.
  void _injectSafeAreaOverride() {
    _web.runJavaScript(r'''
(function(){
  if (window.__lsSaFix) return; window.__lsSaFix = true;
  var ID = '__ls_sa_override';
  var CSS =
    ':root{' +
      '--safe-area-inset-top:0px!important;' +
      '--safe-area-inset-right:0px!important;' +
      '--safe-area-inset-bottom:0px!important;' +
      '--safe-area-inset-left:0px!important;' +
      '--sat:0px!important;--sar:0px!important;' +
      '--sab:0px!important;--sal:0px!important;' +
      '--safe-top:0px!important;--safe-bottom:0px!important;' +
      '--safe-left:0px!important;--safe-right:0px!important;' +
    '}' +
    /* Only decorative headers — never html/body/#app/#root */
    '.gameview-mobile-header,.app-header,.js-safe-top{' +
      'padding-top:0!important;margin-top:0!important;' +
    '}';
  function kbOpen(){
    if (!window.visualViewport) return false;
    return window.visualViewport.height < window.innerHeight * 0.75;
  }
  function apply(){
    if (kbOpen()) return;
    var head = document.head || document.documentElement;
    if (!head) return;
    var m = document.querySelector('meta[name="viewport"]');
    if (m && !/viewport-fit\s*=\s*contain/i.test(m.getAttribute('content') || '')){
      var c = (m.getAttribute('content') || '').replace(/,?\s*viewport-fit\s*=\s*\w+/ig, '').trim();
      m.setAttribute('content', c + (c ? ', ' : '') + 'viewport-fit=contain');
    }
    var s = document.getElementById(ID);
    if (!s){
      s = document.createElement('style');
      s.id = ID;
      head.appendChild(s);
    }
    if (s.textContent !== CSS) s.textContent = CSS;
  }
  apply();
  ['pushState','replaceState'].forEach(function(fn){
    var orig = history[fn];
    history[fn] = function(){
      var r = orig.apply(this, arguments);
      setTimeout(apply, 80); setTimeout(apply, 400);
      return r;
    };
  });
  window.addEventListener('popstate', function(){ setTimeout(apply, 80); });
  setInterval(apply, 2500);
})();
''');
  }

  Future<void> _handleBack() async {
    if (await _web.canGoBack()) {
      await _web.goBack();
    }
    // On the first page, do nothing — never close the WebView (TZ §14).
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _connSub?.cancel();
    widget.pushes.onUrlIntent = null;
    SystemChrome.setEnabledSystemUIMode(
      SystemUiMode.manual,
      overlays: SystemUiOverlay.values,
    );
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final MediaQueryData mq = MediaQuery.of(context);
    final bool landscape = mq.orientation == Orientation.landscape;

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (bool didPop, _) async {
        if (!didPop) await _handleBack();
      },
      child: Scaffold(
        backgroundColor: Colors.black,
        // adjustResize in the manifest handles keyboard resize on the
        // native side — Flutter must NOT also resize or the WebView
        // gets two resize signals and content jumps (§10 of the guide).
        resizeToAvoidBottomInset: false,
        body: Stack(
          fit: StackFit.expand,
          children: <Widget>[
            // Camera-cutout safe zone for BOTH orientations (top in
            // portrait, side in landscape). No bottom inset — keyboard
            // is handled by the JS scroll fix.
            SafeArea(
              bottom: false,
              child: WebViewWidget(controller: _web),
            ),
            if (_spinning && !landscape)
              const ColoredBox(
                color: Color(0x66000000),
                child: Center(
                  child: CircularProgressIndicator(
                    valueColor:
                        AlwaysStoppedAnimation<Color>(Color(0xFFFFC629)),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
