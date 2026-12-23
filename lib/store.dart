import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart' as crypto;
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'models.dart';
import 'remote.dart';

final Store store = Store();

class Store extends ChangeNotifier {
  static const _kGifts = 'hl_gifts_v1';
  static const _kShopName = 'hl_shop_name';
  static const _kWhatsapp = 'hl_whatsapp';
  static const _kDevWhatsapp = 'hl_dev_whatsapp';
  static const _kInstagram = 'hl_instagram';
  static const _kAdminCodeLegacy = 'hl_admin_code';
  static const _kAdminHash = 'hl_admin_hash_v2';
  static const _kAdminDevice = 'hl_admin_device_v2';
  static const _ownerKeyHash =
      '3116b738f4e043326bfbeb19e732f543dc3f2605a4241bfe79c72d3a4badecf4';

  /// كود دخول صاحب التطبيق (مخفي — يُستخدم من المدخل المخفي فقط).
  static const String ownerPin = '773331';
  static const MethodChannel _deviceChannel = MethodChannel('hadiya_lux/whatsapp');
  static const _kSubtitle = 'hl_subtitle';
  static const _kAnnouncement = 'hl_announcement';
  static const _kCustomEnabled = 'hl_custom_enabled';
  static const _kShareImage = 'hl_share_image';
  static const _kShowPrices = 'hl_show_prices';
  static const _kOrders = 'hl_orders_v1';
  static const _kFavs = 'hl_favs_v1';
  static const _kRemoteRev = 'hl_remote_rev_v1';
  static const _kRemoteVer = 'hl_remote_ver_v1';

  String shopName = 'متجر تـرف';
  String subtitle = 'أفخم الهدايا لكل مناسبة 🌹';
  String announcement = '';
  bool customOrderEnabled = true;
  bool shareImageWithOrder = true;
  bool showPrices = true;
  String whatsapp = '967773542908';
  String devWhatsapp = '967773332124';
  String instagram = 'https://www.instagram.com/sjn5t?gwpx=OTA0N2N1c250dGU3';
  String adminHash = '';
  String adminDeviceHash = '';
  List<Gift> gifts = [];
  List<OrderRecord> orders = [];
  Set<String> favorites = {};

  // ===== حالة المزامنة مع السيرفر =====
  int remoteRev = 0;
  int remoteVersionCode = 0;
  String remoteVersionName = '';
  String remoteReleaseNotes = '';
  String remoteApkUrl = '';
  DateTime? lastSyncAt;

  bool get updateAvailable =>
      remoteVersionCode > kAppVersionCode && remoteApkUrl.isNotEmpty;

  Future<void> init() async {
    final sp = await SharedPreferences.getInstance();
    shopName = sp.getString(_kShopName) ?? shopName;
    subtitle = sp.getString(_kSubtitle) ?? subtitle;
    announcement = sp.getString(_kAnnouncement) ?? announcement;
    customOrderEnabled = sp.getBool(_kCustomEnabled) ?? customOrderEnabled;
    shareImageWithOrder = sp.getBool(_kShareImage) ?? shareImageWithOrder;
    showPrices = sp.getBool(_kShowPrices) ?? showPrices;
    whatsapp = sp.getString(_kWhatsapp) ?? whatsapp;
    devWhatsapp = sp.getString(_kDevWhatsapp) ?? devWhatsapp;
    instagram = sp.getString(_kInstagram) ?? instagram;
    adminHash = sp.getString(_kAdminHash) ?? '';
    adminDeviceHash = sp.getString(_kAdminDevice) ?? '';
    // لا يوجد كود افتراضي — كود الإدارة القديم (hl_admin_code) يُلغى نهائيًا.
    if (sp.containsKey(_kAdminCodeLegacy)) {
      await sp.remove(_kAdminCodeLegacy);
    }

    final raw = sp.getString(_kGifts);
    if (raw != null && raw.isNotEmpty) {
      try {
        final list = jsonDecode(raw) as List;
        gifts = list
            .map((e) => Gift.fromJson(Map<String, dynamic>.from(e as Map)))
            .toList();
      } catch (_) {
        gifts = defaultGifts();
      }
    } else {
      gifts = defaultGifts();
      await _persistGifts();
    }

    final rawOrders = sp.getString(_kOrders);
    if (rawOrders != null && rawOrders.isNotEmpty) {
      try {
        final list = jsonDecode(rawOrders) as List;
        orders = list
            .map((e) => OrderRecord.fromJson(Map<String, dynamic>.from(e as Map)))
            .toList();
      } catch (_) {
        orders = [];
      }
    }

    favorites = (sp.getStringList(_kFavs) ?? []).toSet();
    remoteRev = sp.getInt(_kRemoteRev) ?? 0;
    remoteVersionCode = sp.getInt(_kRemoteVer) ?? 0;
    notifyListeners();
  }

