import 'package:flutter/material.dart';

import '../models.dart';
import '../store.dart';
import '../theme.dart';
import '../whatsapp_sender.dart';
import '../widgets/common.dart';

class ProductScreen extends StatefulWidget {
  final Gift gift;
  const ProductScreen({super.key, required this.gift});

  @override
  State<ProductScreen> createState() => _ProductScreenState();
}

class _ProductScreenState extends State<ProductScreen> {
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _phone = TextEditingController();
  final _city = TextEditingController();
  final _location = TextEditingController();
  final _note = TextEditingController();
  bool _sending = false;

  @override
  void dispose() {
    _name.dispose();
    _phone.dispose();
    _city.dispose();
    _location.dispose();
    _note.dispose();
    super.dispose();
  }

  String _message({bool withDetails = false, bool imageNote = false}) {
    final g = widget.gift;
    final b = StringBuffer();
    b.writeln('السلام عليكم 👋');
    b.writeln('أريد طلب هذه الهدية:');
    b.writeln('🎁 ${g.title}');
    if (g.category.isNotEmpty) b.writeln('📂 القسم: ${g.category}');
    if (g.price.isNotEmpty) b.writeln('💰 السعر: ${g.price}');
    if (withDetails) {
      b.writeln('');
      b.writeln('👤 الاسم: ${_name.text.trim()}');
      b.writeln('📱 الرقم: ${_phone.text.trim()}');
      b.writeln('🏙️ المدينة: ${_city.text.trim()}');
      final loc = _location.text.trim();
      if (loc.isNotEmpty) b.writeln('📍 الموقع: $loc');
      final note = _note.text.trim();
      if (note.isNotEmpty) b.writeln('📝 ملاحظات: $note');
    }
    if (imageNote) {
      b.writeln('');
      b.writeln('🖼️ (صورة الهدية مرفقة مع الرسالة)');
    }
    return b.toString();
  }

  Future<void> _record(String title, String message) async {
    await store.addOrder(OrderRecord(
      id: 'o${DateTime.now().millisecondsSinceEpoch}',
      kind: 'gift',
      title: title,
      message: message,
      image: widget.gift.image,
      createdAt: DateTime.now().millisecondsSinceEpoch,
    ));
  }

  Future<void> _sendWithForm() async {
    if (!_formKey.currentState!.validate()) return;
    if (_sending) return;
    setState(() => _sending = true);
    final msg = _message(withDetails: true, imageNote: store.shareImageWithOrder);
    await sendOrderToWhatsapp(
      phone: store.whatsapp,
      message: msg,
      imagePath: store.shareImageWithOrder ? widget.gift.image : '',
      context: context,
    );
    await _record(widget.gift.title, msg);
    if (mounted) setState(() => _sending = false);
  }

  Future<void> _sendQuick() async {
    if (_sending) return;
    setState(() => _sending = true);
    final msg = _message(imageNote: store.shareImageWithOrder);
    await sendOrderToWhatsapp(
      phone: store.whatsapp,
      message: msg,
      imagePath: store.shareImageWithOrder ? widget.gift.image : '',
      context: context,
    );
    await _record(widget.gift.title, msg);
    if (mounted) setState(() => _sending = false);
  }

  Future<void> _sendTextOnly() async {
    final hasDetails = _name.text.trim().isNotEmpty && _phone.text.trim().isNotEmpty;
    await sendOrderToWhatsapp(
      phone: store.whatsapp,
      message: _message(withDetails: hasDetails),
      context: context,
    );
  }

