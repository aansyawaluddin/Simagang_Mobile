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
      bottomNavigationBar: Container(
        height: 80 + MediaQuery.of(context).padding.bottom,
        decoration: const BoxDecoration(
          color: AppColors.surfaceContainerLowest,
          boxShadow: [
            BoxShadow(
              color: Color(0x0D000000), // rgba(0,0,0,0.05)
              blurRadius: 20,
              offset: Offset(0, -4),
            ),
          ],
        ),
        child: SafeArea(
          child: _NavBarContent(
            selectedIndex: _selectedIndex,
            onTap: (index) => setState(() => _selectedIndex = index),
          ),
        ),
      ),
    );
  }
}

class _NavBarContent extends StatefulWidget {
  final int selectedIndex;
  final ValueChanged<int> onTap;

  const _NavBarContent({required this.selectedIndex, required this.onTap});

  @override
  State<_NavBarContent> createState() => _NavBarContentState();
}

class _NavBarContentState extends State<_NavBarContent> {
  final ScrollController _scrollController = ScrollController();
  bool _showRightIndicator = true;
  bool _showLeftIndicator = false;

  static const List<Map<String, dynamic>> destinations = [
    {'label': 'Dashboard', 'icon': Icons.dashboard_outlined, 'selectedIcon': Icons.dashboard},
    {'label': 'History', 'icon': Icons.history_outlined, 'selectedIcon': Icons.history},
    {'label': 'Logbook', 'icon': Icons.menu_book_outlined, 'selectedIcon': Icons.menu_book},
    {'label': 'Micro Skill', 'icon': Icons.psychology_outlined, 'selectedIcon': Icons.psychology},
    {'label': 'Sharing', 'icon': Icons.co_present_outlined, 'selectedIcon': Icons.co_present},
    {'label': 'Profile', 'icon': Icons.person_outline, 'selectedIcon': Icons.person},
  ];

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
  }

  @override
  void dispose() {
    _scrollController.removeListener(_onScroll);
    _scrollController.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (!_scrollController.hasClients) return;
    final maxScroll = _scrollController.position.maxScrollExtent;
    final currentScroll = _scrollController.offset;

    setState(() {
      _showRightIndicator = currentScroll < maxScroll - 10;
      _showLeftIndicator = currentScroll > 10;
    });
  }

  @override
  Widget build(BuildContext context) {
    final itemWidth = MediaQuery.of(context).size.width / 4.5;

    return Stack(
      children: [
        // Scrollable navbar items
        ListView.builder(
          controller: _scrollController,
          scrollDirection: Axis.horizontal,
          physics: const BouncingScrollPhysics(),
          itemCount: destinations.length,
          itemBuilder: (context, index) {
            final isSelected = widget.selectedIndex == index;
            final dest = destinations[index];

            return InkWell(
              onTap: () => widget.onTap(index),
              child: SizedBox(
                width: itemWidth,
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                      decoration: BoxDecoration(
                        color: isSelected ? AppColors.primary.withOpacity(0.1) : Colors.transparent,
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Icon(
                        isSelected ? dest['selectedIcon'] as IconData : dest['icon'] as IconData,
                        color: isSelected ? AppColors.primary : AppColors.outline,
                        size: 22,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      dest['label'] as String,
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: isSelected ? FontWeight.w600 : FontWeight.w500,
                        color: isSelected ? AppColors.primary : AppColors.outline,
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
            );
          },
        ),

        // Fade gradient kanan + ikon panah
        if (_showRightIndicator)
          Positioned(
            right: 0,
            top: 0,
            bottom: 0,
            child: IgnorePointer(
              child: Container(
                width: 36,
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.centerLeft,
                    end: Alignment.centerRight,
                    colors: [
                      AppColors.surfaceContainerLowest.withOpacity(0.0),
                      AppColors.surfaceContainerLowest.withOpacity(0.9),
                    ],
                  ),
                ),
                child: const Center(
                  child: Icon(
                    Icons.chevron_right_rounded,
                    color: AppColors.outline,
                    size: 20,
                  ),
                ),
              ),
            ),
          ),

        // Fade gradient kiri
        if (_showLeftIndicator)
          Positioned(
            left: 0,
            top: 0,
            bottom: 0,
            child: IgnorePointer(
              child: Container(
                width: 36,
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.centerRight,
                    end: Alignment.centerLeft,
                    colors: [
                      AppColors.surfaceContainerLowest.withOpacity(0.0),
                      AppColors.surfaceContainerLowest.withOpacity(0.9),
                    ],
                  ),
                ),
                child: const Center(
                  child: Icon(
                    Icons.chevron_left_rounded,
                    color: AppColors.outline,
                    size: 20,
                  ),
                ),
              ),
            ),
          ),
      ],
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
