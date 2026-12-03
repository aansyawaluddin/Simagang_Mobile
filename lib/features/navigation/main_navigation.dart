import 'package:flutter/material.dart';
import '../../shared/theme/app_theme.dart';
import '../attendance/pages/attendance_page.dart';
import '../attendance/pages/history_page.dart';
import '../logbook/pages/logbook_page.dart';
import '../micro_skill/pages/micro_skill_page.dart';
import '../profile/pages/profile_page.dart';
import '../sharing_session/pages/sharing_session_page.dart';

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
    const EditProfileScreen(),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(
        index: _selectedIndex,
        children: _screens,
      ),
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
  NavItem('Profil', Icons.person_outline_rounded, Icons.person_rounded, AppTone.profile),
];

class NavItem {
  final String label;
  final IconData icon;
  final IconData selectedIcon;
  final AppTone tone;

  const NavItem(this.label, this.icon, this.selectedIcon, this.tone);
}

/// Navigasi bawah bergaya menu sidebar web: tiap menu punya warna sendiri,
/// menu aktif berupa pil lembut dengan chip ikon terisi. Dipakai intern dan mentor.
class AppBottomNav extends StatelessWidget {
  final List<NavItem> items;
  final int selectedIndex;
  final ValueChanged<int> onTap;

  const AppBottomNav({super.key, required this.items, required this.selectedIndex, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: AppColors.surfaceContainerLowest,
        border: Border(top: BorderSide(color: AppColors.line)),
        boxShadow: [
          BoxShadow(color: Color(0x0A0F1E50), blurRadius: 20, offset: Offset(0, -6)),
        ],
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(6, 8, 6, 8),
          child: Row(
            children: [
              for (var i = 0; i < items.length; i++)
                Expanded(
                  child: _NavButton(
                    item: items[i],
                    selected: i == selectedIndex,
                    onTap: () => onTap(i),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _NavButton extends StatelessWidget {
  final NavItem item;
  final bool selected;
  final VoidCallback onTap;

  const _NavButton({required this.item, required this.selected, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final tone = item.tone;
    return Semantics(
      selected: selected,
      button: true,
      label: item.label,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          curve: Curves.easeOut,
          margin: const EdgeInsets.symmetric(horizontal: 2),
          padding: const EdgeInsets.symmetric(vertical: 6),
          decoration: BoxDecoration(
            color: selected ? tone.bg : Colors.transparent,
            borderRadius: BorderRadius.circular(14),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                width: 32,
                height: 32,
                decoration: BoxDecoration(
                  color: selected ? tone.icon : tone.bg,
                  borderRadius: BorderRadius.circular(10),
                  boxShadow: selected
                      ? [
                          BoxShadow(
                            color: tone.icon.withValues(alpha: 0.5),
                            blurRadius: 12,
                            offset: const Offset(0, 5),
                            spreadRadius: -5,
                          ),
                        ]
                      : null,
                ),
                child: Icon(
                  selected ? item.selectedIcon : item.icon,
                  size: 17,
                  color: selected ? Colors.white : tone.icon,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                item.label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 10.5,
                  fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
                  color: selected ? tone.fg : AppColors.outline,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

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
