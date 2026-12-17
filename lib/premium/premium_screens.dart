import 'dart:math';
import 'package:android_intent_plus/android_intent.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:share_plus/share_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../config.dart';
import '../rep/rep_api.dart';
import '../rewards/reward_screens.dart';
import '../util.dart';
import 'premium_api.dart';

const Color _bkash = Color(0xFFE2136E);
const Color _navy = Color(0xFF0B1F5C);

/// ১২৩৪৫ -> ১২,৩৪৫ (বাংলা অঙ্ক)
String taka(num n) {
  final s = n.round().toString();
  final b = StringBuffer();
  for (var i = 0; i < s.length; i++) {
    if (i > 0 && (s.length - i) % 3 == 0) b.write(',');
    b.write(s[i]);
  }
  return '৳ ${bn(b.toString())}';
}

String _dateBn(String? s) {
  if (s == null || s.isEmpty) return '';
  final d = DateTime.tryParse(s.replaceFirst(' ', 'T'));
  if (d == null) return bn(s);
  const m = ['জানুয়ারি', 'ফেব্রুয়ারি', 'মার্চ', 'এপ্রিল', 'মে', 'জুন', 'জুলাই', 'আগস্ট', 'সেপ্টেম্বর', 'অক্টোবর', 'নভেম্বর', 'ডিসেম্বর'];
  return '${bn(d.day)} ${m[d.month - 1]} ${bn(d.year)}';
}

List<Map<String, dynamic>> _plans(Map<String, dynamic>? cfg) {
  final l = (cfg?['plans'] as List?) ?? const [];
  return l.map((e) => Map<String, dynamic>.from(e as Map)).toList();
}

// =====================================================================  র‍্যান্ডম পপআপ
class PremiumPromo {
  static bool _shownThisRun = false;

  /// অ্যাপ খুললে মাঝেমধ্যে (র‍্যান্ডমভাবে) "প্রিমিয়াম প্রতিনিধি হোন" বার্তা দেখায়।
  /// দিনে সর্বোচ্চ ২ বার, দুইবারের মাঝে কমপক্ষে ৬ ঘণ্টা; "আর দেখতে চাই না" দিলে ৭ দিন বন্ধ।
  static Future<void> maybeShow(BuildContext context) async {
    try {
      if (_shownThisRun || RepApi.loggedIn.value) return;
      final p = await SharedPreferences.getInstance();
      if (p.getBool('prem_has') ?? false) return; // আগেই আবেদন করেছে — বিরক্ত করা হবে না
      final now = DateTime.now();
      final ms = now.millisecondsSinceEpoch;
      if (ms < (p.getInt('prem_snooze') ?? 0)) return;
      if (ms - (p.getInt('prem_last') ?? 0) < 6 * 3600 * 1000) return;
      final day = '${now.year}-${now.month}-${now.day}';
      var cnt = p.getString('prem_day') == day ? (p.getInt('prem_cnt') ?? 0) : 0;
      if (cnt >= 2) return;
      if (Random().nextDouble() > 0.45) return; // র‍্যান্ডম: প্রতি খোলায় প্রায় ৪৫%
      final cfg = await PremiumApi.config();
      if (cfg == null || cfg['enabled'] != true) return;
      if (!context.mounted) return;
      final route = ModalRoute.of(context);
      if (route != null && !route.isCurrent) return; // অন্য পপআপ খোলা থাকলে নয়
      _shownThisRun = true;
      await p.setInt('prem_last', ms);
      await p.setString('prem_day', day);
      await p.setInt('prem_cnt', cnt + 1);
      if (!context.mounted) return;
      final r = await showModalBottomSheet<String>(
        context: context,
        isScrollControlled: true,
        backgroundColor: Colors.transparent,
        builder: (_) => _PromoSheet(cfg: cfg),
      );
      if (r == 'apply' && context.mounted) {
        Navigator.of(context).push(MaterialPageRoute(builder: (_) => const PremiumApplyScreen()));
      } else if (r == 'never') {
        await p.setInt('prem_snooze', ms + 7 * 24 * 3600 * 1000);
      }
    } catch (_) {}
  }
}

class _PromoSheet extends StatelessWidget {
  final Map<String, dynamic> cfg;
  const _PromoSheet({required this.cfg});

  @override
  Widget build(BuildContext context) {
    final plans = _plans(cfg);
    Widget feat(String t) => Padding(
          padding: const EdgeInsets.symmetric(vertical: 4),
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Icon(Icons.check_circle_rounded, color: Color(0xFF2E7D32), size: 22),
            const SizedBox(width: 10),
            Expanded(child: Text(t, style: const TextStyle(fontSize: 15, height: 1.35))),
          ]),
        );
    return Container(
      decoration: const BoxDecoration(color: Colors.white, borderRadius: BorderRadius.vertical(top: Radius.circular(28))),
      child: SafeArea(
        top: false,
        child: SingleChildScrollView(
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Container(
              width: double.infinity,
              padding: const EdgeInsets.fromLTRB(20, 26, 20, 20),
              decoration: const BoxDecoration(
                gradient: LinearGradient(colors: [_navy, Color(0xFF1B3FA8)], begin: Alignment.topLeft, end: Alignment.bottomRight),
                borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
              ),
              child: Column(children: [
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(color: Colors.white.withAlpha(30), shape: BoxShape.circle),
                  child: const Icon(Icons.workspace_premium_rounded, color: Color(0xFFFFC83D), size: 46),
                ),
                const SizedBox(height: 12),
                const Text('প্রিমিয়াম প্রতিনিধি হোন', style: TextStyle(color: Colors.white, fontSize: 24, fontWeight: FontWeight.w800)),
                const SizedBox(height: 6),
                const Text('জাতীয় দৈনিক আমার সকাল ২৪-এর অফিসিয়াল প্রতিনিধি হয়ে সরাসরি অ্যাপ থেকে নিউজ পাঠান ও প্রকাশ করুন।',
                    textAlign: TextAlign.center, style: TextStyle(color: Colors.white70, height: 1.45)),
              ]),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 4),
              child: Column(children: [
                feat('নিয়মিত নিউজ পাঠান (ফ্রি প্ল্যানে ২ দিনে ১টি)'),
                feat('প্রকাশিত নিউজে আপনার নাম ও পদবি'),
                feat('প্রতিটি প্রকাশিত নিউজে রিওয়ার্ড কয়েন'),
                feat('অ্যাপ ও লগইন সবসময় ফ্রি; পেমেন্টের পর ইনভয়েস'),
                const SizedBox(height: 12),
                Row(children: [
                  for (final pl in plans)
                    Expanded(
                      child: Container(
                        margin: EdgeInsets.only(right: pl == plans.last ? 0 : 10),
                        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
                        decoration: BoxDecoration(color: const Color(0xFFF1F4FD), borderRadius: BorderRadius.circular(16), border: Border.all(color: const Color(0xFFD5DCF2))),
                        child: Column(children: [
                          Text(taka(pl['fee'] as num), style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w900, color: _navy)),
                          const SizedBox(height: 2),
                          Text(pl['id'] == 'monthly' ? 'প্রতি মাসে' : 'এককালীন', style: const TextStyle(fontWeight: FontWeight.w700)),
                        ]),
                      ),
                    ),
                ]),
              ]),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 14, 20, 6),
              child: SizedBox(
                width: double.infinity,
                height: 52,
                child: FilledButton(
                  style: FilledButton.styleFrom(backgroundColor: const Color(0xFFD32F2F), shape: const StadiumBorder()),
                  onPressed: () => Navigator.of(context).pop('apply'),
                  child: const Text('আবেদন করুন', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
                ),
              ),
            ),
            Row(mainAxisAlignment: MainAxisAlignment.center, children: [
              TextButton(onPressed: () => Navigator.of(context).pop('later'), child: const Text('পরে দেখব')),
              TextButton(onPressed: () => Navigator.of(context).pop('never'), child: Text('আর দেখতে চাই না', style: TextStyle(color: Colors.grey.shade600))),
            ]),
          ]),
        ),
      ),
    );
  }
}

