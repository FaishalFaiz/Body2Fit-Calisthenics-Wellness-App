import 'package:flutter/material.dart';

import '../widgets/bottom_nav_bar.dart';
import 'activity_screen.dart';
import 'dashboard_screen.dart';
import 'exercise_catalog_screen.dart';
import 'profile_screen.dart';

/// Shell utama dengan 4 tab: Beranda, Latihan, Aktivitas, dan Profil.
/// Setiap tab mempertahankan state-nya melalui [IndexedStack].
class MainShell extends StatefulWidget {
  const MainShell({super.key});

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  int _index = 0;

  void _select(int index) {
    if (index == _index) return;
    FocusScope.of(context).unfocus();
    setState(() => _index = index);
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: _index == 0,
      onPopInvokedWithResult: (bool didPop, Object? result) {
        if (!didPop && _index != 0) _select(0);
      },
      child: Scaffold(
        body: IndexedStack(
          index: _index,
          children: <Widget>[
            DashboardScreen(onOpenTab: _select),
            const ExerciseCatalogScreen(),
            const ActivityScreen(),
            const ProfileScreen(),
          ],
        ),
        bottomNavigationBar: AppBottomNavBar(
          currentIndex: _index,
          onSelected: _select,
        ),
      ),
    );
  }
}