  @override
  Widget build(BuildContext context) {
    final g = widget.gift;
    return Scaffold(
      appBar: AppBar(
        title: Text(
          g.title,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
        ),
        actions: [
          ListenableBuilder(
            listenable: store,
            builder: (context, _) {
              final isFav = store.isFavorite(g.id);
              return IconButton(
                tooltip: 'المفضلة',
                icon: Icon(
                  isFav ? Icons.favorite : Icons.favorite_border,
                  color: isFav ? kDanger : kGoldLight,
                ),
                onPressed: () => store.toggleFavorite(g.id),
              );
            },
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 30),
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(22),
            child: AspectRatio(
              aspectRatio: 1.05,
              child: Hero(
                tag: 'gift_${g.id}',
                child: giftImage(g.image),
              ),
            ),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: Text(
                  g.title,
                  style: const TextStyle(
                    fontSize: 21,
                    fontWeight: FontWeight.w800,
                    color: kGoldLight,
                  ),
                ),
              ),
              if (g.badge.isNotEmpty)
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                  decoration: BoxDecoration(
                    gradient: goldGradient,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    g.badge,
                    style: const TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF1A1408),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 6),
          if (store.showPrices && (g.price.isNotEmpty || g.oldPrice.isNotEmpty))
            Row(
              children: [
                if (g.price.isNotEmpty)
                  Text(
                    g.price,
                    style: const TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.bold,
                      color: kGold,
                    ),
                  ),
                if (g.oldPrice.isNotEmpty) ...[
                  const SizedBox(width: 10),
                  Text(
                    g.oldPrice,
                    style: const TextStyle(
                      fontSize: 14,
                      color: Colors.white38,
                      decoration: TextDecoration.lineThrough,
                    ),
                  ),
                ],
              ],
            ),
          if (g.category.isNotEmpty) ...[
            const SizedBox(height: 8),
            Wrap(
              children: [
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: kField,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: kGold.withOpacity(0.25)),
                  ),
                  child: Text(
                    g.category,
                    style: const TextStyle(fontSize: 12, color: kGoldLight),
                  ),
                ),
              ],
            ),
          ],
          if (g.desc.isNotEmpty) ...[
            const SizedBox(height: 10),
            Text(
              g.desc,
              style: const TextStyle(color: Colors.white70, height: 1.5),
            ),
          ],
          const SizedBox(height: 14),
          OutlinedButton.icon(
            style: OutlinedButton.styleFrom(
              foregroundColor: kGoldLight,
              side: BorderSide(color: kGold.withOpacity(0.6)),
              minimumSize: const Size.fromHeight(50),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
            ),
            onPressed: _sending ? null : _sendQuick,
            icon: Icon(store.shareImageWithOrder
                ? Icons.image_outlined
                : Icons.chat_bubble_outline),
            label: Text(store.shareImageWithOrder
                ? 'طلب سريع — صورة الهدية + الكلام عبر واتساب'
                : 'طلب سريع عبر واتساب'),
          ),
          const SizedBox(height: 22),
          SectionTitle('نموذج الطلب'),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: goldBorderBox(),
            child: Form(
              key: _formKey,
              child: Column(
                children: [
                  TextFormField(
                    controller: _name,
                    textInputAction: TextInputAction.next,
                    decoration: const InputDecoration(
                      labelText: 'الاسم',
                      prefixIcon: Icon(Icons.person_outline, color: kGold),
                    ),
                    validator: (v) =>
                        (v == null || v.trim().isEmpty) ? 'اكتب اسمك' : null,
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _phone,
                    keyboardType: TextInputType.phone,
                    textInputAction: TextInputAction.next,
                    decoration: const InputDecoration(
                      labelText: 'رقم الهاتف',
                      prefixIcon: Icon(Icons.phone_outlined, color: kGold),
                      hintText: '7xxxxxxxx',
                    ),
                    validator: (v) {
                      final d = (v ?? '').replaceAll(RegExp(r'[^0-9]'), '');
                      if (d.isEmpty) return 'اكتب رقم هاتفك';
                      if (d.length < 7) return 'الرقم غير صحيح';
                      return null;
                    },
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _city,
                    textInputAction: TextInputAction.next,
                    decoration: const InputDecoration(
                      labelText: 'المدينة',
                      prefixIcon: Icon(Icons.location_city, color: kGold),
                    ),
                    validator: (v) =>
                        (v == null || v.trim().isEmpty) ? 'اكتب المدينة' : null,
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _location,
                    maxLines: 2,
                    decoration: const InputDecoration(
                      labelText: 'الموقع / العنوان',
                      prefixIcon: Icon(Icons.location_on_outlined, color: kGold),
                      hintText: 'الحي، الشارع، أو رابط الموقع',
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _note,
                    maxLines: 2,
                    decoration: const InputDecoration(
                      labelText: 'ملاحظات إضافية (اختياري)',
                      prefixIcon: Icon(Icons.edit_note, color: kGold),
                      hintText: 'مثال: التوصيل اليوم بالمساء',
                    ),
                  ),
                  const SizedBox(height: 18),
                  SizedBox(
                    width: double.infinity,
                    child: GoldButton(
                      label: _sending
                          ? 'جارٍ الإرسال...'
                          : store.shareImageWithOrder
                              ? 'إرسال الصورة والطلب عبر واتساب'
                              : 'إرسال الطلب عبر واتساب',
                      icon: Icons.chat,
                      onPressed: _sending ? null : _sendWithForm,
                    ),
                  ),
                  const SizedBox(height: 6),
                  TextButton.icon(
                    style: TextButton.styleFrom(foregroundColor: Colors.white54),
                    onPressed: _sending ? null : _sendTextOnly,
                    icon: const Icon(Icons.chat_bubble_outline, size: 16),
                    label: const Text(
                      'فتح محادثة المتجر بنص فقط',
                      style: TextStyle(fontSize: 12),
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    store.shareImageWithOrder
                        ? 'يفتح واتساب مباشرة على محادثة المتجر مع صورة الهدية والطلب — اضغط إرسال فقط'
                        : 'يفتح واتساب مباشرة على محادثة المتجر مع نص الطلب — اضغط إرسال فقط',
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: Colors.white38, fontSize: 12),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
