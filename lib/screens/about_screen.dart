import 'package:flutter/material.dart';
import '../brand.dart';
import '../config.dart';
import '../util.dart';

/// আমাদের সম্পর্কে: অফিসিয়াল ব্র্যান্ড পরিচিতি, সংস্করণ ও গুরুত্বপূর্ণ লিংক
class AboutScreen extends StatelessWidget {
  const AboutScreen({super.key});

  Widget _link(BuildContext context, IconData icon, String label, String url) {
    final primary = Theme.of(context).colorScheme.primary;
    return ListTile(
      leading: Icon(icon, color: primary),
      title: Text(label, style: const TextStyle(fontWeight: FontWeight.w700)),
      subtitle: Text(url.replaceFirst('https://', ''), maxLines: 1, overflow: TextOverflow.ellipsis),
      trailing: Icon(Icons.chevron_right, color: primary),
      onTap: () => openLink(url),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('আমাদের সম্পর্কে')),
      body: ListView(padding: const EdgeInsets.only(bottom: 28), children: [
        Container(
          width: double.infinity,
          padding: const EdgeInsets.fromLTRB(20, 28, 20, 26),
          decoration: BoxDecoration(
            gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [AppConfig.brand, Color.lerp(AppConfig.brand, Colors.white, 0.16)!]),
          ),
          child: Column(children: [
            Container(
              decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: Colors.white, width: 3)),
              child: ClipOval(child: Image.asset('assets/logo.png', width: 96, height: 96)),
            ),
            const SizedBox(height: 14),
            const BrandBlock(showCompany: true, nameSize: 26),
          ]),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 18, 20, 6),
          child: Text(AppConfig.shortDescription, textAlign: TextAlign.center, style: const TextStyle(fontSize: 15.5, height: 1.6)),
        ),
        const Padding(
          padding: EdgeInsets.symmetric(horizontal: 20, vertical: 4),
          child: Text('জাতীয় দৈনিক আমার সকাল ২৪ পত্রিকার অফিসিয়াল মোবাইল অ্যাপ', textAlign: TextAlign.center, style: TextStyle(fontWeight: FontWeight.w800, height: 1.5)),
        ),
        const Divider(height: 28),
        _link(context, Icons.public, 'ওয়েবসাইট', 'https://amarsokal24.com/'),
        _link(context, Icons.language_rounded, 'English Edition', AppConfig.englishUrl),
        _link(context, Icons.newspaper_rounded, 'ই-পেপার', AppConfig.epaperUrl),
        _link(context, Icons.shopping_bag_outlined, 'ই-কমার্স', AppConfig.shopUrl),
        const Divider(height: 28),
        if (AppConfig.editorPublisher.isNotEmpty)
          Text('সম্পাদক ও প্রকাশক : ${AppConfig.editorPublisher}', textAlign: TextAlign.center, style: const TextStyle(fontWeight: FontWeight.w800, height: 1.6)),
        const SizedBox(height: 6),
        Text('সংস্করণ ${AppConfig.version} (Build ${AppConfig.build})', textAlign: TextAlign.center, style: const TextStyle(color: Colors.grey, fontSize: 13)),
        Text('স্বত্ব © ${AppConfig.siteName} ${DateTime.now().year}', textAlign: TextAlign.center, style: const TextStyle(color: Colors.grey, fontSize: 13)),
      ]),
    );
  }
}