  List<Gift> defaultGifts() => List.generate(
        20,
        (i) => Gift(
          id: 'g${i + 1}',
          title: _defaultNames[i],
          desc: 'هدية فاخرة بتغليف أنيق، مثالية للمناسبات والتهاني.',
          price: '',
          category: _defaultCategories[i % _defaultCategories.length],
          image: 'assets/images/g${i + 1}.jpg',
        ),
      );

  static const List<String> _defaultNames = [
    'بوكيه شوكولاتة وورد أبيض',
    'باقة ورد أحمر مع دبدوب',
    'صندوق شوكولاتة وورد أحمر',
    'بوكيه شوكولاتة وورد أبيض',
    'باقة ورد بنفسجي ووردي',
    'باقة هدايا فاخرة',
    'باقة شوكولاتة كيندر وورد وردي',
    'باقة دبدوب LOVE وورد أبيض',
    'باقة ورد أحمر وشوكولاتة ذهبية مع ساعة',
    'بوكيه ورد أحمر وأصفر',
    'باقة شوكولاتة وزهور زرقاء',
    'بوكيه هدايا راقي',
    'بوكيه ورد أحمر مع صندوق أسود',
    'سلة هدايا كبيرة',
    'باقة قلب ورد وشوكولاتة',
    'بوكيه ورد أحمر مع عطر',
    'صندوق ورد أحمر مع عطر',
    'علبة عطور فاخرة مع ورد',
    'هدية عطر فاخر',
    'باقة هدايا مميزة',
  ];

  static const List<String> _defaultCategories = [
    'ورود',
    'شوكولاتة',
    'عطور',
    'هدايا',
  ];

  List<String> get categories {
    final s = <String>{};
    for (final g in gifts) {
      final c = g.category.trim();
      if (c.isNotEmpty) s.add(c);
    }
    return s.toList();
  }

  Future<void> _persistGifts() async {
    final sp = await SharedPreferences.getInstance();
    await sp.setString(_kGifts, jsonEncode(gifts.map((g) => g.toJson()).toList()));
  }

  Future<void> addGift(Gift g) async {
    gifts.insert(0, g);
    await _persistGifts();
    notifyListeners();
  }

  Future<void> updateGift(Gift g) async {
    final i = gifts.indexWhere((e) => e.id == g.id);
    if (i >= 0) {
      gifts[i] = g;
      await _persistGifts();
      notifyListeners();
    }
  }

  Future<void> deleteGift(String id) async {
    gifts.removeWhere((e) => e.id == id);
    favorites.remove(id);
    await _persistGifts();
    await _persistFavs();
    notifyListeners();
  }

  Future<void> resetGifts() async {
    gifts = defaultGifts();
    await _persistGifts();
    notifyListeners();
  }

  Future<void> _persistFavs() async {
    final sp = await SharedPreferences.getInstance();
    await sp.setStringList(_kFavs, favorites.toList());
  }

  bool isFavorite(String id) => favorites.contains(id);

  Future<void> toggleFavorite(String id) async {
    if (favorites.contains(id)) {
      favorites.remove(id);
    } else {
      favorites.add(id);
    }
    await _persistFavs();
    notifyListeners();
  }

  Future<void> _persistOrders() async {
    final sp = await SharedPreferences.getInstance();
    await sp.setString(
      _kOrders,
      jsonEncode(orders.map((o) => o.toJson()).toList()),
    );
  }

  Future<void> addOrder(OrderRecord o) async {
    orders.insert(0, o);
    if (orders.length > 80) orders = orders.sublist(0, 80);
    await _persistOrders();
    notifyListeners();
  }

  Future<void> removeOrder(String id) async {
    orders.removeWhere((e) => e.id == id);
    await _persistOrders();
    notifyListeners();
  }

  Future<void> clearOrders() async {
    orders = [];
    await _persistOrders();
    notifyListeners();
  }

  Future<void> saveSettings({
    required String shopName,
    required String whatsapp,
    required String devWhatsapp,
    required String instagram,
  }) async {
    this.shopName = shopName.trim().isEmpty ? 'متجر تـرف' : shopName.trim();
    this.whatsapp = _digits(whatsapp);
    this.devWhatsapp = _digits(devWhatsapp);
    this.instagram = instagram.trim();
    final sp = await SharedPreferences.getInstance();
    await sp.setString(_kShopName, this.shopName);
    await sp.setString(_kWhatsapp, this.whatsapp);
    await sp.setString(_kDevWhatsapp, this.devWhatsapp);
    await sp.setString(_kInstagram, this.instagram);
    notifyListeners();
  }

