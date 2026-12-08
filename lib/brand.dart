import 'package:flutter/material.dart';
import 'config.dart';

/// অফিসিয়াল ব্র্যান্ড ব্লক: "AS24 NEWS" ওয়ার্ডমার্ক + অ্যাপের নাম + ট্যাগলাইন।
/// স্প্ল্যাশ, সাইড মেনু ও লগইনে একই চেহারায় ব্যবহার হয়।
class BrandWordmark extends StatelessWidget {
  final double size;
  const BrandWordmark({super.key, this.size = 13});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: size * 0.8, vertical: size * 0.3),
      decoration: BoxDecoration(
        color: const Color(0xFFD32F2F),
        borderRadius: BorderRadius.circular(size * 0.35),
      ),
      child: Text(
        AppConfig.logoWordmark,
        style: TextStyle(color: Colors.white, fontSize: size, fontWeight: FontWeight.w900, letterSpacing: 1.4, height: 1.2),
      ),
    );
  }
}

class BrandBlock extends StatelessWidget {
  final Color nameColor;
  final Color taglineColor;
  final double nameSize;
  final CrossAxisAlignment align;
  const BrandBlock({
    super.key,
    this.nameColor = Colors.white,
    this.taglineColor = Colors.white70,
    this.nameSize = 24,
    this.align = CrossAxisAlignment.center,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: align,
      children: [
        Text(AppConfig.appName, style: TextStyle(color: nameColor, fontSize: nameSize, fontWeight: FontWeight.w800, letterSpacing: 0.3)),
        const SizedBox(height: 6),
        const BrandWordmark(),
        const SizedBox(height: 6),
        Text(AppConfig.tagline, style: TextStyle(color: taglineColor, fontSize: 12.5, letterSpacing: 0.4)),
      ],
    );
  }
}
