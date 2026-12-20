import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:webview_flutter/webview_flutter.dart';
import '../util.dart';

const Color _navy = Color(0xFF0B1F5C);
const Color _red = Color(0xFFD32F2F);

/// মেনু → "গেম": খেলার তালিকা। এখন একটি গেম আছে; পরে আরও যোগ করা যাবে।
class GamesScreen extends StatefulWidget {
  const GamesScreen({super.key});

  @override
  State<GamesScreen> createState() => _GamesScreenState();
}

class _GamesScreenState extends State<GamesScreen> {
  int _best = 0;

  @override
  void initState() {
    super.initState();
    _loadBest();
  }

  Future<void> _loadBest() async {
    final p = await SharedPreferences.getInstance();
    if (mounted) setState(() => _best = p.getInt('game_bb_best') ?? 0);
  }

  Future<void> _open() async {
    await Navigator.of(context).push(MaterialPageRoute(builder: (_) => const BubbleGameScreen()));
    _loadBest();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('গেম')),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        GestureDetector(
          onTap: _open,
          child: Container(
            decoration: BoxDecoration(
              gradient: const LinearGradient(colors: [_navy, Color(0xFF1B3FA8)], begin: Alignment.topLeft, end: Alignment.bottomRight),
              borderRadius: BorderRadius.circular(24),
              boxShadow: [BoxShadow(color: Colors.black.withAlpha(50), blurRadius: 16, offset: const Offset(0, 8))],
            ),
            padding: const EdgeInsets.all(18),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                Container(
                  decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: Colors.white, width: 2.5)),
                  child: ClipOval(child: Image.asset('assets/logo.png', width: 58, height: 58)),
                ),
                const SizedBox(width: 14),
                const Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text('AS24 Bubble Shooter', style: TextStyle(color: Colors.white, fontSize: 21, fontWeight: FontWeight.w900)),
                    SizedBox(height: 2),
                    Text('AMAR SOKAL 24', style: TextStyle(color: Color(0xFFB9C6FF), fontSize: 12.5, letterSpacing: 1.5)),
                  ]),
                ),
              ]),
              const SizedBox(height: 14),
              SizedBox(
                height: 74,
                child: Row(children: [
                  for (final c in const [Color(0xFFFF6A5E), Color(0xFF58B0FF), Color(0xFF6DE06D), Color(0xFFFFD93B), Color(0xFFCF7BFF), Color(0xFF35E0D6)])
                    Expanded(
                      child: Center(
                        child: Container(
                          width: 44,
                          height: 44,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            gradient: RadialGradient(colors: [Colors.white, c, Color.lerp(c, Colors.black, 0.45)!], stops: const [0.0, 0.3, 1.0], center: const Alignment(-0.3, -0.35)),
                          ),
                        ),
                      ),
                    ),
                ]),
              ),
              const SizedBox(height: 6),
              const Text('একই রঙের বাবল মিলিয়ে ফাটান, স্কোর বাড়ান আর নিজের রেকর্ড ভাঙুন।', style: TextStyle(color: Colors.white, height: 1.45, fontSize: 15)),
              const SizedBox(height: 14),
              Row(children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                  decoration: BoxDecoration(color: Colors.white.withAlpha(30), borderRadius: BorderRadius.circular(20)),
                  child: Text('সর্বোচ্চ স্কোর: ${bn(_best)}', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700)),
                ),
                const Spacer(),
                FilledButton.icon(
                  style: FilledButton.styleFrom(backgroundColor: _red, shape: const StadiumBorder(), padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 12)),
                  onPressed: _open,
                  icon: const Icon(Icons.play_arrow_rounded, size: 26),
                  label: const Text('খেলুন', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
                ),
              ]),
            ]),
          ),
        ),
        const SizedBox(height: 18),
        Center(child: Text('আরও গেম শিগগিরই আসছে', style: TextStyle(color: Colors.grey.shade600))),
      ]),
    );
  }
}

/// গেমের পেজ: ফোনের ভেতরের ফাইল (assets/games/as24_bubble.html) থেকে চলে, ইন্টারনেট লাগে না।
class BubbleGameScreen extends StatefulWidget {
  const BubbleGameScreen({super.key});

  @override
  State<BubbleGameScreen> createState() => _BubbleGameScreenState();
}

class _BubbleGameScreenState extends State<BubbleGameScreen> {
  WebViewController? _c;

  @override
  void initState() {
    super.initState();
    _init();
  }

  Future<void> _init() async {
    final p = await SharedPreferences.getInstance();
    final best = p.getInt('game_bb_best') ?? 0;
    var html = await rootBundle.loadString('assets/games/as24_bubble.html');
    html = html.replaceAll('__AS24_BEST__', '$best');
    const base = 'https://amarsokal24.com/game/';
    final c = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setBackgroundColor(const Color(0xFF040A28))
      ..addJavaScriptChannel('AS24Game', onMessageReceived: (m) async {
        try {
          final j = jsonDecode(m.message) as Map;
          final b = (j['best'] as num).toInt();
          final sp = await SharedPreferences.getInstance();
          if (b > (sp.getInt('game_bb_best') ?? 0)) await sp.setInt('game_bb_best', b);
        } catch (_) {}
      })
      ..setNavigationDelegate(NavigationDelegate(onNavigationRequest: (r) {
        final u = r.url;
        if (u.startsWith(base) || u.startsWith('about:') || u.startsWith('data:')) return NavigationDecision.navigate;
        return NavigationDecision.prevent;
      }))
      ..loadHtmlString(html, baseUrl: base);
    if (mounted) setState(() => _c = c);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF040A28),
      appBar: AppBar(
        backgroundColor: _navy,
        foregroundColor: Colors.white,
        title: const Text('AS24 Bubble Shooter', style: TextStyle(fontWeight: FontWeight.w800)),
      ),
      body: _c == null ? const Center(child: CircularProgressIndicator(color: Colors.white)) : SafeArea(top: false, child: WebViewWidget(controller: _c!)),
    );
  }
}