  // ================= ربط لوحة الإدارة بصاحب التطبيق فقط =================

  bool get adminConfigured => adminHash.isNotEmpty;

  Future<String> deviceId() async {
    try {
      final id = await _deviceChannel.invokeMethod<String>('deviceId');
      if (id != null && id.isNotEmpty) return id;
    } catch (_) {}
    return 'unknown-device';
  }

  static String _hashPin(String pin, String device) =>
      crypto.sha256.convert(utf8.encode('hl-pin|$pin|$device|v2')).toString();

  static String _hashDevice(String device) =>
      crypto.sha256.convert(utf8.encode('hl-dev|$device|v2')).toString();

  static bool isOwnerPin(String pin) => pin.trim() == ownerPin;

  static bool isOwnerKey(String key) {
    final k = key.trim().toUpperCase();
    return crypto.sha256.convert(utf8.encode('hl-owner|$k|v2')).toString() ==
        _ownerKeyHash;
  }

  /// أول مرة فقط: إدخال كود المالك + تعيين كود دخول خاص، ويُربط الكود بهذا الجهاز.
  Future<bool> setupAdmin({required String ownerKey, required String pin}) async {
    if (!isOwnerKey(ownerKey)) return false;
    final code = pin.trim();
    if (code.length < 6) return false;
    final dev = await deviceId();
    adminHash = _hashPin(code, dev);
    adminDeviceHash = _hashDevice(dev);
    final sp = await SharedPreferences.getInstance();
    await sp.setString(_kAdminHash, adminHash);
    await sp.setString(_kAdminDevice, adminDeviceHash);
    if (sp.containsKey(_kAdminCodeLegacy)) await sp.remove(_kAdminCodeLegacy);
    notifyListeners();
    return true;
  }

  /// 0 = صحيح، 1 = كود غلط، 2 = الجهاز غير مصرح له
  Future<int> verifyAdminCode(String pin) async {
    if (adminHash.isEmpty) return 1;
    final dev = await deviceId();
    if (adminDeviceHash.isNotEmpty && adminDeviceHash != _hashDevice(dev)) {
      return 2;
    }
    return _hashPin(pin.trim(), dev) == adminHash ? 0 : 1;
  }

  Future<bool> changeAdminCode({
    required String currentPin,
    required String newPin,
  }) async {
    final ok = await verifyAdminCode(currentPin);
    if (ok != 0) return false;
    final code = newPin.trim();
    if (code.length < 6) return false;
    final dev = await deviceId();
    adminHash = _hashPin(code, dev);
    final sp = await SharedPreferences.getInstance();
    await sp.setString(_kAdminHash, adminHash);
    notifyListeners();
    return true;
  }

  Future<void> saveUiSettings({
    required String subtitle,
    required String announcement,
    required bool customOrderEnabled,
    required bool shareImageWithOrder,
    required bool showPrices,
  }) async {
    this.subtitle = subtitle.trim().isEmpty ? 'أفخم الهدايا لكل مناسبة 🌹' : subtitle.trim();
    this.announcement = announcement.trim();
    this.customOrderEnabled = customOrderEnabled;
    this.shareImageWithOrder = shareImageWithOrder;
    this.showPrices = showPrices;
    final sp = await SharedPreferences.getInstance();
    await sp.setString(_kSubtitle, this.subtitle);
    await sp.setString(_kAnnouncement, this.announcement);
    await sp.setBool(_kCustomEnabled, this.customOrderEnabled);
    await sp.setBool(_kShareImage, this.shareImageWithOrder);
    await sp.setBool(_kShowPrices, this.showPrices);
    notifyListeners();
  }

  // ================= المزامنة مع السيرفر =================

  /// يجيب أحدث محتوى من السيرفر ويطبّقه إذا كان أحدث من المحفوظ محلياً.
  Future<bool> syncRemote({bool force = false}) async {
    final cfg = await remoteFetchConfig();
    if (cfg == null) return false;
    _applyRemoteVersion(cfg);
    final rev = (cfg['rev'] as num?)?.toInt() ?? 0;
    lastSyncAt = DateTime.now();
    if (force || rev > remoteRev) {
      await _applyRemoteConfig(cfg);
    } else {
      notifyListeners();
    }
    return true;
  }

