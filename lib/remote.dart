import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

/// خدمة المزامنة: محتوى التطبيق (الهدايا + الإعدادات) والتحديثات.
const String kRemoteBase = 'https://hadiyalux-sync-q7m2.web.zaka.live';
const String kAdminPin = '773331';

/// إصدار التطبيق الحالي (يجب أن يوازي version في pubspec.yaml).
const String kAppVersionName = '1.4.0';
const int kAppVersionCode = 5;

const MethodChannel _channel = MethodChannel('hadiya_lux/whatsapp');

const String _ua =
    'Mozilla/5.0 (Linux; Android 13; Pixel 7) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/120.0.0.0 Mobile Safari/537.36';

HttpClient _client() {
  final c = HttpClient();
  c.connectionTimeout = const Duration(seconds: 15);
  return c;
}

/// يجلب سجل الإعدادات (أحدث سجل) من السيرفر، أو null عند الفشل.
Future<Map<String, dynamic>?> remoteFetchConfig() async {
  final c = _client();
  try {
    final uri = Uri.parse(
      '$kRemoteBase/api/collections/config/records?perPage=1&sort=-updated',
    );
    final req = await c.getUrl(uri);
    req.headers.set(HttpHeaders.userAgentHeader, _ua);
    final res = await req.close().timeout(const Duration(seconds: 20));
    final body = await res.transform(utf8.decoder).join();
    if (res.statusCode != 200) return null;
    final data = jsonDecode(body);
    final items = (data['items'] as List?) ?? const [];
    if (items.isEmpty) return null;
    return Map<String, dynamic>.from(items.first as Map);
  } catch (_) {
    return null;
  } finally {
    c.close(force: true);
  }
}

/// ينشر نسخة جديدة من المحتوى (الهدايا + الإعدادات) لكل المستخدمين.
Future<bool> remotePublish(Map<String, dynamic> fields) async {
  final cfg = await remoteFetchConfig();
  if (cfg == null) return false;
  final id = '${cfg['id'] ?? ''}';
  if (id.isEmpty) return false;
  final c = _client();
  try {
    final uri = Uri.parse('$kRemoteBase/api/collections/config/records/$id');
    final req = await c.patchUrl(uri);
    req.headers.set(HttpHeaders.userAgentHeader, _ua);
    req.headers.set(HttpHeaders.contentTypeHeader, 'application/json');
    final payload = Map<String, dynamic>.from(fields);
    payload['pin'] = kAdminPin;
    req.add(utf8.encode(jsonEncode(payload)));
    final res = await req.close().timeout(const Duration(seconds: 30));
    await res.drain<void>();
    return res.statusCode >= 200 && res.statusCode < 300;
  } catch (_) {
    return false;
  } finally {
    c.close(force: true);
  }
}

/// يرفع صورة إلى السيرفر ويعيد رابطها العام، أو null عند الفشل.
Future<String?> remoteUploadImage(File file) async {
  if (!file.existsSync()) return null;
  final c = _client();
  try {
    final bytes = await file.readAsBytes();
    if (bytes.isEmpty) return null;
    final ext = p.extension(file.path).toLowerCase();
    final name = 'img_${DateTime.now().millisecondsSinceEpoch}$ext';
    final boundary = '----hadiyalux${DateTime.now().microsecondsSinceEpoch}';
    final head =
        '--$boundary\r\n'
        'Content-Disposition: form-data; name="pin"\r\n\r\n'
        '$kAdminPin\r\n'
        '--$boundary\r\n'
        'Content-Disposition: form-data; name="image"; filename="$name"\r\n'
        'Content-Type: image/jpeg\r\n\r\n';
    final tail = '\r\n--$boundary--\r\n';

    final uri = Uri.parse('$kRemoteBase/api/collections/media/records');
    final req = await c.postUrl(uri);
    req.headers.set(HttpHeaders.userAgentHeader, _ua);
    req.headers.set(
      HttpHeaders.contentTypeHeader,
      'multipart/form-data; boundary=$boundary',
    );
    req.add(utf8.encode(head));
    req.add(bytes);
    req.add(utf8.encode(tail));
    final res = await req.close().timeout(const Duration(seconds: 60));
    final body = await res.transform(utf8.decoder).join();
    if (res.statusCode < 200 || res.statusCode >= 300) return null;
    final data = jsonDecode(body) as Map<String, dynamic>;
    final id = '${data['id'] ?? ''}';
    var fileName = '';
    final img = data['image'];
    if (img is String && img.isNotEmpty) {
      fileName = img;
    } else if (img is List && img.isNotEmpty) {
      fileName = '${img.first}';
    }
    if (id.isEmpty || fileName.isEmpty) return null;
    return '$kRemoteBase/api/files/media/$id/$fileName';
  } catch (_) {
    return null;
  } finally {
    c.close(force: true);
  }
}

/// رابط ملف مرفق بحقل في سجل (مثل ملف الـAPK في سجل الإعدادات).
String remoteFileUrl(String recordId, dynamic fileField) {
  var name = '';
  if (fileField is String) {
    name = fileField;
  } else if (fileField is List && fileField.isNotEmpty) {
    name = '${fileField.first}';
  }
  if (name.isEmpty || recordId.isEmpty) return '';
  return '$kRemoteBase/api/files/config/$recordId/$name';
}

/// ينزّل ملف التحديث (APK) إلى مجلد مؤقت ويعيد مساره، أو null عند الفشل.
Future<String?> remoteDownloadApk(
  String url, {
  void Function(int received, int total)? onProgress,
}) async {
  if (url.isEmpty) return null;
  final c = _client();
  try {
    final uri = Uri.parse(url);
    final req = await c.getUrl(uri);
    req.headers.set(HttpHeaders.userAgentHeader, _ua);
    final res = await req.close().timeout(const Duration(seconds: 30));
    if (res.statusCode != 200) return null;
    final total = res.contentLength;
    final dir = await getTemporaryDirectory();
    final file = File(p.join(dir.path, 'hadiyalux_update.apk'));
    if (file.existsSync()) file.deleteSync();
    final sink = file.openWrite();
    var received = 0;
    await for (final chunk in res) {
      sink.add(chunk);
      received += chunk.length;
      if (onProgress != null) onProgress(received, total);
    }
    await sink.flush();
    await sink.close();
    if (received < 1000) return null;
    return file.path;
  } catch (_) {
    return null;
  } finally {
    c.close(force: true);
  }
}

/// يفتح شاشة تثبيت الـAPK المنزّل.
Future<bool> remoteInstallApk(String path) async {
  try {
    final r = await _channel.invokeMethod<String>('installApk', {'path': path});
    return r == 'ok' || r == 'need_permission';
  } catch (_) {
    return false;
  }
}
