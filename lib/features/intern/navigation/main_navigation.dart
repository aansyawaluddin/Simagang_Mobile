import 'package:flutter/material.dart';
import '../../../shared/theme/app_theme.dart';
import '../../../shared/widgets/app_bottom_nav.dart';
import '../../public_chat/widgets/public_chat_button.dart';
import '../attendance/pages/attendance_page.dart';
import '../attendance/pages/history_page.dart';
import '../logbook/pages/logbook_page.dart';
import '../micro_skill/pages/micro_skill_page.dart';
import '../sharing_session/pages/sharing_session_page.dart';
import '../../workspace/pages/workspace_list_page.dart';
import '../../workspace/widgets/ws_widgets.dart';

class MainNavigation extends StatefulWidget {
  const MainNavigation({super.key});

  @override
  State<MainNavigation> createState() => _MainNavigationState();
}

class _MainNavigationState extends State<MainNavigation> {
  int _selectedIndex = 0;

  late final List<Widget> _screens = [
    DashboardScreen(onNavigate: (index) => setState(() => _selectedIndex = index)),
    HistoryScreen(onNavigate: (index) => setState(() => _selectedIndex = index)),
    const LogbookPage(),
    const MicroSkillPage(),
    const SharingSessionPage(),
    const WorkspaceListPage(),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(
        index: _selectedIndex,
        children: _screens,
      ),
      floatingActionButton: const PublicChatButton(),
      bottomNavigationBar: AppBottomNav(
        items: _items,
        selectedIndex: _selectedIndex,
        onTap: (index) => setState(() => _selectedIndex = index),
      ),
    );
  }
}

/// Menu navigasi bawah intern.
const List<NavItem> _items = [
  NavItem('Dashboard', Icons.space_dashboard_outlined, Icons.space_dashboard_rounded, AppTone.dashboard),
  NavItem('Absensi', Icons.event_available_outlined, Icons.event_available_rounded, AppTone.attendance),
  NavItem('Logbook', Icons.menu_book_outlined, Icons.menu_book_rounded, AppTone.logbook),
  NavItem('Mikro Skill', Icons.workspace_premium_outlined, Icons.workspace_premium_rounded, AppTone.microSkill),
  NavItem('Sharing', Icons.forum_outlined, Icons.forum_rounded, AppTone.sharing),
  NavItem('Workspace', Icons.workspaces_outline, Icons.workspaces_rounded, wsTone),
];

class PlaceholderScreen extends StatelessWidget {
  final String title;
  final IconData icon;

  const PlaceholderScreen({super.key, required this.title, required this.icon});

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Scaffold(
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: AppColors.primary.withValues(alpha: 0.05),
                shape: BoxShape.circle,
              ),
              child: Icon(icon, size: 64, color: AppColors.primary),
            ),
            const SizedBox(height: 16),
            Text(title, style: textTheme.headlineMedium),
            const SizedBox(height: 8),
            Text(
              'Halaman ini sedang dalam pengembangan.',
              style: textTheme.bodyMedium?.copyWith(color: AppColors.outline),
            ),
          ],
        ),
      ),
    );
  }
}