// =====================================================================  আবেদন
class PremiumApplyScreen extends StatefulWidget {
  /// নবায়নের সময় আগের ডাটাবেজ নাম্বার ও প্ল্যান আগেই বসে থাকে
  final String code;
  final String presetPlan;
  /// বকেয়া পরিশোধ মোড: অ্যাডমিন যে টাকা বাকি বসিয়েছে (০ হলে সাধারণ আবেদন)
  final int dueAmount;
  final String dueNote;
  const PremiumApplyScreen({super.key, this.code = '', this.presetPlan = '', this.dueAmount = 0, this.dueNote = ''});

  @override
  State<PremiumApplyScreen> createState() => _PremiumApplyScreenState();
}

class _PremiumApplyScreenState extends State<PremiumApplyScreen> {
  final _code = TextEditingController();
  final _name = TextEditingController();
  final _phone = TextEditingController();
  Map<String, dynamic>? _cfg;
  Map<String, dynamic>? _rep; // যাচাই করা প্রতিনিধি
  Map<String, dynamic>? _member;
  bool _loading = true, _checking = false;
  String _plan = 'lifetime';
  String? _err;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final p = await SharedPreferences.getInstance();
    _name.text = p.getString('prem_f_name') ?? '';
    _phone.text = p.getString('prem_f_phone') ?? '';
    var code = widget.code;
    if (code.isEmpty) code = '${RepApi.rep.value?['code'] ?? p.getString('prem_f_code') ?? ''}';
    _code.text = code;
    final c = await PremiumApi.config(force: true);
    if (!mounted) return;
    setState(() {
      _cfg = c;
      _loading = false;
      if (widget.presetPlan.isNotEmpty) _plan = widget.presetPlan;
    });
    if (code.isNotEmpty) _verify();
  }

  bool _validPhone(String s) => RegExp(r'^01[3-9][0-9]{8}$').hasMatch(s);

  Future<void> _verify() async {
    final c = _code.text.trim();
    if (c.isEmpty) {
      setState(() => _err = 'আপনার প্রতিনিধি ডাটাবেজ নাম্বার লিখুন (যেমন AS24-39)।');
      return;
    }
    setState(() {
      _checking = true;
      _err = null;
    });
    try {
      final j = await PremiumApi.lookup(c);
      final rep = Map<String, dynamic>.from(j['rep'] as Map);
      if (!mounted) return;
      setState(() {
        _rep = rep;
        _member = j['member'] is Map ? Map<String, dynamic>.from(j['member'] as Map) : null;
        if (_name.text.trim().isEmpty) _name.text = '${rep['name'] ?? ''}';
        if (widget.dueAmount <= 0 && _member != null && _member!['lifetime'] == true) _err = 'আপনি আগেই স্থায়ী প্রিমিয়াম সদস্য — আর বিল দেওয়ার দরকার নেই।';
      });
    } on PremiumError catch (e) {
      if (mounted) {
        setState(() {
          _rep = null;
          _member = null;
          _err = e.message;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _err = 'ইন্টারনেট সংযোগ দেখে আবার চেষ্টা করুন।');
    } finally {
      if (mounted) setState(() => _checking = false);
    }
  }

  Future<void> _next() async {
    if (!AppConfig.premiumPayInApp) {
      // Play Store বিল্ড: অ্যাপের ভেতরে পেমেন্ট নেই, ওয়েবসাইটে/অফিসে সদস্যপদ নিতে হয়
      openLink('https://amarsokal24.com/');
      return;
    }
    final name = _name.text.trim();
    final phone = _phone.text.trim();
    String? e;
    if (_rep == null) {
      e = 'আগে ডাটাবেজ নাম্বার যাচাই করুন।';
    } else if (widget.dueAmount <= 0 && _member != null && _member!['lifetime'] == true) {
      e = 'আপনি আগেই স্থায়ী প্রিমিয়াম সদস্য।';
    } else if (name.length < 3) {
      e = 'আপনার পুরো নাম লিখুন।';
    } else if (!_validPhone(phone)) {
      e = 'সঠিক মোবাইল নম্বর দিন (যেমন 01XXXXXXXXX)।';
    }
    if (e != null) {
      setState(() => _err = e);
      return;
    }
    setState(() => _err = null);
    final p = await SharedPreferences.getInstance();
    await p.setString('prem_f_name', name);
    await p.setString('prem_f_phone', phone);
    await p.setString('prem_f_code', '${_rep!['code']}');
    final Map<String, dynamic> plan = widget.dueAmount > 0 ? {'id': 'due', 'fee': widget.dueAmount} : _plans(_cfg).firstWhere((x) => x['id'] == _plan, orElse: () => {});
    if (plan.isEmpty || !mounted) return;
    final res = await showModalBottomSheet<Map<String, dynamic>>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => BkashPaySheet(cfg: _cfg!, plan: plan, name: name, phone: phone, code: '${_rep!['code']}'),
    );
    if (res != null && mounted) {
      Navigator.of(context).pushReplacement(MaterialPageRoute(builder: (_) => PremiumStatusScreen(openInvoice: res)));
    }
  }

  Widget _planCard(Map<String, dynamic> pl) {
    final on = _plan == pl['id'];
    final monthly = pl['id'] == 'monthly';
    return GestureDetector(
      onTap: () => setState(() => _plan = '${pl['id']}'),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: on ? const Color(0xFFFFF1F1) : Colors.white,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: on ? const Color(0xFFD32F2F) : const Color(0xFFDDE1EE), width: on ? 2.5 : 1.5),
        ),
        child: Row(children: [
          Icon(on ? Icons.radio_button_checked : Icons.radio_button_off, color: on ? const Color(0xFFD32F2F) : Colors.grey),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(monthly ? 'মাসিক প্ল্যান' : 'এককালীন প্ল্যান', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
              const SizedBox(height: 3),
              Text('${pl['note'] ?? ''}', style: TextStyle(color: Colors.grey.shade700, height: 1.35, fontSize: 13.5)),
            ]),
          ),
          const SizedBox(width: 8),
          Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
            Text(taka(pl['fee'] as num), style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w900, color: _navy)),
            Text(monthly ? 'প্রতি মাসে' : 'একবারই', style: TextStyle(color: Colors.grey.shade700, fontSize: 12.5)),
          ]),
        ]),
      ),
    );
  }

  Widget _repCard() {
    final r = _rep!;
    final photo = '${r['photo'] ?? ''}';
    final pr = r['premium'] is Map ? Map<String, dynamic>.from(r['premium'] as Map) : const <String, dynamic>{};
    String stateTxt = 'ফ্রি প্ল্যান';
    Color c = Colors.grey.shade700;
    if (pr['state'] == 'premium') {
      stateTxt = pr['plan'] == 'lifetime' ? 'স্থায়ী প্রিমিয়াম' : 'মাসিক প্রিমিয়াম (চালু)';
      c = const Color(0xFF2E7D32);
    } else if (pr['state'] == 'lapsed') {
      stateTxt = 'মাসিক বিল বকেয়া';
      c = const Color(0xFFC62828);
    }
    return Container(
      margin: const EdgeInsets.only(top: 12),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(color: const Color(0xFFF1F8F2), borderRadius: BorderRadius.circular(16), border: Border.all(color: const Color(0xFFBFE0C4))),
      child: Row(children: [
        CircleAvatar(radius: 30, backgroundColor: const Color(0xFFDDE3F3), backgroundImage: photo.startsWith('http') ? NetworkImage(photo) : null, child: photo.startsWith('http') ? null : const Icon(Icons.person)),
        const SizedBox(width: 12),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('${r['name'] ?? ''}', style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
            if ('${r['designation'] ?? ''}'.isNotEmpty) Text('${r['designation']}', style: TextStyle(color: Colors.grey.shade700)),
            const SizedBox(height: 2),
            Text('${r['code']} • $stateTxt', style: TextStyle(color: c, fontWeight: FontWeight.w800, fontSize: 13.5)),
          ]),
        ),
        const Icon(Icons.verified_rounded, color: Color(0xFF2E7D32)),
      ]),
    );
  }

  @override
  Widget build(BuildContext context) {
    final plans = _plans(_cfg);
    final free = _cfg?['free'] is Map ? Map<String, dynamic>.from(_cfg!['free'] as Map) : const <String, dynamic>{};
    final reg = '${_cfg?['register_url'] ?? ''}';
    return Scaffold(
      appBar: AppBar(title: const Text('প্রিমিয়াম প্রতিনিধি')),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : (_cfg == null || _cfg!['enabled'] != true || plans.isEmpty)
              ? const Center(
                  child: Padding(
                    padding: EdgeInsets.all(28),
                    child: Text('এই মুহূর্তে আবেদন নেওয়া হচ্ছে না, অথবা ইন্টারনেট সংযোগ নেই। একটু পরে আবার চেষ্টা করুন।', textAlign: TextAlign.center, style: TextStyle(fontSize: 16, height: 1.5)),
                  ),
                )
              : ListView(padding: const EdgeInsets.all(16), children: [
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(gradient: const LinearGradient(colors: [_navy, Color(0xFF1B3FA8)]), borderRadius: BorderRadius.circular(20)),
                    child: Row(children: [
                      const Icon(Icons.workspace_premium_rounded, color: Color(0xFFFFC83D), size: 40),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          free['limit'] == true
                              ? 'ফ্রি প্ল্যানে ${bn(free['days'] ?? 2)} দিনে ${bn(free['per'] ?? 1)}টি নিউজ পাঠানো যায়। প্রিমিয়াম হলে নিয়মিত নিউজ পাঠান। অ্যাপ ও লগইন সবার জন্য সবসময় ফ্রি।'
                              : 'প্রিমিয়াম প্রতিনিধি হয়ে নিয়মিত নিউজ পাঠান। অ্যাপ ও লগইন সবার জন্য সবসময় ফ্রি।',
                          style: const TextStyle(color: Colors.white, height: 1.45),
                        ),
                      ),
                    ]),
                  ),
                  const SizedBox(height: 18),
                  const Text('১. আপনার প্রতিনিধি ডাটাবেজ নাম্বার', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
                  const SizedBox(height: 10),
                  Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Expanded(
                      child: TextField(
                        controller: _code,
                        textCapitalization: TextCapitalization.characters,
                        onChanged: (_) => setState(() => _rep = null),
                        decoration: const InputDecoration(labelText: 'ডাটাবেজ নাম্বার (যেমন AS24-39)', prefixIcon: Icon(Icons.badge_outlined), border: OutlineInputBorder()),
                      ),
                    ),
                    const SizedBox(width: 8),
                    SizedBox(
                      height: 56,
                      child: FilledButton(onPressed: _checking ? null : _verify, child: _checking ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2.4, color: Colors.white)) : const Text('যাচাই')),
                    ),
                  ]),
                  if (_rep != null) _repCard(),
                  if (_rep == null && reg.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.only(top: 8),
                      child: TextButton.icon(
                        onPressed: () => openLink(reg),
                        icon: const Icon(Icons.how_to_reg_outlined),
                        label: const Text('নাম্বার নেই? আগে প্রতিনিধি ডাটাবেজে নাম লেখান'),
                      ),
                    ),
                  const SizedBox(height: 14),
                  if (widget.dueAmount > 0) ...[
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(color: const Color(0xFFFFEDED), borderRadius: BorderRadius.circular(16), border: Border.all(color: const Color(0xFFE57373))),
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        const Text('বকেয়া পরিশোধ', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: Color(0xFFC62828))),
                        const SizedBox(height: 4),
                        Text(taka(widget.dueAmount), style: const TextStyle(fontSize: 32, fontWeight: FontWeight.w900, color: _navy)),
                        if (widget.dueNote.isNotEmpty) Text(widget.dueNote, style: const TextStyle(height: 1.4)),
                        const SizedBox(height: 4),
                        Text('পরিশোধ ও অনুমোদনের পর আবার নিউজ পাঠাতে পারবেন।', style: TextStyle(color: Colors.grey.shade700)),
                      ]),
                    ),
                  ] else ...[
                    const Text('২. প্ল্যান বেছে নিন', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
                    const SizedBox(height: 10),
                    for (final pl in plans) _planCard(pl),
                  ],
                  const SizedBox(height: 6),
                  const Text('৩. আপনার তথ্য', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
                  const SizedBox(height: 10),
                  TextField(controller: _name, textCapitalization: TextCapitalization.words, decoration: const InputDecoration(labelText: 'আপনার পুরো নাম', prefixIcon: Icon(Icons.person_outline), border: OutlineInputBorder())),
                  const SizedBox(height: 12),
                  TextField(controller: _phone, keyboardType: TextInputType.phone, maxLength: 11, decoration: const InputDecoration(labelText: 'মোবাইল নম্বর', counterText: '', prefixIcon: Icon(Icons.phone_outlined), border: OutlineInputBorder())),
                  if (_err != null) ...[
                    const SizedBox(height: 10),
                    Text(_err!, style: const TextStyle(color: Colors.red, fontWeight: FontWeight.w600)),
                  ],
                  const SizedBox(height: 18),
                  SizedBox(
                    height: 54,
                    child: FilledButton.icon(
                      style: FilledButton.styleFrom(backgroundColor: _bkash, shape: const StadiumBorder()),
                      onPressed: _next,
                      icon: const Icon(Icons.payments_rounded),
                      label: Text(AppConfig.premiumPayInApp ? 'বিকাশে পেমেন্ট করুন' : 'সদস্যপদ নিতে ওয়েবসাইটে যান', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
                    ),
                  ),
                  const SizedBox(height: 10),
                  TextButton(
                    onPressed: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const PremiumStatusScreen())),
                    child: const Text('আগে আবেদন করেছেন? অবস্থা ও ইনভয়েস দেখুন'),
                  ),
                ]),
    );
  }
}

