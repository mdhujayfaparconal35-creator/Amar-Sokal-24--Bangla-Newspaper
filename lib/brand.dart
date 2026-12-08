import 'package:flutter/material.dart';
import 'config.dart';

/// অফিসিয়াল ব্র্যান্ড ব্লক: নাম + (ঐচ্ছিক) প্রতিষ্ঠানের লাইন + ট্যাগলাইন।
/// স্প্ল্যাশ, সাইড মেনু, লগইন ও "আমাদের সম্পর্কে"-তে ব্যবহার হয়।
class BrandBlock extends StatelessWidget {
  final String title;
  final bool showCompany;
  final bool showTagline;
  final Color nameColor;
  final Color subColor;
  final double nameSize;
  final CrossAxisAlignment align;
  const BrandBlock({
    super.key,
    this.title = AppConfig.appName,
    this.showCompany = false,
    this.showTagline = true,
    this.nameColor = Colors.white,
    this.subColor = Colors.white70,
    this.nameSize = 24,
    this.align = CrossAxisAlignment.center,
  });

  @override
  Widget build(BuildContext context) {
    final center = align == CrossAxisAlignment.center;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: align,
      children: [
        Text(title, textAlign: center ? TextAlign.center : TextAlign.start, style: TextStyle(color: nameColor, fontSize: nameSize, fontWeight: FontWeight.w800, height: 1.3)),
        if (showCompany) ...[
          const SizedBox(height: 6),
          Text(AppConfig.companyLine, textAlign: center ? TextAlign.center : TextAlign.start, style: TextStyle(color: subColor, fontSize: 14.5, fontWeight: FontWeight.w600, height: 1.4)),
        ],
        if (showTagline) ...[
          const SizedBox(height: 6),
          Text(AppConfig.tagline, textAlign: center ? TextAlign.center : TextAlign.start, style: TextStyle(color: subColor, fontSize: 12.5, letterSpacing: 0.4)),
        ],
      ],
    );
  }
}
