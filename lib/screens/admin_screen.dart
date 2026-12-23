import 'dart:io';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../models.dart';
import '../store.dart';
import '../theme.dart';
import '../widgets/common.dart';

class AdminScreen extends StatefulWidget {
  const AdminScreen({super.key});

  @override
  State<AdminScreen> createState() => _AdminScreenState();
}

class _AdminScreenState extends State<AdminScreen> {
  final _code = TextEditingController();
  final _ownerKey = TextEditingController();
  final _newPin = TextEditingController();
  final _confirmPin = TextEditingController();
  bool _unlocked = false;
  bool _busy = false;
  bool _setupMode = false;
  String? _error;
  String? _setupError;
  int _wrong = 0;
  DateTime? _blockedUntil;

  @override
  void dispose() {
    _code.dispose();
    _ownerKey.dispose();
    _newPin.dispose();
    _confirmPin.dispose();
    super.dispose();
  }

  Future<void> _tryUnlock() async {
    if (_busy) return;
    final now = DateTime.now();
    if (_blockedUntil != null && now.isBefore(_blockedUntil!)) {
      final sec = _blockedUntil!.difference(now).inSeconds;
      setState(() => _error = 'محاولات كثيرة — انتظر $sec ثانية ثم حاول');
      return;
    }
    final pin = _code.text.trim();
    if (pin.isEmpty) {
      setState(() => _error = 'أدخل كود الدخول');
      return;
    }
    if (Store.isOwnerPin(pin)) {
      setState(() {
        _busy = false;
        _unlocked = true;
        _error = null;
        _wrong = 0;
      });
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    final res = await store.verifyAdminCode(pin);
    if (!mounted) return;
    if (res == 0) {
      setState(() {
        _busy = false;
        _unlocked = true;
        _error = null;
        _wrong = 0;
      });
    } else if (res == 2) {
      setState(() {
        _busy = false;
        _error = 'لوحة الإدارة مقفلة على جهاز المالك فقط';
      });
    } else {
      final w = _wrong + 1;
      setState(() {
        _busy = false;
        _wrong = w;
        _error = 'كود الدخول غير صحيح';
        if (w >= 5) {
          _blockedUntil = DateTime.now().add(const Duration(seconds: 30));
        }
      });
    }
  }

  Future<void> _setup() async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _setupError = null;
    });
    final key = _ownerKey.text.trim();
    final pin = _newPin.text.trim();
    final confirm = _confirmPin.text.trim();
    if (pin.length < 6) {
      setState(() {
        _busy = false;
        _setupError = 'كود الدخول لازم 6 أرقام أو أكثر';
      });
      return;
    }
    if (pin != confirm) {
      setState(() {
        _busy = false;
        _setupError = 'الكودان غير متطابقين';
      });
      return;
    }
    final ok = await store.setupAdmin(ownerKey: key, pin: pin);
    if (!mounted) return;
    setState(() {
      _busy = false;
      if (ok) {
        _unlocked = true;
        _setupError = null;
      } else {
        _setupError = 'كود المالك غير صحيح';
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    if (!_unlocked) {
      if (_setupMode && !store.adminConfigured) return _setupGate();
      return _gate();
    }
    return DefaultTabController(
      length: 3,
      child: Scaffold(
        appBar: AppBar(
          title: const Text(
            'لوحة الإدارة',
            style: TextStyle(fontWeight: FontWeight.bold),
          ),
          actions: [
            IconButton(
              tooltip: 'خروج',
              icon: const Icon(Icons.logout),
              onPressed: () => setState(() {
                _unlocked = false;
                _code.clear();
              }),
            ),
          ],
          bottom: const TabBar(
            indicatorColor: kGold,
            labelColor: kGoldLight,
            unselectedLabelColor: Colors.white54,
            tabs: [
              Tab(text: 'الهدايا'),
              Tab(text: 'التحكم'),
              Tab(text: 'الإعدادات'),
            ],
          ),
        ),
        body: const TabBarView(
          children: [
            _GiftsTab(),
            _ControlTab(),
            _SettingsTab(),
          ],
        ),
      ),
    );
  }

  Widget _shell({required List<Widget> children, required String title, required String sub}) {
    return SafeArea(
      child: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Container(
            padding: const EdgeInsets.all(22),
            decoration: goldBorderBox(radius: 22),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 68,
                  height: 68,
                  decoration: const BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: goldGradient,
                  ),
                  child: const Icon(
                    Icons.lock_outline,
                    color: Color(0xFF1A1408),
                    size: 34,
                  ),
                ),
                const SizedBox(height: 14),
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                    color: kGoldLight,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  sub,
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: Colors.white54, fontSize: 13),
                ),
                const SizedBox(height: 18),
                ...children,
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _gate() {
    return _shell(
      title: 'دخول الإدارة',
      sub: 'الإدارة خاصة بصاحب المتجر فقط — أدخل كود الدخول',
      children: [
        TextField(
          controller: _code,
          obscureText: true,
          keyboardType: TextInputType.number,
          textAlign: TextAlign.center,
          onSubmitted: (_) => _tryUnlock(),
          decoration: InputDecoration(
            labelText: 'كود الدخول',
            errorText: _error,
            prefixIcon: const Icon(Icons.key, color: kGold),
          ),
        ),
        const SizedBox(height: 16),
        SizedBox(
          width: double.infinity,
          child: GoldButton(
            label: _busy ? 'جارٍ التحقق...' : 'دخول',
            icon: Icons.login,
            onPressed: _busy ? null : _tryUnlock,
          ),
        ),
        if (!store.adminConfigured) ...[
          const SizedBox(height: 6),
          TextButton(
            onPressed: () => setState(() => _setupMode = true),
            child: const Text(
              'إعداد كود دخول خاص للمالك',
              style: TextStyle(color: Colors.white38, fontSize: 12),
            ),
          ),
        ],
      ],
    );
  }

  Widget _setupGate() {
    return _shell(
      title: 'إعداد لوحة الإدارة',
      sub: 'مرة واحدة فقط على جهاز المالك — أدخل كود المالك ثم اختر كود دخول خاص بك. الكود يُخزَّن مشفّرًا ويرتبط بهذا الجهاز.',
      children: [
        TextField(
          controller: _ownerKey,
          textAlign: TextAlign.center,
          textCapitalization: TextCapitalization.characters,
          decoration: const InputDecoration(
            labelText: 'كود المالك',
            prefixIcon: Icon(Icons.verified_user_outlined, color: kGold),
          ),
        ),
        const SizedBox(height: 12),
        TextField(
          controller: _newPin,
          obscureText: true,
          keyboardType: TextInputType.number,
          textAlign: TextAlign.center,
          decoration: const InputDecoration(
            labelText: 'كود الدخول الجديد (6 أرقام أو أكثر)',
          ),
        ),
        const SizedBox(height: 12),
        TextField(
          controller: _confirmPin,
          obscureText: true,
          keyboardType: TextInputType.number,
          textAlign: TextAlign.center,
          decoration: InputDecoration(
            labelText: 'تأكيد الكود',
            errorText: _setupError,
          ),
        ),
        const SizedBox(height: 16),
        SizedBox(
          width: double.infinity,
          child: GoldButton(
            label: _busy ? 'جارٍ الحفظ...' : 'تعيين كود الإدارة',
            icon: Icons.lock,
            onPressed: _busy ? null : _setup,
          ),
        ),
        const SizedBox(height: 6),
        TextButton(
          onPressed: () => setState(() => _setupMode = false),
          child: const Text('رجوع', style: TextStyle(color: Colors.white38)),
        ),
      ],
    );
  }
}