// =====================================================================  বিকাশ পেমেন্ট পপআপ
class BkashPaySheet extends StatefulWidget {
  final Map<String, dynamic> cfg, plan;
  final String name, phone, code;
  const BkashPaySheet({super.key, required this.cfg, required this.plan, required this.name, required this.phone, required this.code});

  @override
  State<BkashPaySheet> createState() => _BkashPaySheetState();
}

class _BkashPaySheetState extends State<BkashPaySheet> {
  late final TextEditingController _sender = TextEditingController(text: widget.phone);
  final _trx = TextEditingController();
  bool _busy = false;
  String? _err;
  Map<String, dynamic>? _done;

  Map<String, dynamic> get _bk => Map<String, dynamic>.from((widget.cfg['bkash'] as Map?) ?? const {});
  String get _number => '${_bk['number'] ?? ''}';

  Future<void> _openBkash() async {
    try {
      await const AndroidIntent(action: 'android.intent.action.MAIN', category: 'android.intent.category.LAUNCHER', package: 'com.bKash.customerapp').launch();
    } catch (_) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('বিকাশ অ্যাপ খুলে এই নম্বরে পেমেন্ট করুন।')));
    }
  }

  Future<void> _submit() async {
    final sender = _sender.text.trim();
    final trx = _trx.text.trim().toUpperCase();
    if (!RegExp(r'^01[3-9][0-9]{8}$').hasMatch(sender)) {
      setState(() => _err = 'যে বিকাশ নম্বর থেকে টাকা পাঠিয়েছেন সেটি সঠিকভাবে দিন।');
      return;
    }
    if (!RegExp(r'^[A-Z0-9]{8,14}$').hasMatch(trx)) {
      setState(() => _err = 'ট্রানজেকশন আইডি (TrxID) সঠিকভাবে লিখুন। বিকাশের মেসেজে এটি থাকে।');
      return;
    }
    setState(() {
      _busy = true;
      _err = null;
    });
    try {
      final j = await PremiumApi.apply(
        plan: '${widget.plan['id']}',
        name: widget.name,
        phone: widget.phone.isNotEmpty ? widget.phone : sender,
        sender: sender,
        trx: trx,
        code: widget.code,
      );
      if (mounted) setState(() => _done = Map<String, dynamic>.from(j['item'] as Map));
    } on PremiumError catch (e) {
      if (mounted) setState(() => _err = e.message);
    } catch (_) {
      if (mounted) setState(() => _err = 'ইন্টারনেট সংযোগ দেখে আবার চেষ্টা করুন।');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Widget _step(int n, String t) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 3),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Container(
            width: 24,
            height: 24,
            alignment: Alignment.center,
            decoration: const BoxDecoration(color: _bkash, shape: BoxShape.circle),
            child: Text(bn(n), style: const TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.w800)),
          ),
          const SizedBox(width: 10),
          Expanded(child: Text(t, style: const TextStyle(height: 1.35))),
        ]),
      );

  @override
  Widget build(BuildContext context) {
    final fee = widget.plan['fee'] as num;
    final isMerchant = '${_bk['type'] ?? ''}'.toLowerCase().contains('merchant');
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
      child: Container(
        decoration: const BoxDecoration(color: Colors.white, borderRadius: BorderRadius.vertical(top: Radius.circular(28))),
        child: SafeArea(
          top: false,
          child: SingleChildScrollView(
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              Container(
                width: double.infinity,
                padding: const EdgeInsets.fromLTRB(20, 18, 12, 18),
                decoration: const BoxDecoration(color: _bkash, borderRadius: BorderRadius.vertical(top: Radius.circular(28))),
                child: Row(children: [
                  const Text('bKash', style: TextStyle(color: Colors.white, fontSize: 30, fontWeight: FontWeight.w900, fontStyle: FontStyle.italic)),
                  const SizedBox(width: 10),
                  const Text('পেমেন্ট', style: TextStyle(color: Colors.white70, fontSize: 18, fontWeight: FontWeight.w700)),
                  const Spacer(),
                  IconButton(onPressed: () => Navigator.of(context).pop(_done), icon: const Icon(Icons.close, color: Colors.white)),
                ]),
              ),
              if (_done != null) _successView() else _formView(fee, isMerchant),
            ]),
          ),
        ),
      ),
    );
  }

  Widget _formView(num fee, bool isMerchant) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 18),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Center(
          child: Column(children: [
            Text('${widget.plan['id'] == 'due' ? 'বকেয়া' : (widget.plan['id'] == 'monthly' ? 'মাসিক ফি' : 'এককালীন ফি')}', style: TextStyle(color: Colors.grey.shade700)),
            Text(taka(fee), style: const TextStyle(fontSize: 38, fontWeight: FontWeight.w900, color: _bkash)),
          ]),
        ),
        const SizedBox(height: 10),
        if (_number.isEmpty)
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(color: Colors.orange.withAlpha(30), borderRadius: BorderRadius.circular(12)),
            child: const Text('পেমেন্টের বিকাশ নম্বর এখনো সেট করা হয়নি। অফিসে যোগাযোগ করুন।'),
          )
        else
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(color: const Color(0xFFFFEEF6), borderRadius: BorderRadius.circular(16), border: Border.all(color: _bkash.withAlpha(90))),
            child: Row(children: [
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(isMerchant ? 'আমাদের বিকাশ মার্চেন্ট নম্বর' : 'আমাদের বিকাশ নম্বর (Send Money)', style: TextStyle(color: Colors.grey.shade800, fontSize: 13.5)),
                  const SizedBox(height: 2),
                  Text(bn(_number), style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w900, letterSpacing: 1)),
                ]),
              ),
              FilledButton.tonalIcon(
                onPressed: () async {
                  await Clipboard.setData(ClipboardData(text: _number));
                  if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('নম্বর কপি হয়েছে')));
                },
                icon: const Icon(Icons.copy_rounded, size: 18),
                label: const Text('কপি'),
              ),
            ]),
          ),
        const SizedBox(height: 12),
        _step(1, 'বিকাশ অ্যাপ খুলুন'),
        _step(2, isMerchant ? '"Payment" বেছে নিন' : '"Send Money" বেছে নিন'),
        _step(3, 'উপরের নম্বরে ঠিক ${taka(fee)} পাঠান'),
        _step(4, 'বিকাশের মেসেজে পাওয়া ট্রানজেকশন আইডি (TrxID) নিচে লিখুন'),
        const SizedBox(height: 8),
        OutlinedButton.icon(
          onPressed: _openBkash,
          style: OutlinedButton.styleFrom(foregroundColor: _bkash, side: const BorderSide(color: _bkash)),
          icon: const Icon(Icons.open_in_new_rounded, size: 18),
          label: const Text('বিকাশ অ্যাপ খুলুন'),
        ),
        const SizedBox(height: 14),
        TextField(controller: _sender, keyboardType: TextInputType.phone, maxLength: 11, decoration: const InputDecoration(labelText: 'যে বিকাশ নম্বর থেকে পাঠিয়েছেন', counterText: '', border: OutlineInputBorder())),
        const SizedBox(height: 12),
        TextField(controller: _trx, textCapitalization: TextCapitalization.characters, maxLength: 14, decoration: const InputDecoration(labelText: 'ট্রানজেকশন আইডি (TrxID)', hintText: 'যেমন: 9AB1CD2EFG', counterText: '', border: OutlineInputBorder())),
        if (_err != null) ...[
          const SizedBox(height: 8),
          Text(_err!, style: const TextStyle(color: Colors.red, fontWeight: FontWeight.w600)),
        ],
        const SizedBox(height: 14),
        SizedBox(
          width: double.infinity,
          height: 52,
          child: FilledButton(
            style: FilledButton.styleFrom(backgroundColor: _bkash, shape: const StadiumBorder()),
            onPressed: (_busy || _number.isEmpty) ? null : _submit,
            child: _busy ? const SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2.6, color: Colors.white)) : const Text('পেমেন্ট জমা দিন', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
          ),
        ),
        const SizedBox(height: 8),
        Text('ভুল বা ভুয়া TrxID দিলে আবেদন বাতিল হবে।', style: TextStyle(color: Colors.grey.shade600, fontSize: 12.5)),
      ]),
    );
  }

  Widget _successView() {
    final d = _done!;
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 22, 20, 22),
      child: Column(children: [
        Container(
          padding: const EdgeInsets.all(14),
          decoration: const BoxDecoration(color: Color(0xFFFFF3D6), shape: BoxShape.circle),
          child: const Icon(Icons.hourglass_top_rounded, size: 46, color: Color(0xFFB26A00)),
        ),
        const SizedBox(height: 12),
        const Text('পেমেন্ট জমা হয়েছে', style: TextStyle(fontSize: 24, fontWeight: FontWeight.w800)),
        const SizedBox(height: 6),
        const Text('অবস্থা: পেন্ডিং (যাচাই চলছে)', style: TextStyle(fontSize: 17, color: Color(0xFFB26A00), fontWeight: FontWeight.w800)),
        const SizedBox(height: 10),
        Text('ইনভয়েস নম্বর: ${bn(d['invoice_no'] ?? '')}', style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
        const SizedBox(height: 10),
        const Text('অফিস আপনার পেমেন্ট যাচাই করে অনুমোদন দিলে আপনি নোটিফিকেশন পাবেন এবং প্রতিনিধি হিসেবে নিউজ পাঠাতে পারবেন।', textAlign: TextAlign.center, style: TextStyle(height: 1.45)),
        const SizedBox(height: 16),
        SizedBox(
          width: double.infinity,
          height: 50,
          child: FilledButton(onPressed: () => Navigator.of(context).pop(_done), child: const Text('ইনভয়েস ও অবস্থা দেখুন', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800))),
        ),
      ]),
    );
  }
}

