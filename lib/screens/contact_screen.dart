import 'package:flutter/material.dart';

import '../store.dart';
import '../theme.dart';
import '../widgets/common.dart';

class ContactScreen extends StatelessWidget {
  const ContactScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: ListenableBuilder(
          listenable: store,
          builder: (context, _) {
            return ListView(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 30),
              children: [
                const Padding(
                  padding: EdgeInsets.only(bottom: 14),
                  child: Text(
                    'تواصل معنا',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.w800,
                      color: kGoldLight,
                    ),
                  ),
                ),
                _Card(
                  icon: Icons.chat,
                  title: 'واتساب المتجر',
                  subtitle: '+${store.whatsapp}',
                  buttonText: 'راسلنا على واتساب',
                  onTap: () => openWhatsapp(
                    store.whatsapp,
                    'السلام عليكم، بخصوص الهدايا',
                    context,
                  ),
                ),
                const SizedBox(height: 14),
                _Card(
                  icon: Icons.code,
                  title: 'تواصل مع المطور',
                  subtitle: 'واتساب: +${store.devWhatsapp}',
                  buttonText: 'واتساب المطور',
                  onTap: () => openWhatsapp(
                    store.devWhatsapp,
                    'السلام عليكم، بخصوص تطبيق الهدايا',
                    context,
                  ),
                ),
                const SizedBox(height: 14),
                _Card(
                  icon: Icons.camera_alt_outlined,
                  title: 'إنستغرام المطور',
                  subtitle: 'sjn5t',
                  buttonText: 'فتح الإنستغرام',
                  onTap: () => openLink(store.instagram, context),
                ),
                const SizedBox(height: 26),
                const Text(
                  'جميع الهدايا المعروضة في التطبيق يمكن طلبها مباشرة عبر واتساب مع تحديد الاسم والرقم والمدينة والموقع.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: Colors.white38, fontSize: 12, height: 1.6),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _Card extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final String buttonText;
  final VoidCallback onTap;

  const _Card({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.buttonText,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: goldBorderBox(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 46,
                height: 46,
                decoration: const BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: goldGradient,
                ),
                child: Icon(icon, color: const Color(0xFF1A1408)),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      style: const TextStyle(color: Colors.white60, fontSize: 13),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          SizedBox(
            width: double.infinity,
            height: 48,
            child: OutlinedButton(
              style: OutlinedButton.styleFrom(
                foregroundColor: kGoldLight,
                side: BorderSide(color: kGold.withOpacity(0.6)),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              onPressed: onTap,
              child: Text(
                buttonText,
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
