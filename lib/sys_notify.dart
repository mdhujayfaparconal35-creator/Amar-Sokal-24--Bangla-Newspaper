import 'dart:ui' show DartPluginRegistrant;
import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:http/http.dart' as http;
import 'package:android_alarm_manager_plus/android_alarm_manager_plus.dart';
import 'package:android_intent_plus/android_intent.dart';
import 'config.dart';
import 'notifications.dart';
import 'premium/premium_api.dart';
import 'rep/rep_api.dart';
import 'rewards/reward_api.dart';
import 'update_checker.dart';

/// ব্যাকগ্রাউন্ডে (অ্যাপ বন্ধ থাকলেও) প্রতি ~১৫ মিনিটে নতুন নিউজ/ফটো কার্ড/ভিডিও/রিলস দেখে
@pragma('vm:entry-point')
Future<void> notifAlarmCallback() async {
  try {
    WidgetsFlutterBinding.ensureInitialized();
    DartPluginRegistrant.ensureInitialized();
    await RewardApi.init(); // ফটো কার্ডের API-র জন্য (ব্যাকগ্রাউন্ডে আলাদা প্রসেস)
    await Notifier.checkNew();
    await RepApi.pollAndShow(); // প্রতিনিধির নিউজ প্রকাশ/বাতিলের নোটিফিকেশন
    await PremiumApi.pollAndShow(); // প্রিমিয়াম আবেদন অনুমোদন/বাতিলের নোটিফিকেশন
    await UpdateChecker.pollAndNotify(); // অ্যাপের নতুন সংস্করণ এলে
  } catch (_) {}
}

/// ফোনের নোটিফিকেশন বারে নোটিফিকেশন দেখানো (flutter_local_notifications)
class SysNotify {
  static final FlutterLocalNotificationsPlugin _fln = FlutterLocalNotificationsPlugin();
  static bool _ready = false;

  static Future<void> init() async {
    if (_ready) return;
    const android = AndroidInitializationSettings('@drawable/ic_stat');
    await _fln.initialize(
      const InitializationSettings(android: android),
      onDidReceiveNotificationResponse: (r) => Notifier.handlePayload(r.payload),
    );
    _ready = true;
  }

  static Future<bool> requestPermission() async {
    try {
      await init();
      final r = await _fln.resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>()?.requestNotificationsPermission();
      return r ?? true;
    } catch (_) {
      return true;
    }
  }

  /// ফোনের সেটিংসে এই অ্যাপের নোটিফিকেশন চালু আছে কিনা (বন্ধ থাকলে কোনো নোটিফিকেশনই দেখাবে না)
  static Future<bool> enabled() async {
    try {
      await init();
      final r = await _fln.resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>()?.areNotificationsEnabled();
      return r ?? true;
    } catch (_) {
      return true;
    }
  }

  /// একটি টেস্ট নোটিফিকেশন (ফোন ঠিকমতো দেখাতে পারছে কিনা যাচাই)। সফল হলে true
  static Future<bool> showTest() async {
    try {
      await init();
      const details = AndroidNotificationDetails(
        'as_news',
        'নতুন খবর',
        channelDescription: 'নতুন খবর প্রকাশ হলে',
        importance: Importance.high,
        priority: Priority.high,
        icon: '@drawable/ic_stat',
        color: AppConfig.brand,
      );
      await _fln.show(1990000099, 'নোটিফিকেশন ঠিক আছে', 'নতুন খবর ও ভিডিও এলে এভাবেই জানানো হবে।', const NotificationDetails(android: details));
      return true;
    } catch (_) {
      return false;
    }
  }

  static Future<void> start() async {
    try {
      await requestPermission();
      await AndroidAlarmManager.initialize();
      await AndroidAlarmManager.periodic(
        const Duration(minutes: 15),
        7001,
        notifAlarmCallback,
        wakeup: true,
        allowWhileIdle: true, // ফোন ঘুমন্ত (Doze) অবস্থায়ও চালানোর চেষ্টা
        rescheduleOnReboot: true,
      );
    } catch (_) {}
  }

  /// ব্যাটারি অপ্টিমাইজেশনের তালিকা খোলে — এখানে অ্যাপকে "Unrestricted/অপ্টিমাইজ করবেন না" দিলে ফোন অ্যাপ বন্ধ থাকলেও নোটিফিকেশন আনতে দেয়
  static Future<void> openBatterySettings() async {
    try {
      await const AndroidIntent(action: 'android.settings.IGNORE_BATTERY_OPTIMIZATION_SETTINGS').launch();
    } catch (_) {}
  }

