#!/usr/bin/env python3
"""تعديل أندرويد بعد flutter create:
- إذن الإنترنت + استعلامات واتساب + اسم التطبيق
- FileProvider لمشاركة الصور
- MainActivity بكود أصلي لإرسال الطلب مباشرة لمحادثة واتساب المتجر (صورة + كلام)
- ربط لوحة الإدارة بجهاز المالك (قراءة ANDROID_ID)
- إيقاف lint على نسخة الإصدار
"""
import pathlib
import re
import sys

ROOT = pathlib.Path('.')


def patch_manifest():
    manifest = ROOT / 'android/app/src/main/AndroidManifest.xml'
    if not manifest.exists():
        print('AndroidManifest.xml not found - run flutter create first')
        sys.exit(1)

    s = manifest.read_text(encoding='utf-8')

    if 'android.permission.INTERNET' not in s:
        s = s.replace(
            '<application',
            '<uses-permission android:name="android.permission.INTERNET"/>\n    <application',
            1,
        )

    packages = ''
    for pkg in ('com.whatsapp', 'com.whatsapp.w4b'):
        packages += '        <package android:name="%s" />\n' % pkg

    if '<queries>' not in s:
        queries = (
            '    <queries>\n'
            '        <intent>\n'
            '            <action android:name="android.intent.action.VIEW" />\n'
            '            <data android:scheme="https" />\n'
            '        </intent>\n'
            '        <intent>\n'
            '            <action android:name="android.intent.action.VIEW" />\n'
            '            <data android:scheme="http" />\n'
            '        </intent>\n'
            '        <intent>\n'
            '            <action android:name="android.intent.action.VIEW" />\n'
            '            <data android:scheme="whatsapp" />\n'
            '        </intent>\n'
            + packages +
            '    </queries>\n'
        )
        s = s.replace('    <application', queries + '    <application', 1)
    elif 'com.whatsapp' not in s:
        s = s.replace('</queries>', packages + '    </queries>', 1)

    if 'hlfiles' not in s:
        provider = (
            '        <provider\n'
            '            android:name="androidx.core.content.FileProvider"\n'
            '            android:authorities="${applicationId}.hlfiles"\n'
            '            android:exported="false"\n'
            '            android:grantUriPermissions="true">\n'
            '            <meta-data\n'
            '                android:name="android.support.FILE_PROVIDER_PATHS"\n'
            '                android:resource="@xml/hl_file_paths" />\n'
            '        </provider>\n'
            '    </application>'
        )
        s = s.replace('    </application>', provider, 1)

    s = re.sub(r'android:label="[^"]*"', 'android:label="هدايا فخمة"', s, count=1)
    manifest.write_text(s, encoding='utf-8')
    print('AndroidManifest patched OK')


def patch_file_paths():
    res = ROOT / 'android/app/src/main/res/xml'
    res.mkdir(parents=True, exist_ok=True)
    (res / 'hl_file_paths.xml').write_text(
        '<?xml version="1.0" encoding="utf-8"?>\n'
        '<paths xmlns:android="http://schemas.android.com/apk/res/android">\n'
        '    <cache-path name="hl_cache" path="." />\n'
        '    <files-path name="hl_files" path="." />\n'
        '    <external-path name="hl_ext" path="." />\n'
        '</paths>\n',
        encoding='utf-8',
    )
    print('file_paths.xml OK')


PACKAGE_RE = re.compile(r'^\s*package\s+([A-Za-z0-9_.]+)', re.M)
NS_RE = re.compile(r'(?:namespace|applicationId)\s*=?\s*["\']([A-Za-z0-9_.]+)["\']')


def detect_package():
    main_dir = ROOT / 'android/app/src/main'
    for f in list(main_dir.rglob('MainActivity.kt')) + list(main_dir.rglob('MainActivity.java')):
        m = PACKAGE_RE.search(f.read_text(encoding='utf-8', errors='ignore'))
        if m:
            return m.group(1), f
    for name in ('android/app/build.gradle.kts', 'android/app/build.gradle'):
        g = ROOT / name
        if g.exists():
            m = NS_RE.search(g.read_text(encoding='utf-8', errors='ignore'))
            if m:
                return m.group(1), None
    return 'com.example.hadiya_lux', None