class _GiftsTab extends StatelessWidget {
  const _GiftsTab();

  Future<void> _openEditor(BuildContext context, {Gift? gift}) async {
    await showDialog<void>(
      context: context,
      builder: (_) => _GiftEditor(gift: gift),
    );
  }

  Future<void> _confirmDelete(BuildContext context, Gift gift) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: kCard,
        title: const Text('حذف الهدية'),
        content: Text('هل تريد حذف "${gift.title}"؟'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('إلغاء'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('حذف', style: TextStyle(color: Colors.redAccent)),
          ),
        ],
      ),
    );
    if (ok == true) {
      await store.deleteGift(gift.id);
      final pushed = await store.pushRemote();
      if (context.mounted) {
        showToast(
          context,
          pushed ? 'تم الحذف عند الجميع ✅' : 'تم الحذف على جهازك — تعذّر النشر',
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: store,
      builder: (context, _) {
        final gifts = store.gifts;
        return Scaffold(
          backgroundColor: kBg,
          floatingActionButton: FloatingActionButton.extended(
            backgroundColor: kGold,
            foregroundColor: const Color(0xFF1A1408),
            onPressed: () => _openEditor(context),
            icon: const Icon(Icons.add),
            label: const Text(
              'إضافة هدية',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
          ),
          body: gifts.isEmpty
              ? const Center(
                  child: Text(
                    'لا توجد هدايا، أضف هدية جديدة',
                    style: TextStyle(color: Colors.white54),
                  ),
                )
              : ListView.separated(
                  padding: const EdgeInsets.fromLTRB(14, 14, 14, 90),
                  itemCount: gifts.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 10),
                  itemBuilder: (context, i) {
                    final g = gifts[i];
                    return Container(
                      padding: const EdgeInsets.all(10),
                      decoration: goldBorderBox(radius: 16),
                      child: Row(
                        children: [
                          ClipRRect(
                            borderRadius: BorderRadius.circular(12),
                            child: SizedBox(
                              width: 62,
                              height: 62,
                              child: giftImage(g.image),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  g.title,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  [
                                    if (g.price.isNotEmpty) g.price,
                                    if (g.category.isNotEmpty) g.category,
                                    if (g.featured) '⭐ مميز',
                                    if (g.badge.isNotEmpty) g.badge,
                                  ].join(' • '),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    color: kGold,
                                    fontSize: 12,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          IconButton(
                            tooltip: 'تعديل',
                            icon: const Icon(Icons.edit, color: kGoldLight),
                            onPressed: () => _openEditor(context, gift: g),
                          ),
                          IconButton(
                            tooltip: 'حذف',
                            icon: const Icon(Icons.delete_outline,
                                color: Colors.redAccent),
                            onPressed: () => _confirmDelete(context, g),
                          ),
                        ],
                      ),
                    );
                  },
                ),
        );
      },
    );
  }
}

class _GiftEditor extends StatefulWidget {
  final Gift? gift;
  const _GiftEditor({this.gift});

  @override
  State<_GiftEditor> createState() => _GiftEditorState();
}

class _GiftEditorState extends State<_GiftEditor> {
  late final TextEditingController _title;
  late final TextEditingController _desc;
  late final TextEditingController _price;
  late final TextEditingController _oldPrice;
  late final TextEditingController _category;
  String _badge = '';
  bool _featured = false;
  String _image = '';
  bool _saving = false;

  static const _badges = ['', 'جديد', 'الأكثر طلباً', 'عرض خاص', 'حصري'];

  @override
  void initState() {
    super.initState();
    _title = TextEditingController(text: widget.gift?.title ?? '');
    _desc = TextEditingController(text: widget.gift?.desc ?? '');
    _price = TextEditingController(text: widget.gift?.price ?? '');
    _oldPrice = TextEditingController(text: widget.gift?.oldPrice ?? '');
    _category = TextEditingController(text: widget.gift?.category ?? '');
    _badge = widget.gift?.badge ?? '';
    if (!_badges.contains(_badge)) _badge = '';
    _featured = widget.gift?.featured ?? false;
    _image = widget.gift?.image ?? '';
  }

  @override
  void dispose() {
    _title.dispose();
    _desc.dispose();
    _price.dispose();
    _oldPrice.dispose();
    _category.dispose();
    super.dispose();
  }

  Future<void> _pickImage() async {
    try {
      final picked = await ImagePicker().pickImage(
        source: ImageSource.gallery,
        imageQuality: 85,
      );
      if (picked == null) return;
      final dir = await getApplicationDocumentsDirectory();
      final folder = Directory(p.join(dir.path, 'gifts'));
      if (!folder.existsSync()) folder.createSync(recursive: true);
      final target = p.join(
        folder.path,
        'gift_${DateTime.now().millisecondsSinceEpoch}${p.extension(picked.path)}',
      );
      await File(picked.path).copy(target);
      setState(() => _image = target);
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('تعذّر اختيار الصورة')),
        );
      }
    }
  }

  Future<void> _save() async {
    if (_title.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('اكتب اسم الهدية')),
      );
      return;
    }
    if (_image.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('اختر صورة للهدية')),
      );
      return;
    }
    setState(() => _saving = true);
    final old = widget.gift;
    final gift = Gift(
      id: old?.id ?? 'g${DateTime.now().millisecondsSinceEpoch}',
      title: _title.text.trim(),
      desc: _desc.text.trim(),
      price: _price.text.trim(),
      oldPrice: _oldPrice.text.trim(),
      badge: _badge,
      category: _category.text.trim(),
      featured: _featured,
      image: _image,
    );
    if (old == null) {
      await store.addGift(gift);
    } else {
      await store.updateGift(gift);
    }
    final messenger = ScaffoldMessenger.of(context);
    final pushed = await store.pushRemote();
    if (!mounted) return;
    Navigator.pop(context);
    messenger.showSnackBar(
      SnackBar(
        content: Text(
          pushed
              ? 'تم حفظ الهدية ونشرها للجميع ✅'
              : 'تم الحفظ على جهازك — تعذّر النشر، تحقق من الإنترنت',
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      backgroundColor: kCard,
      title: Text(widget.gift == null ? 'إضافة هدية' : 'تعديل الهدية'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            GestureDetector(
              onTap: _pickImage,
              child: ClipRRect(
                borderRadius: BorderRadius.circular(14),
                child: Container(
                  width: 130,
                  height: 130,
                  decoration: BoxDecoration(
                    color: kField,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: kGold.withOpacity(0.4)),
                  ),
                  child: _image.isEmpty
                      ? const Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.add_a_photo, color: kGold, size: 30),
                            SizedBox(height: 6),
                            Text(
                              'اختر صورة',
                              style: TextStyle(fontSize: 12, color: kGoldLight),
                            ),
                          ],
                        )
                      : giftImage(_image),
                ),
              ),
            ),
            const SizedBox(height: 14),
            TextField(
              controller: _title,
              decoration: const InputDecoration(labelText: 'اسم الهدية'),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _category,
              decoration: const InputDecoration(
                labelText: 'القسم (اختياري)',
                hintText: 'مثال: ورود / شوكولاتة / عطور',
              ),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _price,
              decoration: const InputDecoration(
                labelText: 'السعر (اختياري)',
                hintText: 'مثال: 15,000 ريال',
              ),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _oldPrice,
              decoration: const InputDecoration(
                labelText: 'السعر قبل الخصم (اختياري)',
              ),
            ),
            const SizedBox(height: 10),
            DropdownButtonFormField<String>(
              value: _badge,
              dropdownColor: kCard,
              decoration: const InputDecoration(labelText: 'شارة الهدية'),
              items: [
                for (final b in _badges)
                  DropdownMenuItem(
                    value: b,
                    child: Text(
                      b.isEmpty ? 'بدون شارة' : b,
                      style: const TextStyle(color: Colors.white),
                    ),
                  ),
              ],
              onChanged: (v) => setState(() => _badge = v ?? ''),
            ),
            const SizedBox(height: 6),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              activeColor: kGold,
              title: const Text('هدية مميزة (تظهر أول)',
                  style: TextStyle(fontSize: 14)),
              value: _featured,
              onChanged: (v) => setState(() => _featured = v),
            ),
            const SizedBox(height: 4),
            TextField(
              controller: _desc,
              maxLines: 3,
              decoration: const InputDecoration(labelText: 'الوصف (اختياري)'),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('إلغاء'),
        ),
        FilledButton(
          style: FilledButton.styleFrom(
            backgroundColor: kGold,
            foregroundColor: const Color(0xFF1A1408),
          ),
          onPressed: _saving ? null : _save,
          child: const Text('حفظ'),
        ),
      ],
    );
  }
}

