import 'dart:async';

import 'package:flutter/material.dart';
import 'package:webview_flutter/webview_flutter.dart';

import '../core/theme.dart';
import '../widgets/common.dart';
import 'offline_pages.dart';

enum InfoPage { privacy, support }

/// Shows the Privacy Policy / Support pages. The live page is loaded when a
/// connection is available; otherwise the bundled offline copy is rendered so
/// the information is always reachable. Both variants are forced to black text
/// on a white background for readability.
class InfoScreen extends StatefulWidget {
  const InfoScreen({super.key, required this.page});
  final InfoPage page;

  @override
  State<InfoScreen> createState() => _InfoScreenState();
}

class _InfoScreenState extends State<InfoScreen> {
  late final WebViewController _controller;
  bool _loading = true;
  bool _offlineCopy = false;
  Timer? _timeout;

  String get _url => widget.page == InfoPage.privacy
      ? 'https://luckysparrk.com/privacy-policy.html'
      : 'https://luckysparrk.com/support.html';

  String get _title =>
      widget.page == InfoPage.privacy ? 'Privacy Policy' : 'Support';

  String get _offlineHtml => widget.page == InfoPage.privacy
      ? OfflinePages.privacy
      : OfflinePages.support;

  static const String _forceReadableCss = '''
    (function() {
      var style = document.createElement('style');
      style.innerHTML = "html,body{background:#FFFFFF !important;color:#000000 !important;}"
        + "*{color:#000000 !important;background-color:transparent !important;"
        + "text-shadow:none !important;}"
        + "a{color:#0645AD !important;text-decoration:underline !important;}"
        + "body{margin:16px !important;font-size:16px !important;line-height:1.6 !important;"
        + "-webkit-text-size-adjust:100% !important;}";
      document.head.appendChild(style);
    })();
  ''';

  @override
  void initState() {
    super.initState();
    _controller = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setBackgroundColor(Colors.white)
      ..setNavigationDelegate(
        NavigationDelegate(
          onPageFinished: (_) async {
            _timeout?.cancel();
            await _controller.runJavaScript(_forceReadableCss);
            if (mounted) setState(() => _loading = false);
          },
          onWebResourceError: (error) {
            if (error.isForMainFrame ?? true) {
              _loadOffline();
            }
          },
          onHttpError: (_) => _loadOffline(),
          onNavigationRequest: (request) {
            // Keep the user inside the information pages.
            if (request.url.startsWith('http')) {
              return NavigationDecision.navigate;
            }
            return NavigationDecision.prevent;
          },
        ),
      );
    _startLoad();
  }

  void _startLoad() {
    _timeout = Timer(const Duration(seconds: 8), () {
      if (_loading && mounted) _loadOffline();
    });
    _controller.loadRequest(Uri.parse(_url));
  }

  void _loadOffline() {
    if (_offlineCopy) return;
    _timeout?.cancel();
    _offlineCopy = true;
    _controller.loadHtmlString(_offlineHtml);
    if (mounted) {
      setState(() {
        _loading = false;
      });
    }
  }

  void _retryOnline() {
    setState(() {
      _loading = true;
      _offlineCopy = false;
    });
    _startLoad();
  }

  @override
  void dispose() {
    _timeout?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: LsColors.bgDeep,
      body: SafeArea(
        child: Column(
          children: [
            ScreenHeader(
              title: _title,
              trailing: _offlineCopy
                  ? NeonIconButton(icon: Icons.refresh, onTap: _retryOnline)
                  : null,
            ),
            if (_offlineCopy)
              Container(
                width: double.infinity,
                margin: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                decoration: BoxDecoration(
                  color: LsColors.bgPanel,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                      color: LsColors.cyan.withValues(alpha: 0.5)),
                ),
                child: Text(
                  'Showing the copy stored inside the app.',
                  style: LsText.body(12, color: Colors.white70),
                ),
              ),
            Expanded(
              child: Container(
                margin: const EdgeInsets.fromLTRB(12, 0, 12, 12),
                clipBehavior: Clip.antiAlias,
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                      color: LsColors.purple.withValues(alpha: 0.6)),
                ),
                child: Stack(
                  children: [
                    WebViewWidget(controller: _controller),
                    if (_loading)
                      Container(
                        color: Colors.white,
                        alignment: Alignment.center,
                        child: const SizedBox(
                          width: 28,
                          height: 28,
                          child: CircularProgressIndicator(
                            strokeWidth: 2.6,
                            color: LsColors.purple,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
