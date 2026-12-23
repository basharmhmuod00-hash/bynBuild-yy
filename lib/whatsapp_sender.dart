import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'widgets/common.dart';

const MethodChannel waChannel = MethodChannel('hadiya_lux/whatsapp');

/// يرسل الطلب مباشرة إلى واتساب صاحب المتجر (نفس الرقم المحفوظ في الإعدادات):
/// الصورة (صورة الهدية أو صورة الزبون) + نص الطلب، بدون المرور بقائمة اختيار التطبيقات.
///
/// النتائج:
/// - ok_image / ok_text: فُتحت محادثة المتجر في واتساب مباشرةً
/// - no_whatsapp: واتساب غير مثبت — تم فتح رابط wa.me
/// - fallback: قائمة المشاركة (احتياطي على غير أندرويد)
Future<String> sendOrderToWhatsapp({
  required String phone,
  required String message,
  String imagePath = '',
  BuildContext? context,
}) async {
  final localFile = await resolveShareFile(imagePath);
  final local = localFile?.path ?? '';

  if (Platform.isAndroid) {
    try {
      final res = await waChannel.invokeMethod<String>('sendOrder', {
        'phone': phone.replaceAll(RegExp(r'[^0-9]'), ''),
        'message': message,
        if (local.isNotEmpty) 'imagePath': local,
      });
      if (res == 'ok_image' || res == 'ok_text') return res!;
      if (res == 'no_whatsapp') {
        if (context != null && context.mounted) {
          await openWhatsapp(phone, message, context);
        }
        return 'no_whatsapp';
      }
    } on MissingPluginException {
      // القناة الأصلية غير متاحة — نكمل بالطريقة الاحتياطية
    } catch (_) {
      // تجاهل ونكمل بالطريقة الاحتياطية
    }
  }

  if (local.isNotEmpty && context != null && context.mounted) {
    await shareImageWithText(context, local, message, subject: 'طلب من التطبيق');
    return 'fallback';
  }
  if (context != null && context.mounted) {
    await openWhatsapp(phone, message, context);
  } else {
    await Clipboard.setData(ClipboardData(text: message));
  }
  return 'fallback';
}
