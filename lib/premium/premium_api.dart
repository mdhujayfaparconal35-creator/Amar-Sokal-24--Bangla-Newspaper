import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import '../config.dart';
import '../rep/rep_api.dart';
import '../sys_notify.dart';

class PremiumError implements Exception {
  final String message;
  PremiumError(this.message);
  @override
  String toString() => message;
}

/// প্রিমিয়াম প্রতিনিধি আবেদন ও পেমেন্টের সার্ভার (T2: premium_api.php)।
/// সব মূল্য, বিকাশ নম্বর ও অনুমোদন সার্ভারে ঠিক হয়; অ্যাপ শুধু দেখায় ও জমা দেয়।
class PremiumApi {
  static const String base = '${AppConfig.t2Base}/premium_api.php';

  static Map<String, dynamic>? _cfg;
  static int _cfgAt = 0;

  static Future<String> device() async {
    final p = await SharedPreferences.getInstance();
    var d = p.getString('prem_device');
    if (d == null || d.length < 16) {
      d = RepApi.randomId(28);
      await p.setString('prem_device', d);
    }
    return d;
  }

  static Future<Map<String, dynamic>> _call(String action, {Map<String, String>? body}) async {
    final dev = await device();
    final uri = Uri.parse('$base?a=$action');
    final res = await http.post(uri, body: {'device': dev, ...?body}).timeout(const Duration(seconds: 20));
    Map<String, dynamic> j;
    try {
      j = Map<String, dynamic>.from(jsonDecode(utf8.decode(res.bodyBytes)) as Map);
    } catch (_) {
      throw PremiumError('সার্ভার থেকে সঠিক উত্তর আসেনি। একটু পরে আবার চেষ্টা করুন।');
    }
    if (j['ok'] != true) throw PremiumError('${j['msg'] ?? j['error'] ?? 'সমস্যা হয়েছে, আবার চেষ্টা করুন।'}');
    return j;
  }

  /// প্ল্যান, ফি, বিকাশ নম্বর — ১৫ মিনিট মনে রাখে। সার্ভার না পেলে null।
  static Future<Map<String, dynamic>?> config({bool force = false}) async {
    final now = DateTime.now().millisecondsSinceEpoch;
    if (!force && _cfg != null && now - _cfgAt < 15 * 60 * 1000) return _cfg;
    try {
      final j = await _call('config');
      _cfg = j;
      _cfgAt = now;
      return j;
    } catch (_) {
      return _cfg;
    }
  }

  /// ডাটাবেজ নাম্বার যাচাই: নাম, পদবি, ছবি ও সদস্যপদের অবস্থা ফেরত দেয়
  static Future<Map<String, dynamic>> lookup(String code) => _call('lookup', body: {'code': code});

  static Future<Map<String, dynamic>> apply({
    required String plan,
    required String code,
    required String name,
    required String phone,
    required String sender,
    required String trx,
  }) async {
    final j = await _call('apply', body: {
      'plan': plan,
      'code': code,
      'name': name,
      'phone': phone,
      'sender': sender,
      'trx': trx,
    });
    final p = await SharedPreferences.getInstance();
    await p.setBool('prem_has', true);
    return j;
  }

  static Future<Map<String, dynamic>> status() async {
    final j = await _call('status');
    final p = await SharedPreferences.getInstance();
    final items = (j['items'] as List?) ?? const [];
    if (items.isNotEmpty) await p.setBool('prem_has', true);
    return j;
  }

  static Future<bool> hasApplied() async {
    final p = await SharedPreferences.getInstance();
    return p.getBool('prem_has') ?? false;
  }

  /// আবেদন অনুমোদিত/বাতিল হলে ফোনে নোটিফিকেশন (অ্যাপ বন্ধ থাকলেও ব্যাকগ্রাউন্ডে চলে)
  static Future<void> pollAndShow() async {
    try {
      final p = await SharedPreferences.getInstance();
      if (!(p.getBool('prem_has') ?? false)) return;
      final j = await status();
      final items = (j['items'] as List?) ?? const [];
      Map<String, dynamic> seen = {};
      try {
        seen = Map<String, dynamic>.from(jsonDecode(p.getString('prem_seen') ?? '{}') as Map);
      } catch (_) {}
      final first = !p.containsKey('prem_seen');
      for (final it in items) {
        final m = Map<String, dynamic>.from(it as Map);
        final id = '${m['id']}';
        final st = '${m['status']}';
        final old = seen[id];
        if (!first && old != null && old != st && (st == 'approved' || st == 'rejected')) {
          final ok = st == 'approved';
          await SysNotify.show(
            id: int.tryParse(id) ?? 1,
            video: false,
            kind: 'premium',
            title: ok ? 'প্রিমিয়াম প্রতিনিধি আবেদন অনুমোদিত হয়েছে' : 'প্রিমিয়াম প্রতিনিধি আবেদন বাতিল হয়েছে',
            body: ok ? 'এখন প্রতিনিধি হিসেবে লগইন করে নিউজ পাঠান।' : 'কারণ দেখতে অ্যাপে চাপুন।',
            image: '',
            payload: jsonEncode({'t': 'premium'}),
          );
        }
        seen[id] = st;
      }
      await p.setString('prem_seen', jsonEncode(seen));
    } catch (_) {}
  }
}
