import 'package:flutter/material.dart';
import '../../../shared/widgets/app_bottom_nav.dart';
import '../../public_chat/widgets/public_chat_button.dart';
import '../../workspace/pages/workspace_list_page.dart';
import '../../workspace/widgets/ws_widgets.dart';
import '../widgets/mentor_widgets.dart';
import 'mentor_attendance_page.dart';
import 'mentor_dashboard_page.dart';
import 'mentor_intern_page.dart';
import 'mentor_logbook_page.dart';
import 'mentor_micro_skill_page.dart';

/// Navigasi utama akun mentor. Laporan akhir dibuka dari dashboard dan detail peserta.
class MentorNavigation extends StatefulWidget {
  const MentorNavigation({super.key});

  static const int dashboardTab = 0;
  static const int internTab = 1;
  static const int attendanceTab = 2;
  static const int logbookTab = 3;
  static const int microSkillTab = 4;
  static const int workspaceTab = 5;

  @override
  State<MentorNavigation> createState() => _MentorNavigationState();
}

class _MentorNavigationState extends State<MentorNavigation> {
  int _selectedIndex = 0;

  static const List<NavItem> _items = [
    NavItem('Dashboard', Icons.space_dashboard_outlined, Icons.space_dashboard_rounded, MentorTone.dashboard),
    NavItem('Bimbingan', Icons.groups_outlined, Icons.groups_rounded, MentorTone.intern),
    NavItem('Absensi', Icons.event_available_outlined, Icons.event_available_rounded, MentorTone.attendance),
    NavItem('Logbook', Icons.menu_book_outlined, Icons.menu_book_rounded, MentorTone.logbook),
    NavItem('Mikro Skill', Icons.workspace_premium_outlined, Icons.workspace_premium_rounded, MentorTone.microSkill),
    NavItem('Workspace', Icons.workspaces_outline, Icons.workspaces_rounded, wsTone),
  ];

  void _go(int index) => setState(() => _selectedIndex = index);

  late final List<Widget> _screens = [
    MentorDashboardPage(onNavigate: _go),
    MentorInternPage(onNavigate: _go),
    MentorAttendancePage(onNavigate: _go),
    MentorLogbookPage(onNavigate: _go),
    MentorMicroSkillPage(onNavigate: _go),
    const WorkspaceListPage(),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(index: _selectedIndex, children: _screens),
      floatingActionButton: const PublicChatButton(),
      bottomNavigationBar: AppBottomNav(items: _items, selectedIndex: _selectedIndex, onTap: _go),
    );
  }
}