  void _applyRemoteVersion(Map<String, dynamic> cfg) {
    final id = '${cfg['id'] ?? ''}';
    final code = (cfg['appVersionCode'] as num?)?.toInt() ?? 0;
    final name = '${cfg['appVersionName'] ?? ''}';
    final notes = '${cfg['releaseNotes'] ?? ''}';
    final apkText = '${cfg['apkUrl'] ?? ''}'.trim();
    final apk = apkText.isNotEmpty ? apkText : remoteFileUrl(id, cfg['apk']);
    if (code != remoteVersionCode ||
        name != remoteVersionName ||
        notes != remoteReleaseNotes ||
        apk != remoteApkUrl) {
      remoteVersionCode = code;
      remoteVersionName = name;
      remoteReleaseNotes = notes;
      remoteApkUrl = apk;
      SharedPreferences.getInstance()
          .then((sp) => sp.setInt(_kRemoteVer, code));
    }
  }

  Future<void> _applyRemoteConfig(Map<String, dynamic> cfg) async {
    final catalogRaw = cfg['catalog'];
    if (catalogRaw is List) {
      try {
        final list = catalogRaw
            .map((e) => Gift.fromJson(Map<String, dynamic>.from(e as Map)))
            .toList();
        if (list.isNotEmpty) gifts = list;
      } catch (_) {}
    }
    if (cfg['shopName'] is String && '${cfg['shopName']}'.trim().isNotEmpty) {
      shopName = '${cfg['shopName']}'.trim();
    }
    if (cfg['subtitle'] is String && '${cfg['subtitle']}'.trim().isNotEmpty) {
      subtitle = '${cfg['subtitle']}'.trim();
    }
    if (cfg['announcement'] is String) {
      announcement = '${cfg['announcement']}'.trim();
    }
    if (cfg['customEnabled'] is bool) {
      customOrderEnabled = cfg['customEnabled'] == true;
    }
    if (cfg['shareImage'] is bool) {
      shareImageWithOrder = cfg['shareImage'] == true;
    }
    if (cfg['showPrices'] is bool) {
      showPrices = cfg['showPrices'] == true;
    }
    if (cfg['whatsapp'] is String && '${cfg['whatsapp']}'.isNotEmpty) {
      whatsapp = _digits('${cfg['whatsapp']}');
    }
    if (cfg['devWhatsapp'] is String && '${cfg['devWhatsapp']}'.isNotEmpty) {
      devWhatsapp = _digits('${cfg['devWhatsapp']}');
    }
    if (cfg['instagram'] is String) {
      instagram = '${cfg['instagram']}'.trim();
    }
    remoteRev = (cfg['rev'] as num?)?.toInt() ?? remoteRev;

    final sp = await SharedPreferences.getInstance();
    await sp.setString(
      _kGifts,
      jsonEncode(gifts.map((g) => g.toJson()).toList()),
    );
    await sp.setString(_kShopName, shopName);
    await sp.setString(_kSubtitle, subtitle);
    await sp.setString(_kAnnouncement, announcement);
    await sp.setBool(_kCustomEnabled, customOrderEnabled);
    await sp.setBool(_kShareImage, shareImageWithOrder);
    await sp.setBool(_kShowPrices, showPrices);
    await sp.setString(_kWhatsapp, whatsapp);
    await sp.setString(_kDevWhatsapp, devWhatsapp);
    await sp.setString(_kInstagram, instagram);
    await sp.setInt(_kRemoteRev, remoteRev);
    notifyListeners();
  }

  /// ينشر المحتوى الحالي (الهدايا + الإعدادات) للجميع.
  Future<bool> pushRemote() async {
    // 1) رفع الصور المحلية الجديدة إلى السيرفر
    var imagesChanged = false;
    for (final g in gifts) {
      final img = g.image;
      if (img.isEmpty) continue;
      if (img.startsWith('http://') ||
          img.startsWith('https://') ||
          img.startsWith('assets/')) {
        continue;
      }
      final f = File(img);
      if (!f.existsSync()) continue;
      final url = await remoteUploadImage(f);
      if (url == null || url.isEmpty) return false;
      g.image = url;
      imagesChanged = true;
    }
    if (imagesChanged) await _persistGifts();

    final rev = DateTime.now().millisecondsSinceEpoch;
    final ok = await remotePublish({
      'rev': rev,
      'catalog': gifts.map((g) => g.toJson()).toList(),
      'shopName': shopName,
      'subtitle': subtitle,
      'announcement': announcement,
      'customEnabled': customOrderEnabled,
      'shareImage': shareImageWithOrder,
      'showPrices': showPrices,
      'whatsapp': whatsapp,
      'devWhatsapp': devWhatsapp,
      'instagram': instagram,
    });
    if (ok) {
      remoteRev = rev;
      final sp = await SharedPreferences.getInstance();
      await sp.setInt(_kRemoteRev, rev);
      lastSyncAt = DateTime.now();
      notifyListeners();
    }
    return ok;
  }

  static String _digits(String s) => s.replaceAll(RegExp(r'[^0-9]'), '');
}