class _ControlTab extends StatefulWidget {
  const _ControlTab();

  @override
  State<_ControlTab> createState() => _ControlTabState();
}

class _ControlTabState extends State<_ControlTab> {
  late final TextEditingController _subtitle;
  late final TextEditingController _announcement;
  late bool _customEnabled;
  late bool _shareImage;
  late bool _showPrices;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _subtitle = TextEditingController(text: store.subtitle);
    _announcement = TextEditingController(text: store.announcement);
    _customEnabled = store.customOrderEnabled;
    _shareImage = store.shareImageWithOrder;
    _showPrices = store.showPrices;
  }

  @override
  void dispose() {
    _subtitle.dispose();
    _announcement.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    setState(() => _saving = true);
    await store.saveUiSettings(
      subtitle: _subtitle.text,
      announcement: _announcement.text,
      customOrderEnabled: _customEnabled,
      shareImageWithOrder: _shareImage,
      showPrices: _showPrices,
    );
    final pushed = await store.pushRemote();
    if (!mounted) return;
    setState(() => _saving = false);
    showToast(
      context,
      pushed
          ? 'تم الحفظ والنشر لكل المستخدمين ✅'
          : 'تم الحفظ على جهازك — تعذّر النشر، تحقق من الإنترنت',
    );
  }

  Widget _switchTile({
    required String title,
    required String sub,
    required bool value,
    required ValueChanged<bool> onChanged,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: goldBorderBox(radius: 16),
      child: SwitchListTile(
        activeColor: kGold,
        title: Text(title,
            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
        subtitle: Text(sub,
            style: const TextStyle(color: Colors.white54, fontSize: 12)),
        value: value,
        onChanged: onChanged,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 40),
      children: [
        const SectionTitle('تشغيل / إيقاف المزايا'),
        _switchTile(
          title: 'زر «طلب خاص» للزبائن',
          sub: 'يسمح للزبون يرسل صورة من جهازه مع كلام على واتساب',
          value: _customEnabled,
          onChanged: (v) => setState(() => _customEnabled = v),
        ),
        _switchTile(
          title: 'إرسال صورة الهدية مع الطلب',
          sub: 'عند الطلب تروح صورة الهدية + الكلام مع بعض على واتساب',
          value: _shareImage,
          onChanged: (v) => setState(() => _shareImage = v),
        ),
        _switchTile(
          title: 'إظهار الأسعار',
          sub: 'إظهار أو إخفاء الأسعار في الرئيسية وصفحة الهدية',
          value: _showPrices,
          onChanged: (v) => setState(() => _showPrices = v),
        ),
        const SizedBox(height: 8),
        const SectionTitle('نصوص الواجهة'),
        TextField(
          controller: _subtitle,
          decoration: const InputDecoration(
            labelText: 'نص الترحيب تحت اسم المتجر',
          ),
        ),
        const SizedBox(height: 12),
        TextField(
          controller: _announcement,
          maxLines: 2,
          decoration: const InputDecoration(
            labelText: 'إعلان أعلى الصفحة (اختياري)',
            hintText: 'مثال: توصيل مجاني للطلبات فوق 20,000',
          ),
        ),
        const SizedBox(height: 20),
        GoldButton(
          label: _saving ? 'جارٍ الحفظ...' : 'حفظ إعدادات التحكم',
          icon: Icons.save,
          onPressed: _saving ? null : _save,
        ),
      ],
    );
  }
}