  static Future<void> show({
    required int id,
    required bool video,
    required String title,
    required String body,
    required String image,
    required String payload,
    String kind = '',
  }) async {
    try {
      await init();
      final k = kind.isNotEmpty ? kind : (video ? 'video' : 'post');
      ByteArrayAndroidBitmap? pic;
      if (image.startsWith('http')) {
        try {
          final r = await http.get(Uri.parse(image)).timeout(const Duration(seconds: 12));
          if (r.statusCode == 200 && r.bodyBytes.isNotEmpty) pic = ByteArrayAndroidBitmap(r.bodyBytes);
        } catch (_) {}
      }
      String ch, chName, chDesc;
      int base, mod;
      switch (k) {
        case 'card':
          ch = 'as_cards'; chName = 'নতুন ফটো কার্ড'; chDesc = 'নতুন ফটো কার্ড এলে'; base = 2000000000; mod = 100000000;
          break;
        case 'reel':
          ch = 'as_reels'; chName = 'নতুন রিলস'; chDesc = 'নতুন রিলস এলে'; base = 2100000000; mod = 40000000;
          break;
        case 'fbvideo':
          ch = 'as_videos'; chName = 'নতুন ভিডিও'; chDesc = 'নতুন ভিডিও আপলোড হলে'; base = 2140000000; mod = 7000000;
          break;
        case 'premium':
          ch = 'as_account'; chName = 'অ্যাকাউন্ট ও আবেদন'; chDesc = 'প্রিমিয়াম প্রতিনিধি আবেদনের অবস্থা'; base = 2147000000; mod = 400000;
          break;
        case 'video':
          ch = 'as_videos'; chName = 'নতুন ভিডিও'; chDesc = 'নতুন ভিডিও আপলোড হলে'; base = 1000000000; mod = 900000000;
          break;
        default:
          ch = 'as_news'; chName = 'নতুন খবর'; chDesc = 'নতুন খবর প্রকাশ হলে'; base = 0; mod = 900000000;
      }
      final details = AndroidNotificationDetails(
        ch,
        chName,
        channelDescription: chDesc,
        importance: Importance.high,
        priority: Priority.high,
        icon: '@drawable/ic_stat',
        color: AppConfig.brand,
        subText: AppConfig.appName,
        groupKey: 'as24_$k',
        largeIcon: pic,
        styleInformation: pic != null
            ? BigPictureStyleInformation(pic, contentTitle: title, summaryText: body, hideExpandedLargeIcon: true)
            : BigTextStyleInformation(title, contentTitle: body),
      );
      await _fln.show(base + (id % mod), pic != null ? body : title, pic != null ? title : body, NotificationDetails(android: details), payload: payload);
    } catch (_) {}
  }

  /// প্রতিনিধির নিউজ প্রকাশিত/বাতিল হলে
  static Future<void> showRep({required int id, required String title, required String body, required String payload}) async {
    try {
      await init();
      final details = AndroidNotificationDetails(
        'as_rep',
        'প্রতিনিধির নিউজ',
        channelDescription: 'আপনার পাঠানো নিউজ প্রকাশ হলে বা না হলে',
        importance: Importance.high,
        priority: Priority.high,
        icon: '@drawable/ic_stat',
        color: AppConfig.brand,
        styleInformation: BigTextStyleInformation(body, contentTitle: title),
      );
      await _fln.show(1900000000 + (id % 90000000), title, body, NotificationDetails(android: details), payload: payload);
    } catch (_) {}
  }

  /// অ্যাপের নতুন সংস্করণ এলে (সবার জন্য: ব্যবহারকারী ও প্রতিনিধি)
  static Future<void> showUpdate({required String title, required String body}) async {
    try {
      await init();
      final details = AndroidNotificationDetails(
        'as_update',
        'অ্যাপ আপডেট',
        channelDescription: 'অ্যাপের নতুন সংস্করণ এলে',
        importance: Importance.high,
        priority: Priority.high,
        icon: '@drawable/ic_stat',
        color: AppConfig.brand,
        styleInformation: BigTextStyleInformation(body, contentTitle: title),
      );
      await _fln.show(1990000001, title, body, NotificationDetails(android: details), payload: '{"t":"update"}');
    } catch (_) {}
  }

  /// অ্যাপ বন্ধ অবস্থায় নোটিফিকেশনে ট্যাপ করে খুললে তার payload
  static Future<String?> launchPayload() async {
    try {
      await init();
      final d = await _fln.getNotificationAppLaunchDetails();
      if (d?.didNotificationLaunchApp ?? false) return d!.notificationResponse?.payload;
    } catch (_) {}
    return null;
  }
}
