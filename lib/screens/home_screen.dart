import 'package:flutter/material.dart';

import '../directory/directory_screen.dart';
import '../theme.dart';
import 'library_screen.dart';
import 'my_plan_screen.dart';
import 'plans_screen.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  /// التبويب المفتوح: 0 خطتي، 1 الخطط، 2 التمارين، 3 الدليل.
  static final tab = ValueNotifier<int>(0);

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<int>(
      valueListenable: tab,
      builder: (context, i, _) => Scaffold(
        body: SpaceBackground(
          child: IndexedStack(
            index: i,
            children: const [
              MyPlanTab(),
              PlansTab(),
              LibraryScreen(),
              DirectoryTab(),
            ],
          ),
        ),
        bottomNavigationBar: NavigationBar(
          selectedIndex: i,
          onDestinationSelected: (v) => tab.value = v,
          backgroundColor: const Color(0xFF14101F),
          indicatorColor: AppColors.purple.withValues(alpha: 0.45),
          destinations: const [
            NavigationDestination(
                icon: Icon(Icons.today_outlined),
                selectedIcon: Icon(Icons.today),
                label: 'خطتي'),
            NavigationDestination(
                icon: Icon(Icons.auto_awesome_outlined),
                selectedIcon: Icon(Icons.auto_awesome),
                label: 'الخطط'),
            NavigationDestination(
                icon: Icon(Icons.fitness_center),
                selectedIcon: Icon(Icons.fitness_center),
                label: 'التمارين'),
            NavigationDestination(
                icon: Icon(Icons.storefront_outlined),
                selectedIcon: Icon(Icons.storefront),
                label: 'الدليل'),
          ],
        ),
      ),
    );
  }
}