MAIN_ACTIVITY_TEMPLATE = r'''package {pkg}

import android.content.Intent
import android.content.pm.PackageManager
import android.net.Uri
import android.os.Build
import android.provider.Settings
import androidx.core.content.FileProvider
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.File
import java.net.URLEncoder

class MainActivity : FlutterActivity() {{
    private val channelName = "hadiya_lux/whatsapp"

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {{
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, channelName)
            .setMethodCallHandler {{ call, result ->
                when (call.method) {{
                    "deviceId" -> result.success(deviceId())
                    "sendOrder" -> {{
                        val phone = call.argument<String>("phone") ?: ""
                        val message = call.argument<String>("message") ?: ""
                        val imagePath = call.argument<String>("imagePath")
                        result.success(sendOrder(phone, message, imagePath))
                    }}
                    else -> result.notImplemented()
                }}
            }}
    }}

    private fun deviceId(): String {{
        return try {{
            Settings.Secure.getString(contentResolver, Settings.Secure.ANDROID_ID) ?: ""
        }} catch (e: Exception) {{
            ""
        }}
    }}

    private fun isInstalled(pkg: String): Boolean {{
        return try {{
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {{
                packageManager.getPackageInfo(pkg, PackageManager.PackageInfoFlags.of(0))
            }} else {{
                @Suppress("DEPRECATION")
                packageManager.getPackageInfo(pkg, 0)
            }}
            true
        }} catch (e: Exception) {{
            false
        }}
    }}

    private fun sendOrder(phone: String, message: String, imagePath: String?): String {{
        val digits = phone.filter {{ it.isDigit() }}
        if (digits.isEmpty()) return "failed"
        val pkgs = listOf("com.whatsapp", "com.whatsapp.w4b").filter {{ isInstalled(it) }}
        if (pkgs.isEmpty()) return "no_whatsapp"
        val jid = digits + "@s.whatsapp.net"
        val img = imagePath?.let {{ File(it) }}?.takeIf {{ it.exists() && it.length() > 0 }}
        for (pkg in pkgs) {{
            try {{
                if (img != null) {{
                    val uri = FileProvider.getUriForFile(this, packageName + ".hlfiles", img)
                    val intent = Intent(Intent.ACTION_SEND).apply {{
                        type = "image/*"
                        putExtra(Intent.EXTRA_STREAM, uri)
                        putExtra(Intent.EXTRA_TEXT, message)
                        putExtra("jid", jid)
                        setPackage(pkg)
                        addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION)
                    }}
                    startActivity(intent)
                    return "ok_image"
                }} else {{
                    val encoded = URLEncoder.encode(message, "UTF-8")
                    val uri = Uri.parse("https://wa.me/" + digits + "?text=" + encoded)
                    val intent = Intent(Intent.ACTION_VIEW, uri).apply {{
                        setPackage(pkg)
                        addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                    }}
                    startActivity(intent)
                    return "ok_text"
                }}
            }} catch (e: Exception) {{
                // نجرّب الحزمة التالية
            }}
        }}
        return "failed"
    }}
}}
'''


def patch_main_activity():
    pkg, found = detect_package()
    base = ROOT / 'android/app/src/main/kotlin'
    target = base.joinpath(*pkg.split('.')) / 'MainActivity.kt'
    target.parent.mkdir(parents=True, exist_ok=True)
    if found is not None and found.suffix == '.java' and found.exists():
        found.unlink()
    target.write_text(MAIN_ACTIVITY_TEMPLATE.format(pkg=pkg), encoding='utf-8')
    print('MainActivity.kt written ->', target)


def patch_gradle():
    for name in ('android/app/build.gradle.kts', 'android/app/build.gradle'):
        f = ROOT / name
        if not f.exists():
            continue
        g = f.read_text(encoding='utf-8')
        if 'checkReleaseBuilds' not in g:
            if name.endswith('.kts'):
                block = '\n    lint {\n        checkReleaseBuilds = false\n        abortOnError = false\n    }\n'
            else:
                block = '\n    lint {\n        checkReleaseBuilds false\n        abortOnError false\n    }\n'
            g = g.replace('android {', 'android {' + block, 1)
        if 'androidx.core:core-ktx' not in g:
            if name.endswith('.kts'):
                dep = '\n    implementation("androidx.core:core-ktx:1.13.1")\n'
            else:
                dep = "\n    implementation 'androidx.core:core-ktx:1.13.1'\n"
            if re.search(r'dependencies\s*\{', g):
                g = re.sub(r'dependencies\s*\{', lambda m: m.group(0) + dep, g, count=1)
            else:
                g = g.rstrip() + '\n\ndependencies {' + dep + '}\n'
        f.write_text(g, encoding='utf-8')
        print('gradle patched OK ->', name)


if __name__ == '__main__':
    patch_manifest()
    patch_file_paths()
    patch_main_activity()
    patch_gradle()
    print('ALL ANDROID PATCHES OK')
