import 'dart:async';

import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:webview_flutter/webview_flutter.dart';

/// Postingan Instagram lewat embed resmi Instagram (foto/video, nama akun, caption).
/// Tinggi menyesuaikan isi embed; tautan di dalamnya dibuka di aplikasi Instagram / browser.
class EmbedInstagram extends StatefulWidget {
  final String embed; // https://www.instagram.com/p/KODE/embed/captioned/
  final String tautan; // https://www.instagram.com/p/KODE/
  const EmbedInstagram({super.key, required this.embed, required this.tautan});

  @override
  State<EmbedInstagram> createState() => _EmbedInstagramState();
}

class _EmbedInstagramState extends State<EmbedInstagram> {
  late final WebViewController _c;
  double _tinggi = 560;
  bool _memuat = true;
  bool _gagal = false;
  final List<Timer> _ukurLagi = [];

  @override
  void initState() {
    super.initState();
    _c = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setBackgroundColor(Colors.white)
      ..setNavigationDelegate(NavigationDelegate(
        onPageFinished: (_) {
          if (!mounted) return;
          setState(() => _memuat = false);
          // Isi embed (foto, caption) dimuat bertahap, jadi tingginya diukur beberapa kali.
          for (final ms in [0, 800, 2000, 4000]) {
            _ukurLagi.add(Timer(Duration(milliseconds: ms), _ukur));
          }
        },
        onWebResourceError: (e) {
          if ((e.isForMainFrame ?? true) && mounted) setState(() => _gagal = true);
        },
        onNavigationRequest: (r) {
          if (!r.isMainFrame || r.url.contains('/embed')) return NavigationDecision.navigate;
          _buka(r.url);
          return NavigationDecision.prevent;
        },
      ))
      ..loadRequest(Uri.parse(widget.embed));
  }

  @override
  void dispose() {
    for (final t in _ukurLagi) {
      t.cancel();
    }
    super.dispose();
  }

  Future<void> _ukur() async {
    try {
      final h = await _c.runJavaScriptReturningResult('Math.max(document.body.scrollHeight, document.documentElement.scrollHeight)');
      final t = double.tryParse(h.toString());
      if (t != null && t > 200 && mounted && (t - _tinggi).abs() > 4) setState(() => _tinggi = t.clamp(300, 2400).toDouble());
    } catch (_) {}
  }

  void _buka(String url) => launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication).catchError((_) => false);

  @override
  Widget build(BuildContext context) {
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      ClipRRect(
        borderRadius: BorderRadius.circular(12),
        child: _gagal
            ? Container(
                height: 160,
                color: Theme.of(context).colorScheme.surfaceContainerHighest,
                alignment: Alignment.center,
                padding: const EdgeInsets.all(16),
                child: const Text(
                  'Postingan Instagram tidak bisa dimuat. Periksa internet, atau postingannya sudah dihapus / akunnya dikunci.',
                  textAlign: TextAlign.center,
                ),
              )
            : SizedBox(
                height: _tinggi,
                child: Stack(children: [
                  WebViewWidget(controller: _c),
                  if (_memuat) const Center(child: CircularProgressIndicator()),
                ]),
              ),
      ),
      const SizedBox(height: 8),
      OutlinedButton.icon(
        onPressed: () => _buka(widget.tautan),
        icon: const Icon(Icons.open_in_new, size: 18),
        label: const Text('Buka di Instagram'),
      ),
    ]);
  }
}
