import 'dart:io';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../models.dart';
import '../store.dart';
import '../theme.dart';
import '../whatsapp_sender.dart';
import '../widgets/common.dart';

/// طلب خاص: الزبون يختار صورة من جهازه ويكتب كلامه ويرسلها للمتجر على واتساب.
class CustomRequestScreen extends StatefulWidget {
  const CustomRequestScreen({super.key});

  @override
  State<CustomRequestScreen> createState() => _CustomRequestScreenState();
}

class _CustomRequestScreenState extends State<CustomRequestScreen> {
  final _text = TextEditingController();
  final _name = TextEditingController();
  final _phone = TextEditingController();
  String _image = '';
  bool _sending = false;

  static const _templates = [
    'أبغى هدية بهذا الشكل',
    'أبغى تصميم مخصص',
    'استفسار عن هدية',
  ];

  @override
  void dispose() {
    _text.dispose();
    _name.dispose();
    _phone.dispose();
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
      final folder = Directory(p.join(dir.path, 'requests'));
      if (!folder.existsSync()) folder.createSync(recursive: true);
      final target = p.join(
        folder.path,
        'req_${DateTime.now().millisecondsSinceEpoch}${p.extension(picked.path)}',
      );
      await File(picked.path).copy(target);
      if (!mounted) return;
      setState(() => _image = target);
    } catch (_) {
      if (mounted) showToast(context, 'تعذّر اختيار الصورة');
    }
  }

  String _message() {
    final b = StringBuffer();
    b.writeln('السلام عليكم 👋');
    b.writeln('✨ طلب خاص من التطبيق');
    b.writeln('📝 الطلب: ${_text.text.trim()}');
    final n = _name.text.trim();
    final ph = _phone.text.trim();
    if (n.isNotEmpty) b.writeln('👤 الاسم: $n');
    if (ph.isNotEmpty) b.writeln('📱 الرقم: $ph');
    if (_image.isNotEmpty) {
      b.writeln('🖼️ (صورة الزبون مرفقة مع الرسالة)');
    }
    return b.toString();
  }

  Future<void> _send() async {
    if (_text.text.trim().isEmpty) {
      showToast(context, 'اكتب طلبك أول');
      return;
    }
    if (_sending) return;
    setState(() => _sending = true);
    final msg = _message();
    await sendOrderToWhatsapp(
      phone: store.whatsapp,
      message: msg,
      imagePath: _image,
      context: context,
    );
    await store.addOrder(OrderRecord(
      id: 'o${DateTime.now().millisecondsSinceEpoch}',
      kind: 'custom',
      title: 'طلب خاص',
      message: msg,
      image: _image,
      createdAt: DateTime.now().millisecondsSinceEpoch,
    ));
    if (mounted) {
      setState(() => _sending = false);
      showToast(context, 'تم فتح واتساب على محادثة المتجر — اضغط إرسال');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'طلب خاص',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 40),
        children: [
          Container(
            padding: const EdgeInsets.all(14),
            decoration: goldBorderBox(radius: 16),
            child: const Row(
              children: [
                Icon(Icons.auto_awesome, color: kGold),
                SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'اختر صورة من جهازك، اكتب اللي تبغاه، وأرسل الطلب للمتجر على واتساب — الصورة والكلام يوصلون مع بعض.',
                    style: TextStyle(color: Colors.white70, fontSize: 13, height: 1.5),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          GestureDetector(
            onTap: _pickImage,
            child: Container(
              height: 220,
              decoration: BoxDecoration(
                color: kCard,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                  color: kGold.withOpacity(0.4),
                  width: 1.2,
                ),
              ),
              clipBehavior: Clip.antiAlias,
              child: _image.isEmpty
                  ? const Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.add_photo_alternate_outlined,
                            color: kGold, size: 42),
                        SizedBox(height: 8),
                        Text(
                          'اضغط لإضافة صورة من جهازك',
                          style: TextStyle(
                            color: kGoldLight,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        SizedBox(height: 4),
                        Text(
                          'اختياري — تقدر ترسل كلام بدون صورة',
                          style: TextStyle(color: Colors.white38, fontSize: 12),
                        ),
                      ],
                    )
                  : Stack(
                      fit: StackFit.expand,
                      children: [
                        Image.file(File(_image), fit: BoxFit.cover),
                        Positioned(
                          top: 8,
                          left: 8,
                          child: Material(
                            color: const Color(0xAA0A0A0C),
                            shape: const CircleBorder(),
                            child: IconButton(
                              tooltip: 'حذف الصورة',
                              icon: const Icon(Icons.close, color: Colors.white),
                              onPressed: () => setState(() => _image = ''),
                            ),
                          ),
                        ),
                        Positioned(
                          bottom: 8,
                          right: 8,
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 10, vertical: 5),
                            decoration: BoxDecoration(
                              color: const Color(0xAA0A0A0C),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: const Text(
                              'تغيير الصورة',
                              style: TextStyle(
                                fontSize: 11,
                                color: kGoldLight,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
            ),
          ),
          const SizedBox(height: 18),
          SectionTitle('اكتب طلبك'),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: goldBorderBox(),
            child: Column(
              children: [
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final t in _templates)
                      ActionChip(
                        backgroundColor: kField,
                        side: BorderSide(color: kGold.withOpacity(0.3)),
                        label: Text(
                          t,
                          style: const TextStyle(
                              fontSize: 12, color: kGoldLight),
                        ),
                        onPressed: () {
                          final cur = _text.text.trim();
                          _text.text = cur.isEmpty ? t : '$cur\n$t';
                          _text.selection = TextSelection.fromPosition(
                            TextPosition(offset: _text.text.length),
                          );
                        },
                      ),
                  ],
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _text,
                  maxLines: 4,
                  decoration: const InputDecoration(
                    labelText: 'الطلب / الكلام',
                    hintText: 'مثال: أبغى نفس هذي الهدية بس بلون أحمر وتوصيل اليوم',
                    alignLabelWithHint: true,
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _name,
                  decoration: const InputDecoration(
                    labelText: 'الاسم (اختياري)',
                    prefixIcon: Icon(Icons.person_outline, color: kGold),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _phone,
                  keyboardType: TextInputType.phone,
                  decoration: const InputDecoration(
                    labelText: 'رقم الهاتف (اختياري)',
                    prefixIcon: Icon(Icons.phone_outlined, color: kGold),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),
          GoldButton(
            label: _sending
                ? 'جارٍ الإرسال...'
                : _image.isEmpty
                    ? 'إرسال الطلب عبر واتساب'
                    : 'إرسال الصورة والطلب عبر واتساب',
            icon: Icons.chat,
            onPressed: _sending ? null : _send,
          ),
          const SizedBox(height: 8),
          Text(
            _image.isEmpty
                ? 'يفتح واتساب مباشرة على محادثة المتجر مع نص الطلب — اضغط إرسال فقط'
                : 'يفتح واتساب مباشرة على محادثة المتجر مع الصورة والطلب — اضغط إرسال فقط',
            textAlign: TextAlign.center,
            style: const TextStyle(color: Colors.white38, fontSize: 12),
          ),
        ],
      ),
    );
  }
}
