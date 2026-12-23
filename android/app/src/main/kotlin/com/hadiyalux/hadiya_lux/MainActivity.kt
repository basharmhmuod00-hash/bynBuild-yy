package com.hadiyalux.hadiya_lux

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

class MainActivity : FlutterActivity() {
    private val channelName = "hadiya_lux/whatsapp"

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, channelName)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "deviceId" -> result.success(deviceId())
                    "sendOrder" -> {
                        val phone = call.argument<String>("phone") ?: ""
                        val message = call.argument<String>("message") ?: ""
                        val imagePath = call.argument<String>("imagePath")
                        result.success(sendOrder(phone, message, imagePath))
                    }
                    "installApk" -> {
                        val path = call.argument<String>("path") ?: ""
                        result.success(installApk(path))
                    }
                    else -> result.notImplemented()
                }
            }
    }

    private fun deviceId(): String {
        return try {
            Settings.Secure.getString(contentResolver, Settings.Secure.ANDROID_ID) ?: ""
        } catch (e: Exception) {
            ""
        }
    }

    private fun isInstalled(pkg: String): Boolean {
        return try {
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
                packageManager.getPackageInfo(pkg, PackageManager.PackageInfoFlags.of(0))
            } else {
                @Suppress("DEPRECATION")
                packageManager.getPackageInfo(pkg, 0)
            }
            true
        } catch (e: Exception) {
            false
        }
    }

    private fun installApk(path: String): String {
        return try {
            val f = File(path)
            if (!f.exists() || f.length() <= 0) return "failed"
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O &&
                !packageManager.canRequestPackageInstalls()
            ) {
                val settingsIntent = Intent(
                    Settings.ACTION_MANAGE_UNKNOWN_APP_SOURCES,
                    Uri.parse("package:" + packageName)
                ).apply { addFlags(Intent.FLAG_ACTIVITY_NEW_TASK) }
                startActivity(settingsIntent)
                return "need_permission"
            }
            val uri = FileProvider.getUriForFile(this, packageName + ".hlfiles", f)
            val intent = Intent(Intent.ACTION_VIEW).apply {
                setDataAndType(uri, "application/vnd.android.package-archive")
                addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION)
                addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
            }
            startActivity(intent)
            "ok"
        } catch (e: Exception) {
            "failed"
        }
    }

    private fun sendOrder(phone: String, message: String, imagePath: String?): String {
        val digits = phone.filter { it.isDigit() }
        if (digits.isEmpty()) return "failed"
        val pkgs = listOf("com.whatsapp", "com.whatsapp.w4b").filter { isInstalled(it) }
        if (pkgs.isEmpty()) return "no_whatsapp"
        val jid = digits + "@s.whatsapp.net"
        val img = imagePath?.let { File(it) }?.takeIf { it.exists() && it.length() > 0 }
        for (pkg in pkgs) {
            try {
                if (img != null) {
                    val uri = FileProvider.getUriForFile(this, packageName + ".hlfiles", img)
                    val intent = Intent(Intent.ACTION_SEND).apply {
                        type = "image/*"
                        putExtra(Intent.EXTRA_STREAM, uri)
                        putExtra(Intent.EXTRA_TEXT, message)
                        putExtra("jid", jid)
                        setPackage(pkg)
                        addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION)
                    }
                    startActivity(intent)
                    return "ok_image"
                } else {
                    val encoded = URLEncoder.encode(message, "UTF-8")
                    val uri = Uri.parse("https://wa.me/" + digits + "?text=" + encoded)
                    val intent = Intent(Intent.ACTION_VIEW, uri).apply {
                        setPackage(pkg)
                        addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                    }
                    startActivity(intent)
                    return "ok_text"
                }
            } catch (e: Exception) {
                // try next package
            }
        }
        return "failed"
    }
}
