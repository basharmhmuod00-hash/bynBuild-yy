import 'package:flutter/material.dart';

import '../remote.dart';
import '../store.dart';
import '../theme.dart';

class UpdateBanner extends StatelessWidget {
  const UpdateBanner({super.key});

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: store,
      builder: (context, _) {
        if (!store.updateAvailable) return const SizedBox.shrink();
        final name = store.remoteVersionName.isEmpty
            ? ''
            : ' (${store.remoteVersionName})';
        return GestureDetector(
          onTap: () => showUpdateDialog(context),
          child: Container(
            margin: const EdgeInsets.fromLTRB(16, 6, 16, 4),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [Color(0xFF3A2E12), Color(0xFF221B0C)],
              ),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: kGold.withOpacity(0.55)),
            ),
            child: Row(
              children: [
                const Icon(Icons.system_update_alt, color: kGoldLight),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'يوجد تحديث جديد$name — اضغط للتحديث',
                    style: const TextStyle(
                      color: kGoldLight,
                      fontWeight: FontWeight.bold,
                      fontSize: 13,
                    ),
                  ),
                ),
                const Icon(Icons.chevron_left, color: kGoldLight),
              ],
            ),
          ),
        );
      },
    );
  }
}

Future<void> showUpdateDialog(BuildContext context) async {
  final notes = store.remoteReleaseNotes.trim();
  final ok = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      backgroundColor: kCard,
      title: const Text('تحديث جديد'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'إصدار ${store.remoteVersionName}',
            style: const TextStyle(
              color: kGoldLight,
              fontWeight: FontWeight.bold,
            ),
          ),
          if (notes.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(notes, style: const TextStyle(color: Colors.white70)),
          ],
          const SizedBox(height: 10),
          const Text(
            'سيتم تنزيل التحديث ثم تثبيته فوق النسخة الحالية.',
            style: TextStyle(color: Colors.white54, fontSize: 12),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(ctx, false),
          child: const Text('لاحقاً'),
        ),
        TextButton(
          onPressed: () => Navigator.pop(ctx, true),
          child: const Text(
            'تحميل وتثبيت',
            style: TextStyle(color: kGoldLight, fontWeight: FontWeight.bold),
          ),
        ),
      ],
    ),
  );
  if (ok != true) return;
  if (!context.mounted) return;
  await _downloadAndInstall(context);
}

Future<void> _downloadAndInstall(BuildContext context) async {
  final progress = ValueNotifier<double>(0);
  final navigator = Navigator.of(context, rootNavigator: true);
  var dialogShown = false;

  Future<void> closeDialog() async {
    if (dialogShown) {
      dialogShown = false;
      navigator.pop();
    }
  }

  showDialog<void>(
    context: context,
    barrierDismissible: false,
    builder: (_) => AlertDialog(
      backgroundColor: kCard,
      title: const Text('جاري تنزيل التحديث'),
      content: ValueListenableBuilder<double>(
        valueListenable: progress,
        builder: (context, v, _) {
          final pct = (v * 100).clamp(0, 100).toStringAsFixed(0);
          return Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              LinearProgressIndicator(
                value: v <= 0 ? null : v,
                color: kGold,
                backgroundColor: const Color(0xFF2A2A36),
              ),
              const SizedBox(height: 10),
              Text('$pct%', style: const TextStyle(color: Colors.white70)),
            ],
          );
        },
      ),
    ),
  );
  dialogShown = true;

  final path = await remoteDownloadApk(
    store.remoteApkUrl,
    onProgress: (received, total) {
      if (total > 0) {
        progress.value = received / total;
      }
    },
  );
  await closeDialog();

  if (path == null) {
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('تعذّر تنزيل التحديث — تحقق من الإنترنت وحاول مرة ثانية')),
      );
    }
    return;
  }

  final ok = await remoteInstallApk(path);
  if (!ok && context.mounted) {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('اسمح للتطبيق بتثبيت التطبيقات ثم أعد المحاولة'),
      ),
    );
  }
}