// =====================================================================  অবস্থা ও ইনভয়েসের তালিকা
class PremiumStatusScreen extends StatefulWidget {
  final Map<String, dynamic>? openInvoice;
  const PremiumStatusScreen({super.key, this.openInvoice});

  @override
  State<PremiumStatusScreen> createState() => _PremiumStatusScreenState();
}

class _PremiumStatusScreenState extends State<PremiumStatusScreen> {
  Map<String, dynamic>? _data;
  String? _err;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
    if (widget.openInvoice != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) Navigator.of(context).push(MaterialPageRoute(builder: (_) => PremiumInvoiceScreen(item: widget.openInvoice!)));
      });
    }
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _err = null;
    });
    try {
      final j = await PremiumApi.status();
      if (mounted) setState(() => _data = j);
    } on PremiumError catch (e) {
      if (mounted) setState(() => _err = e.message);
    } catch (_) {
      if (mounted) setState(() => _err = 'ইন্টারনেট সংযোগ দেখে আবার চেষ্টা করুন।');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Widget _chip(String st) {
    final m = {
      'pending': ('পেন্ডিং (যাচাই চলছে)', const Color(0xFFFFEBC8), const Color(0xFF9A5B00)),
      'approved': ('অনুমোদিত', const Color(0xFFDDF1DE), const Color(0xFF2E7D32)),
      'rejected': ('বাতিল', const Color(0xFFFFE0E0), const Color(0xFFC62828)),
    }[st] ?? ('অজানা', Colors.grey.shade200, Colors.black54);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
      decoration: BoxDecoration(color: m.$2, borderRadius: BorderRadius.circular(20)),
      child: Text(m.$1, style: TextStyle(color: m.$3, fontWeight: FontWeight.w800, fontSize: 13.5)),
    );
  }

  Widget _member(Map<String, dynamic> m) {
    final lifetime = m['lifetime'] == true;
    final active = m['active'] == true;
    final days = int.tryParse('${m['days_left'] ?? ''}');
    final needRenew = !lifetime && (!active || (days != null && days <= 7));
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: LinearGradient(colors: active ? [_navy, const Color(0xFF1B3FA8)] : [Colors.grey.shade700, Colors.grey.shade600]),
        borderRadius: BorderRadius.circular(22),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          const Icon(Icons.workspace_premium_rounded, color: Color(0xFFFFC83D), size: 34),
          const SizedBox(width: 10),
          Expanded(child: Text(active ? 'প্রিমিয়াম প্রতিনিধি' : 'সদস্যপদের মেয়াদ শেষ', style: const TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.w800))),
        ]),
        const SizedBox(height: 12),
        Text('ডাটাবেজ নাম্বার: ${bn(m['code'] ?? '')}', style: const TextStyle(color: Colors.white, fontSize: 17, fontWeight: FontWeight.w700)),
        const SizedBox(height: 4),
        Text(lifetime ? 'প্ল্যান: এককালীন (স্থায়ী)' : 'প্ল্যান: মাসিক • মেয়াদ: ${_dateBn('${m['expires'] ?? ''}')}', style: const TextStyle(color: Colors.white70)),
        if (!lifetime && active && days != null) Text('আর ${bn(days)} দিন বাকি', style: const TextStyle(color: Colors.white70)),
        const SizedBox(height: 14),
        Row(children: [
          if (active)
            Expanded(
              child: FilledButton(
                style: FilledButton.styleFrom(backgroundColor: Colors.white, foregroundColor: _navy),
                onPressed: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const RewardScreen())),
                child: const Text('প্রতিনিধি হিসেবে লগইন', style: TextStyle(fontWeight: FontWeight.w800)),
              ),
            ),
          if (active && needRenew) const SizedBox(width: 10),
          if (needRenew)
            Expanded(
              child: FilledButton(
                style: FilledButton.styleFrom(backgroundColor: const Color(0xFFD32F2F)),
                onPressed: () => Navigator.of(context)
                    .push(MaterialPageRoute(builder: (_) => PremiumApplyScreen(code: '${m['code']}', presetPlan: 'monthly')))
                    .then((_) => _load()),
                child: const Text('নবায়ন করুন', style: TextStyle(fontWeight: FontWeight.w800)),
              ),
            ),
        ]),
      ]),
    );
  }

  @override
  Widget build(BuildContext context) {
    final items = ((_data?['items'] as List?) ?? const []).map((e) => Map<String, dynamic>.from(e as Map)).toList();
    final mem = _data?['member'] == null ? null : Map<String, dynamic>.from(_data!['member'] as Map);
    return Scaffold(
      appBar: AppBar(title: const Text('আমার প্রিমিয়াম আবেদন')),
      body: RefreshIndicator(
        onRefresh: _load,
        child: _loading && _data == null
            ? const Center(child: CircularProgressIndicator())
            : ListView(padding: const EdgeInsets.all(16), children: [
                if (_err != null)
                  Padding(padding: const EdgeInsets.all(12), child: Text(_err!, style: const TextStyle(color: Colors.red, fontWeight: FontWeight.w600))),
                if (mem != null) _member(mem),
                if (items.isEmpty && _err == null)
                  Column(children: [
                    const SizedBox(height: 40),
                    const Icon(Icons.workspace_premium_outlined, size: 70, color: Colors.grey),
                    const SizedBox(height: 10),
                    const Text('এখনো কোনো আবেদন নেই', style: TextStyle(fontSize: 17)),
                    const SizedBox(height: 14),
                    FilledButton(onPressed: () => Navigator.of(context).pushReplacement(MaterialPageRoute(builder: (_) => const PremiumApplyScreen())), child: const Text('আবেদন করুন')),
                  ]),
                for (final it in items)
                  Card(
                    margin: const EdgeInsets.only(bottom: 12),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
                    child: Padding(
                      padding: const EdgeInsets.all(14),
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Row(children: [
                          Expanded(child: Text('${it['plan_title'] ?? ''}', style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800))),
                          _chip('${it['status']}'),
                        ]),
                        const SizedBox(height: 6),
                        Text('${taka(int.tryParse('${it['amount']}') ?? 0)} • ইনভয়েস ${bn(it['invoice_no'] ?? '')}', style: const TextStyle(fontWeight: FontWeight.w600)),
                        Text('জমা: ${_dateBn('${it['created']}')}', style: TextStyle(color: Colors.grey.shade700)),
                        if ('${it['status']}' == 'rejected' && '${it['reject_reason'] ?? ''}'.isNotEmpty)
                          Padding(padding: const EdgeInsets.only(top: 6), child: Text('কারণ: ${it['reject_reason']}', style: const TextStyle(color: Color(0xFFC62828), fontWeight: FontWeight.w600))),
                        if ('${it['code'] ?? ''}'.isNotEmpty)
                          Padding(padding: const EdgeInsets.only(top: 6), child: Text('ডাটাবেজ নাম্বার: ${bn(it['code'])}', style: const TextStyle(fontWeight: FontWeight.w800))),
                        const SizedBox(height: 8),
                        Align(
                          alignment: Alignment.centerRight,
                          child: OutlinedButton.icon(
                            onPressed: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => PremiumInvoiceScreen(item: it))),
                            icon: const Icon(Icons.receipt_long_rounded, size: 18),
                            label: const Text('ইনভয়েস দেখুন'),
                          ),
                        ),
                      ]),
                    ),
                  ),
              ]),
      ),
    );
  }
}

