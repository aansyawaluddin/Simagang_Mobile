import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../../../shared/theme/app_theme.dart';
import '../../../shared/utils/date_formatter.dart';
import '../../../shared/widgets/m_ui.dart';
import '../../auth/providers/auth_provider.dart';
import '../providers/mentor_providers.dart';
import '../widgets/mentor_widgets.dart';
import 'mentor_intern_detail_page.dart';
import 'mentor_logbook_detail_page.dart';
import 'mentor_micro_skill_page.dart';
import 'mentor_navigation.dart';
import 'mentor_report_page.dart';

class MentorDashboardPage extends StatefulWidget {
  final ValueChanged<int> onNavigate;
  const MentorDashboardPage({super.key, required this.onNavigate});

  @override
  State<MentorDashboardPage> createState() => _MentorDashboardPageState();
}

class _MentorDashboardPageState extends State<MentorDashboardPage> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => context.read<MentorDashboardProvider>().fetch());
  }

  int _n(Map<String, dynamic> stats, String key) => int.tryParse(stats[key]?.toString() ?? '') ?? 0;

  void _openPendingLogbooks() {
    context.read<MentorLogbookProvider>().clearFilters(keep: {'approval': 'pending'});
    widget.onNavigate(MentorNavigation.logbookTab);
  }

  void _openTodayAttendance() {
    final today = DateFormat('yyyy-MM-dd').format(DateTime.now());
    context.read<MentorAttendanceProvider>().clearFilters(keep: {'date_from': today, 'date_to': today});
    widget.onNavigate(MentorNavigation.attendanceTab);
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final dash = context.watch<MentorDashboardProvider>();
    final data = dash.data;
    final stats = dash.stats;
    final mentor = Map<String, dynamic>.from(data?['mentor'] as Map? ?? const {});

    final active = _n(stats, 'active_interns');
    final present = _n(stats, 'present_today');
    final leave = _n(stats, 'leave_today');
    final absent = _n(stats, 'absent_today');
    final pending = _n(stats, 'logbook_pending');

    return Scaffold(
      appBar: mentorTabAppBar(context, onProfile: () => widget.onNavigate(MentorNavigation.profileTab)),
      body: RefreshIndicator(
        onRefresh: dash.fetch,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(parent: BouncingScrollPhysics()),
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
          children: [
            MHero(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  MBadge(
                    text: DateFormat('EEEE, dd MMMM yyyy', 'id').format(DateTime.now()),
                    icon: Icons.calendar_today_rounded,
                    background: Colors.white,
                    foreground: AppColors.primaryDark,
                  ),
                  const SizedBox(height: 12),
                  Text(
                    'Halo, ${mentor['name'] ?? auth.user?['name'] ?? 'Mentor'} 👋',
                    style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: Color(0xFF0F172A)),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    mentor['position']?.toString().isNotEmpty == true
                        ? '${mentor['position']} · Pantau perkembangan anak bimbingan Anda.'
                        : 'Pantau perkembangan anak bimbingan Anda hari ini.',
                    style: const TextStyle(fontSize: 12.5, color: AppColors.heroSub, height: 1.4),
                  ),
                  if (data?['is_holiday'] == true) ...[
                    const SizedBox(height: 12),
                    MBadge.tone(
                      'Hari libur${data?['holiday_name'] != null ? ': ${data!['holiday_name']}' : ''}',
                      AppTone.rose,
                      icon: Icons.beach_access_rounded,
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 16),
            if (dash.error != null && data == null)
              MEmpty(
                icon: Icons.cloud_off_rounded,
                title: 'Gagal memuat dashboard',
                subtitle: dash.error,
                action: OutlinedButton.icon(
                  onPressed: dash.fetch,
                  icon: const Icon(Icons.refresh_rounded, size: 18),
                  label: const Text('Coba lagi'),
                ),
              )
            else if (data == null)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 40),
                child: Center(child: CircularProgressIndicator()),
              )
            else ...[
              MentorGrid(children: [
                MTile(
                  tone: MentorTone.intern,
                  icon: Icons.groups_rounded,
                  value: '$active',
                  label: 'Peserta Aktif',
                  suffix: '${_n(stats, 'alumni')} alumni',
                  onTap: () => widget.onNavigate(MentorNavigation.internTab),
                ),
                MTile(
                  tone: MentorTone.attendance,
                  icon: Icons.how_to_reg_rounded,
                  value: '$present',
                  label: 'Hadir Hari Ini',
                  suffix: leave > 0 ? '$leave izin/sakit' : null,
                  progress: active == 0 ? 0 : (present + leave) / active,
                  onTap: _openTodayAttendance,
                ),
                MTile(
                  tone: absent > 0 ? AppTone.rose : AppTone.slate,
                  icon: Icons.person_off_rounded,
                  value: '$absent',
                  label: 'Belum Absen',
                  onTap: _openTodayAttendance,
                ),
                MTile(
                  tone: MentorTone.logbook,
                  icon: Icons.pending_actions_rounded,
                  value: '$pending',
                  label: 'Logbook Menunggu',
                  suffix: '${_n(stats, 'logbook_today')} hari ini',
                  onTap: _openPendingLogbooks,
                ),
              ]),
              const SizedBox(height: 16),
              _todayCard(dash),
              const SizedBox(height: 16),
              _pendingCard(dash, pending),
              const SizedBox(height: 16),
              _topMicroCard(dash),
              const SizedBox(height: 16),
              MActionTile(
                tone: MentorTone.report,
                icon: Icons.assignment_turned_in_rounded,
                title: 'Laporan Akhir',
                description: 'Lihat berkas dan beri nilai laporan akhir anak bimbingan.',
                onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const MentorReportPage())),
              ),
              const SizedBox(height: 10),
              MActionTile(
                tone: MentorTone.microSkill,
                icon: Icons.emoji_events_rounded,
                title: 'Peringkat Mikro Skill',
                description: 'Urutan anak bimbingan berdasarkan jumlah mikro skill.',
                onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const MentorLeaderboardPage())),
              ),
            ],
          ],
        ),
      ),
    );
  }

  void _openIntern(dynamic id) {
    if (id is! int) return;
    Navigator.push(context, MaterialPageRoute(builder: (_) => MentorInternDetailPage(internId: id)));
  }

  Widget _todayCard(MentorDashboardProvider dash) {
    final attendances = dash.list('today_attendances');
    final absent = dash.list('absent_interns');
    final isHoliday = dash.data?['is_holiday'] == true;

    return MCard(
      icon: Icons.event_available_rounded,
      tone: MentorTone.attendance,
      title: 'Absensi Hari Ini',
      subtitle: '${attendances.length} sudah absen · ${absent.length} belum',
      trailing: TextButton(onPressed: _openTodayAttendance, child: const Text('Semua')),
      padding: const EdgeInsets.fromLTRB(12, 12, 12, 14),
      child: attendances.isEmpty && absent.isEmpty
          ? MEmpty(
              icon: isHoliday ? Icons.beach_access_rounded : Icons.event_busy_rounded,
              title: isHoliday ? 'Hari libur' : 'Belum ada data absensi',
              subtitle: isHoliday ? 'Tidak ada absensi yang wajib hari ini.' : null,
            )
          : mentorRows([
              for (final a in attendances.take(6))
                MentorRow(
                  leading: InternAvatar.of(a['intern'] as Map<String, dynamic>?),
                  title: (a['intern'] as Map?)?['name']?.toString() ?? '-',
                  subtitle: a['status'] == 'hadir'
                      ? 'Masuk ${formatToWita(a['check_in'])}${a['check_out'] != null ? ' · Keluar ${formatToWita(a['check_out'])}' : ''}'
                      : 'Mengajukan ${a['status']}',
                  trailing: MBadge.status(a['status']?.toString()),
                  onTap: () => _openIntern((a['intern'] as Map?)?['id']),
                ),
              for (final i in absent.take(6))
                MentorRow(
                  leading: InternAvatar.of(i),
                  title: i['name']?.toString() ?? '-',
                  subtitle: i['institution']?.toString(),
                  trailing: MBadge.status(''),
                  onTap: () => _openIntern(i['id']),
                ),
            ]),
    );
  }

  Widget _pendingCard(MentorDashboardProvider dash, int pending) {
    final logbooks = dash.list('pending_logbooks');

    return MCard(
      icon: Icons.menu_book_rounded,
      tone: MentorTone.logbook,
      title: 'Logbook Perlu Ditinjau',
      subtitle: pending == 0 ? 'Semua logbook sudah disetujui' : '$pending logbook menunggu persetujuan',
      trailing: pending > 0 ? TextButton(onPressed: _openPendingLogbooks, child: const Text('Semua')) : null,
      padding: const EdgeInsets.fromLTRB(12, 12, 12, 14),
      child: logbooks.isEmpty
          ? const MEmpty(icon: Icons.task_alt_rounded, title: 'Tidak ada logbook yang menunggu')
          : mentorRows([
              for (final l in logbooks)
                MentorRow(
                  leading: InternAvatar.of(l['intern'] as Map<String, dynamic>?, tone: MentorTone.logbook),
                  title: (l['intern'] as Map?)?['name']?.toString() ?? '-',
                  subtitle: '${formatDateShort(l['date'])} · ${l['activity'] ?? ''}',
                  onTap: () async {
                    await Navigator.push(
                      context,
                      MaterialPageRoute(builder: (_) => MentorLogbookDetailPage(logbookId: l['id'] as int)),
                    );
                    if (mounted) context.read<MentorDashboardProvider>().fetch();
                  },
                ),
            ]),
    );
  }

  Widget _topMicroCard(MentorDashboardProvider dash) {
    final rows = dash.list('top_micro_skills');
    final max = rows.isEmpty ? 0 : rows.map((r) => (r['total'] as num?)?.toInt() ?? 0).reduce((a, b) => a > b ? a : b);

    return MCard(
      icon: Icons.workspace_premium_rounded,
      tone: MentorTone.microSkill,
      title: 'Mikro Skill Terbanyak',
      subtitle: 'Peserta aktif dengan pengumpulan terbanyak',
      trailing: TextButton(onPressed: () => widget.onNavigate(MentorNavigation.microSkillTab), child: const Text('Lihat')),
      child: rows.isEmpty
          ? const MEmpty(icon: Icons.workspace_premium_outlined, title: 'Belum ada data mikro skill')
          : Column(
              children: [
                for (var i = 0; i < rows.length; i++) ...[
                  if (i > 0) const SizedBox(height: 12),
                  InkWell(
                    onTap: () => _openIntern(rows[i]['intern_id']),
                    child: Row(
                      children: [
                        SizedBox(
                          width: 22,
                          child: Text('${i + 1}', style: monoStyle(fontSize: 13, color: MentorTone.microSkill.fg)),
                        ),
                        InternAvatar.of(rows[i], size: 34, tone: MentorTone.microSkill),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                rows[i]['name']?.toString() ?? '-',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
                              ),
                              const SizedBox(height: 5),
                              MProgressBar(
                                value: max == 0 ? 0 : ((rows[i]['total'] as num?)?.toDouble() ?? 0) / max,
                                color: MentorTone.microSkill.icon,
                                height: 6,
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 10),
                        Text('${rows[i]['total'] ?? 0}', style: monoStyle(fontSize: 14, fontWeight: FontWeight.w600)),
                      ],
                    ),
                  ),
                ],
              ],
            ),
    );
  }
}
