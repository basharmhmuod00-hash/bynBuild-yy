import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';

import '../theme.dart';

/// يعرض صورة الهدية سواء كانت أصلية (assets) أو مضافة من الإدارة (ملف).
Widget giftImage(String path, {BoxFit fit = BoxFit.cover}) {
  Widget fallback() => Container(
        color: const Color(0xFF1D1D26),
        alignment: Alignment.center,
        child: const Icon(Icons.card_giftcard, color: kGold, size: 42),
      );

  if (path.isEmpty) return fallback();
  if (path.startsWith('assets/')) {
    return Image.asset(path, fit: fit, errorBuilder: (_, __, ___) => fallback());
  }
  if (path.startsWith('http://') || path.startsWith('https://')) {
    return Image.network(
      path,
      fit: fit,
      errorBuilder: (_, __, ___) => fallback(),
      loadingBuilder: (context, child, prog) {
        if (prog == null) return child;
        return Container(
          color: const Color(0xFF1D1D26),
          alignment: Alignment.center,
          child: const SizedBox(
            width: 22,
            height: 22,
            child: CircularProgressIndicator(strokeWidth: 2, color: kGold),
          ),
        );
      },
    );
  }
  final file = File(path);
  if (!file.existsSync()) return fallback();
  return Image.file(file, fit: fit, errorBuilder: (_, __, ___) => fallback());
}

void showToast(BuildContext context, String text) {
  ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(
      content: Text(text),
      behavior: SnackBarBehavior.floating,
      backgroundColor: const Color(0xFF1F1F2A),
    ),
  );
}

Future<File?> resolveShareFile(String imagePath) async {
  if (imagePath.isEmpty) return null;
  if (imagePath.startsWith('assets/')) {
    try {
      final data = await rootBundle.load(imagePath);
      final dir = await getTemporaryDirectory();
      final name =
          'hl_${DateTime.now().millisecondsSinceEpoch}${p.extension(imagePath)}';
      final file = File(p.join(dir.path, name));
      await file.writeAsBytes(
        data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes),
        flush: true,
      );
      return file;
    } catch (_) {
      return null;
    }
  }
  final f = File(imagePath);
  if (imagePath.startsWith('http://') || imagePath.startsWith('https://')) {
    try {
      final dir = await getTemporaryDirectory();
      final ext = p.extension(Uri.parse(imagePath).path);
      final name =
          'hl_net_${imagePath.hashCode}$ext';
      final cached = File(p.join(dir.path, name));
      if (cached.existsSync() && cached.lengthSync() > 0) return cached;
      final c = HttpClient();
      c.connectionTimeout = const Duration(seconds: 15);
      try {
        final req = await c.getUrl(Uri.parse(imagePath));
        req.headers.set(
          HttpHeaders.userAgentHeader,
          'Mozilla/5.0 (Linux; Android 13; Pixel 7) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/120.0.0.0 Mobile Safari/537.36',
        );
        final res = await req.close().timeout(const Duration(seconds: 30));
        if (res.statusCode != 200) return null;
        final bytes = await res.fold<List<int>>(<int>[], (a, b) => a..addAll(b));
        if (bytes.isEmpty) return null;
        await cached.writeAsBytes(bytes, flush: true);
        return cached;
      } finally {
        c.close(force: true);
      }
    } catch (_) {
      return null;
    }
  }
  return f.existsSync() ? f : null;
}

String _mimeFor(String path) {
  final e = p.extension(path).toLowerCase();
  if (e == '.png') return 'image/png';
  if (e == '.webp') return 'image/webp';
  if (e == '.gif') return 'image/gif';
  return 'image/jpeg';
}

/// يفتح قائمة المشاركة (واتساب وغيره) مع صورة + نص الطلب.
/// يرجع true لو تمت المشاركة.
Future<bool> shareImageWithText(
  BuildContext context,
  String imagePath,
  String message, {
  String subject = 'طلب من التطبيق',
}) async {
  final file = await resolveShareFile(imagePath);
  if (file == null) {
    await Clipboard.setData(ClipboardData(text: message));
    if (context.mounted) {
      showToast(context, 'تعذّر تجهيز الصورة — تم نسخ نص الطلب');
    }
    return false;
  }
  try {
    final res = await Share.shareXFiles(
      [XFile(file.path, mimeType: _mimeFor(file.path))],
      text: message,
      subject: subject,
    );
    return res.status == ShareResultStatus.success ||
        res.status == ShareResultStatus.unavailable;
  } catch (_) {
    await Clipboard.setData(ClipboardData(text: message));
    if (context.mounted) {
      showToast(context, 'تعذّر فتح المشاركة — تم نسخ نص الطلب');
    }
    return false;
  }
}

/// يفتح واتساب على الرقم مع نص جاهز. يرجع true لو فتح.
Future<bool> openWhatsapp(String phone, String message, BuildContext context) async {
  final digits = phone.replaceAll(RegExp(r'[^0-9]'), '');
  final url = Uri.https('wa.me', '/$digits', {'text': message});
  var ok = false;
  try {
    ok = await launchUrl(url, mode: LaunchMode.externalApplication);
  } catch (_) {
    ok = false;
  }
  if (!ok) {
    await Clipboard.setData(ClipboardData(text: message));
    if (context.mounted) {
      showToast(context, 'تعذّر فتح واتساب — تم نسخ الطلب، الصقه في محادثة الواتساب');
    }
  }
  return ok;
}

Future<void> openLink(String url, BuildContext context) async {
  final uri = Uri.tryParse(url);
  if (uri == null) return;
  final ok = await launchUrl(uri, mode: LaunchMode.externalApplication);
  if (!ok && context.mounted) {
    showToast(context, 'تعذّر فتح الرابط');
  }
}

class GoldButton extends StatelessWidget {
  final String label;
  final IconData icon;
  final VoidCallback? onPressed;

  const GoldButton({
    super.key,
    required this.label,
    this.icon = Icons.send,
    this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 54,
      child: DecoratedBox(
        decoration: BoxDecoration(
          gradient: goldGradient,
          borderRadius: BorderRadius.circular(16),
          boxShadow: const [
            BoxShadow(color: Color(0x55D4AF37), blurRadius: 14, offset: Offset(0, 5)),
          ],
        ),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            borderRadius: BorderRadius.circular(16),
            onTap: onPressed,
            child: Center(
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(icon, color: const Color(0xFF1A1408)),
                  const SizedBox(width: 8),
                  Text(
                    label,
                    style: const TextStyle(
                      color: Color(0xFF1A1408),
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class SectionTitle extends StatelessWidget {
  final String text;
  const SectionTitle(this.text, {super.key});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 8, 4, 10),
      child: Row(
        children: [
          Container(
            width: 4,
            height: 18,
            decoration: BoxDecoration(
              gradient: goldGradient,
              borderRadius: BorderRadius.circular(4),
            ),
          ),
          const SizedBox(width: 8),
          Text(
            text,
            style: const TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.bold,
              color: kGoldLight,
            ),
          ),
        ],
      ),
    );
  }
}