// =====================================================================  ইনভয়েস
class PremiumInvoiceScreen extends StatelessWidget {
  final Map<String, dynamic> item;
  const PremiumInvoiceScreen({super.key, required this.item});

  Widget _row(String k, String v) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 7),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          SizedBox(width: 128, child: Text(k, style: TextStyle(color: Colors.grey.shade700))),
          Expanded(child: Text(v, style: const TextStyle(fontWeight: FontWeight.w700))),
        ]),
      );

  @override
  Widget build(BuildContext context) {
    final st = '${item['status']}';
    final paid = st == 'approved';
    final rejected = st == 'rejected';
    final stamp = paid ? 'পরিশোধিত' : (rejected ? 'বাতিল' : 'যাচাই চলছে');
    final col = paid ? const Color(0xFF2E7D32) : (rejected ? const Color(0xFFC62828) : const Color(0xFFB26A00));
    final url = '${item['invoice_url'] ?? ''}';
    final amount = int.tryParse('${item['amount']}') ?? 0;
    final text = 'ইনভয়েস ${item['invoice_no']}\n${AppConfig.newspaperName}\nপ্ল্যান: ${item['plan_title']}\nপরিমাণ: ${taka(amount)}\nঅবস্থা: $stamp\n$url';
    return Scaffold(
      appBar: AppBar(title: const Text('ইনভয়েস')),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(20), border: Border.all(color: const Color(0xFFDDE1EE)), boxShadow: [BoxShadow(color: Colors.black.withAlpha(18), blurRadius: 14, offset: const Offset(0, 6))]),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              ClipOval(child: Image.asset('assets/logo.png', width: 54, height: 54)),
              const SizedBox(width: 12),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: const [
                  Text(AppConfig.newspaperName, style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15.5, height: 1.3)),
                  Text(AppConfig.companyLine, style: TextStyle(fontSize: 12.5, color: Colors.black54)),
                ]),
              ),
            ]),
            const Divider(height: 28),
            Row(children: [
              const Text('ইনভয়েস', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w900)),
              const Spacer(),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                decoration: BoxDecoration(border: Border.all(color: col, width: 2.5), borderRadius: BorderRadius.circular(10)),
                child: Text(stamp, style: TextStyle(color: col, fontWeight: FontWeight.w900, fontSize: 16)),
              ),
            ]),
            const SizedBox(height: 10),
            _row('ইনভয়েস নম্বর', bn(item['invoice_no'] ?? '')),
            _row('তারিখ', _dateBn('${item['created']}')),
            _row('নাম', '${item['name'] ?? ''}'),
            _row('মোবাইল', bn(item['phone'] ?? '')),
            const Divider(height: 24),
            _row('বিবরণ', 'প্রিমিয়াম প্রতিনিধি — ${item['plan_title'] ?? ''}'),
            _row('পেমেন্ট মাধ্যম', 'বিকাশ'),
            _row('বিকাশ নম্বর', bn(item['sender'] ?? '')),
            _row('TrxID', '${item['trx'] ?? ''}'),
            if ('${item['code'] ?? ''}'.isNotEmpty) _row('ডাটাবেজ নাম্বার', bn(item['code'])),
            const Divider(height: 24),
            Row(children: [
              const Text('মোট', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
              const Spacer(),
              Text(taka(amount), style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w900, color: _navy)),
            ]),
            if (!paid && !rejected)
              const Padding(padding: EdgeInsets.only(top: 12), child: Text('পেমেন্ট যাচাই শেষ হলে অবস্থা "পরিশোধিত" হবে এবং ইনভয়েসটি চূড়ান্ত হবে।', style: TextStyle(color: Colors.black54, height: 1.4))),
            if (rejected && '${item['reject_reason'] ?? ''}'.isNotEmpty)
              Padding(padding: const EdgeInsets.only(top: 12), child: Text('বাতিলের কারণ: ${item['reject_reason']}', style: const TextStyle(color: Color(0xFFC62828), fontWeight: FontWeight.w700))),
          ]),
        ),
        const SizedBox(height: 16),
        if (url.isNotEmpty)
          FilledButton.icon(onPressed: () => openLink(url), icon: const Icon(Icons.print_rounded), label: const Text('ওয়েবে খুলুন (প্রিন্ট / PDF)')),
        const SizedBox(height: 10),
        OutlinedButton.icon(onPressed: () => Share.share(text), icon: const Icon(Icons.share_rounded), label: const Text('ইনভয়েস শেয়ার করুন')),
      ]),
    );
  }
}