class _SettingsTab extends StatefulWidget {
  const _SettingsTab();

  @override
  State<_SettingsTab> createState() => _SettingsTabState();
}

class _SettingsTabState extends State<_SettingsTab> {
  late final TextEditingController _shopName;
  late final TextEditingController _whatsapp;
  late final TextEditingController _devWhatsapp;
  late final TextEditingController _instagram;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _shopName = TextEditingController(text: store.shopName);
    _whatsapp = TextEditingController(text: store.whatsapp);
    _devWhatsapp = TextEditingController(text: store.devWhatsapp);
    _instagram = TextEditingController(text: store.instagram);
  }

  @override
  void dispose() {
    _shopName.dispose();
    _whatsapp.dispose();
    _devWhatsapp.dispose();
    _instagram.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    setState(() => _saving = true);
    await store.saveSettings(
      shopName: _shopName.text,
      whatsapp: _whatsapp.text,
      devWhatsapp: _devWhatsapp.text,
      instagram: _instagram.text,
    );
    final pushed = await store.pushRemote();
    if (mounted) {
      setState(() => _saving = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            pushed
                ? 'تم حفظ الإعدادات ونشرها للجميع ✅'
                : 'تم الحفظ على جهازك — تعذّر النشر، تحقق من الإنترنت',
          ),
        ),
      );
    }
  }

  Future<void> _changeCode() async {
    final cur = TextEditingController();
    final next = TextEditingController();
    final again = TextEditingController();
    String? err;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setLocal) => AlertDialog(
          backgroundColor: kCard,
          title: const Text('تغيير كود الإدارة'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: cur,
                obscureText: true,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: 'الكود الحالي'),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: next,
                obscureText: true,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: 'الكود الجديد (6+)'),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: again,
                obscureText: true,
                keyboardType: TextInputType.number,
                decoration: InputDecoration(
                  labelText: 'تأكيد الكود الجديد',
                  errorText: err,
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('إلغاء'),
            ),
            FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: kGold,
                foregroundColor: const Color(0xFF1A1408),
              ),
              onPressed: () async {
                if (next.text.trim().length < 6) {
                  setLocal(() => err = 'الكود لازم 6 أرقام أو أكثر');
                  return;
                }
                if (next.text.trim() != again.text.trim()) {
                  setLocal(() => err = 'الكودان غير متطابقين');
                  return;
                }
                final done = await store.changeAdminCode(
                  currentPin: cur.text.trim(),
                  newPin: next.text.trim(),
                );
                if (!ctx.mounted) return;
                if (done) {
                  Navigator.pop(ctx, true);
                } else {
                  setLocal(() => err = 'الكود الحالي غير صحيح');
                }
              },
              child: const Text('حفظ'),
            ),
          ],
        ),
      ),
    );
    cur.dispose();
    next.dispose();
    again.dispose();
    if (ok == true && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('تم تغيير كود الإدارة ✅')),
      );
    }
  }

  Future<void> _reset() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: kCard,
        title: const Text('استعادة الهدايا الأصلية'),
        content: const Text(
          'سيتم حذف التعديلات والإضافات على الهدايا والعودة للقائمة الأصلية.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('إلغاء'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('استعادة', style: TextStyle(color: Colors.redAccent)),
          ),
        ],
      ),
    );
    if (ok == true) {
      await store.resetGifts();
      await store.pushRemote();
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 40),
      children: [
        TextField(
          controller: _shopName,
          decoration: const InputDecoration(labelText: 'اسم المتجر'),
        ),
        const SizedBox(height: 12),
        TextField(
          controller: _whatsapp,
          keyboardType: TextInputType.phone,
          decoration: const InputDecoration(
            labelText: 'رقم واتساب الطلبات',
            hintText: '9677xxxxxxx',
          ),
        ),
        const SizedBox(height: 12),
        TextField(
          controller: _devWhatsapp,
          keyboardType: TextInputType.phone,
          decoration: const InputDecoration(
            labelText: 'رقم واتساب المطور',
            hintText: '9677xxxxxxx',
          ),
        ),
        const SizedBox(height: 12),
        TextField(
          controller: _instagram,
          decoration: const InputDecoration(labelText: 'رابط إنستغرام المطور'),
        ),
        const SizedBox(height: 12),
        const SizedBox(height: 8),
        OutlinedButton.icon(
          style: OutlinedButton.styleFrom(
            foregroundColor: kGoldLight,
            side: BorderSide(color: kGold.withOpacity(0.55)),
            minimumSize: const Size.fromHeight(48),
          ),
          onPressed: _changeCode,
          icon: const Icon(Icons.password),
          label: const Text('تغيير كود دخول الإدارة'),
        ),
        const SizedBox(height: 20),
        GoldButton(
          label: _saving ? 'جارٍ الحفظ...' : 'حفظ الإعدادات',
          icon: Icons.save,
          onPressed: _saving ? null : _save,
        ),
        const SizedBox(height: 14),
        TextButton.icon(
          style: TextButton.styleFrom(foregroundColor: Colors.redAccent),
          onPressed: _reset,
          icon: const Icon(Icons.restore),
          label: const Text('استعادة الهدايا الأصلية'),
        ),
      ],
    );
  }
}
