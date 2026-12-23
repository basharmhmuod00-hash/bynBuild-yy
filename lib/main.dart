import 'dart:async';

import 'package:flutter/material.dart';

import 'screens/contact_screen.dart';
import 'screens/custom_request_screen.dart';
import 'screens/home_screen.dart';
import 'store.dart';
import 'theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await store.init();
  runApp(const HadiyaApp());
  // مزامنة المحتوى من السيرفر في الخلفية (بدون تعطيل الإقلاع).
  unawaited(store.syncRemote());
}

class HadiyaApp extends StatelessWidget {
  const HadiyaApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'متجر تـرف',
      debugShowCheckedModeBanner: false,
      theme: buildTheme(),
      builder: (context, child) => Directionality(
        textDirection: TextDirection.rtl,
        child: child ?? const SizedBox.shrink(),
      ),
      home: const RootShell(),
    );
  }
}

class RootShell extends StatefulWidget {
  const RootShell({super.key});

  @override
  State<RootShell> createState() => _RootShellState();
}

class _RootShellState extends State<RootShell> with WidgetsBindingObserver {
  int _index = 0;
  Timer? _syncTimer;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _syncTimer = Timer.periodic(
      const Duration(seconds: 60),
      (_) => store.syncRemote(),
    );
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      store.syncRemote();
    }
  }

  @override
  void dispose() {
    _syncTimer?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: store,
      builder: (context, _) {
        final tabs = <Widget>[
          const HomeScreen(),
          if (store.customOrderEnabled) const CustomRequestScreen(),
          const ContactScreen(),
        ];
        final dests = <NavigationDestination>[
          const NavigationDestination(
            icon: Icon(Icons.home_outlined),
            selectedIcon: Icon(Icons.home, color: kGoldLight),
            label: 'الرئيسية',
          ),
          if (store.customOrderEnabled)
            const NavigationDestination(
              icon: Icon(Icons.add_photo_alternate_outlined),
              selectedIcon: Icon(Icons.add_photo_alternate, color: kGoldLight),
              label: 'طلب خاص',
            ),
          const NavigationDestination(
            icon: Icon(Icons.support_agent_outlined),
            selectedIcon: Icon(Icons.support_agent, color: kGoldLight),
            label: 'تواصل',
          ),
        ];
        final idx = _index.clamp(0, tabs.length - 1);
        return Scaffold(
          body: IndexedStack(
            index: idx,
            children: tabs,
          ),
          bottomNavigationBar: Container(
            decoration: BoxDecoration(
              color: const Color(0xFF101017),
              border: Border(top: BorderSide(color: kGold.withOpacity(0.25))),
            ),
            child: NavigationBar(
              height: 68,
              backgroundColor: Colors.transparent,
              indicatorColor: kGold.withOpacity(0.18),
              selectedIndex: idx,
              labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
              onDestinationSelected: (i) => setState(() => _index = i),
              destinations: dests,
            ),
          ),
        );
      },
    );
  }
}