// =====================================================================  নিউজ পাঠানো বন্ধ থাকলে "নতুন নিউজ পাঠান"-এ চাপলে এই বক্স আসে
/// লিমিট শেষ / বকেয়া / মাসিক বিল বকেয়া — কারণ লেখা থাকে, আর প্ল্যানের বাটনে চাপলেই সরাসরি বিকাশের পেমেন্ট বক্স খোলে।
Future<void> showNewsBlockedSheet(BuildContext context, Map<String, dynamic> rep) async {
  final pr = rep['premium'] is Map ? Map<String, dynamic>.from(rep['premium'] as Map) : <String, dynamic>{};
  final due = pr['due'] is Map ? Map<String, dynamic>.from(pr['due'] as Map) : null;
  final state = '${pr['state'] ?? ''}';
  final nav = Navigator.of(context);
  final cfg = await PremiumApi.config();
  if (cfg == null) {
    if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('ইন্টারনেট সংযোগ দেখে আবার চেষ্টা করুন।')));
    return;
  }
  if (!context.mounted) return;
  final plans = _plans(cfg);

  late final String title, text;
  late final Color c;
  late final IconData ic;
  String amount = '';
  final opts = <Map<String, dynamic>>[]; // {label, plan}

  if (due != null && due['blocks'] == true) {
    final amt = int.tryParse('${due['amount']}') ?? 0;
    final dueNote = '${due['note'] ?? ''}';
    c = const Color(0xFFC62828);
    ic = Icons.payments_rounded;
    title = 'বকেয়া পরিশোধ করুন';
    amount = taka(amt);
    text = '${dueNote.isNotEmpty ? '$dueNote\n' : ''}পরিশোধ ও অনুমোদনের পর আবার নিউজ পাঠাতে পারবেন। অ্যাপের বাকি সব আগের মতোই চলবে।';
    opts.add({'label': 'বিকাশে ${taka(amt)} পরিশোধ করুন', 'plan': {'id': 'due', 'fee': amt}});
  } else if (state == 'lapsed') {
    c = const Color(0xFFC62828);
    ic = Icons.event_busy_rounded;
    title = 'মাসিক বিল বকেয়া';
    text = 'আপনার মাসিক সদস্যপদের মেয়াদ শেষ হয়েছে (${bn(pr['expires'] ?? '')})। বিল না দেওয়া পর্যন্ত নিউজ পাঠানো বন্ধ; অ্যাপ ও লগইন আগের মতোই চলবে। বিল দিলে অনুমোদনের পর আবার নিউজ পাঠাতে পারবেন।';
    for (final pl in plans) {
      if (pl['id'] == 'monthly') opts.add({'label': 'মাসিক বিল ${taka(pl['fee'] as num)} দিন', 'plan': pl});
    }
  } else {
    c = const Color(0xFF1B3FA8);
    ic = Icons.workspace_premium_rounded;
    final next = '${pr['next_at'] ?? ''}';
    title = 'আপনার লিমিট শেষ';
    text = 'আপনি প্রিমিয়াম প্রতিনিধি নন, তাই ফ্রি লিমিট (${bn(pr['free_days'] ?? 2)} দিনে ${bn(pr['free_per'] ?? 1)}টি নিউজ) শেষ হয়েছে।${next.isNotEmpty ? ' পরের নিউজ পাঠাতে পারবেন ${bn(next.length >= 16 ? next.substring(0, 16) : next)} থেকে।' : ''}\n\nএখনই নিউজ পাঠাতে চাইলে প্রিমিয়াম প্রতিনিধি হোন:';
    for (final pl in plans) {
      final monthly = pl['id'] == 'monthly';
      opts.add({'label': '${taka(pl['fee'] as num)} — ${monthly ? 'মাসিক' : 'এককালীন (আর কখনো বিল নেই)'}', 'plan': pl});
    }
  }

  final chosen = await showModalBottomSheet<Map<String, dynamic>>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (ctx) => Container(
      decoration: const BoxDecoration(color: Colors.white, borderRadius: BorderRadius.vertical(top: Radius.circular(30))),
      child: SafeArea(
        top: false,
        child: SingleChildScrollView(
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Container(
              width: double.infinity,
              padding: const EdgeInsets.fromLTRB(22, 26, 22, 22),
              decoration: BoxDecoration(
                gradient: LinearGradient(colors: [c, Color.lerp(c, Colors.black, 0.25)!], begin: Alignment.topLeft, end: Alignment.bottomRight),
                borderRadius: const BorderRadius.vertical(top: Radius.circular(30)),
              ),
              child: Column(children: [
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(color: Colors.white.withAlpha(36), shape: BoxShape.circle),
                  child: Icon(ic, color: Colors.white, size: 40),
                ),
                const SizedBox(height: 12),
                Text(title, style: const TextStyle(color: Colors.white, fontSize: 23, fontWeight: FontWeight.w800)),
                if (amount.isNotEmpty) ...[
                  const SizedBox(height: 4),
                  Text(amount, style: const TextStyle(color: Colors.white, fontSize: 40, fontWeight: FontWeight.w900)),
                ],
              ]),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(22, 18, 22, 6),
              child: Text(text, textAlign: TextAlign.center, style: const TextStyle(fontSize: 16, height: 1.5, color: Color(0xFF2A2F45))),
            ),
            for (final o in opts)
              Padding(
                padding: const EdgeInsets.fromLTRB(22, 8, 22, 0),
                child: SizedBox(
                  width: double.infinity,
                  height: 54,
                  child: FilledButton.icon(
                    style: FilledButton.styleFrom(backgroundColor: _bkash, shape: const StadiumBorder()),
                    onPressed: () => Navigator.of(ctx).pop(Map<String, dynamic>.from(o['plan'] as Map)),
                    icon: const Icon(Icons.payments_rounded),
                    label: Text('${o['label']}', style: const TextStyle(fontSize: 16.5, fontWeight: FontWeight.w800)),
                  ),
                ),
              ),
            if (opts.isEmpty)
              const Padding(padding: EdgeInsets.fromLTRB(22, 8, 22, 0), child: Text('এই মুহূর্তে পেমেন্টের তথ্য পাওয়া যাচ্ছে না। ইন্টারনেট সংযোগ দেখে আবার চেষ্টা করুন।', textAlign: TextAlign.center)),
            TextButton(onPressed: () => Navigator.of(ctx).pop(null), child: const Text('এখন নয়')),
            const SizedBox(height: 6),
          ]),
        ),
      ),
    ),
  );
  if (chosen == null) return;

  // সরাসরি বিকাশের পেমেন্ট বক্স (প্রতিনিধির নাম ও ডাটাবেজ নাম্বার আগে থেকেই জানা)
  final payCtx = nav.context;
  if (!payCtx.mounted) return;
  final res = await showModalBottomSheet<Map<String, dynamic>>(
    context: payCtx,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (_) => BkashPaySheet(cfg: cfg, plan: chosen, name: '${rep['name'] ?? ''}', phone: '', code: '${rep['code'] ?? ''}'),
  );
  if (res != null && payCtx.mounted) {
    await nav.push(MaterialPageRoute(builder: (_) => PremiumStatusScreen(openInvoice: res)));
  }
}
