import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../../shared/theme/app_theme.dart';
import '../../../shared/utils/date_formatter.dart';
import '../../../shared/widgets/m_ui.dart';
import '../data/mentor_service.dart';
import '../widgets/mentor_widgets.dart';
import 'mentor_logbook_detail_page.dart';
import 'mentor_report_page.dart';

/// Profil satu anak bimbingan: ringkasan, absensi & logbook terbaru, laporan akhir.
class MentorInternDetailPage extends StatefulWidget {
  final int internId;
  const MentorInternDetailPage({super.key, required this.internId});

  @override
  State<MentorInternDetailPage> createState() => _MentorInternDetailPageState();
}

class _MentorInternDetailPageState extends State<MentorInternDetailPage> {
  final _service = MentorService();
  Map<String, dynamic>? _data;
  String? _error;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final res = await _service.internDetail(widget.internId);
      if (!mounted) return;
      setState(() => _data = Map<String, dynamic>.from(res['data'] as Map));
    } catch (e) {
      if (mounted) setState(() => _error = MentorService.errorMessage(e));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  List<Map<String, dynamic>> _list(String key) =>
      ((_data?[key] as List?) ?? const []).whereType<Map>().map((e) => Map<String, dynamic>.from(e)).toList();

  @override
  Widget build(BuildContext context) {
    final intern = Map<String, dynamic>.from(_data?['intern'] as Map? ?? const {});

    return Scaffold(
      appBar: AppBar(titleSpacing: 0, title: const Text('Detail Peserta')),
      body: RefreshIndicator(
        onRefresh: _load,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(parent: BouncingScrollPhysics()),
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
          children: [
            if (_data == null)
              MentorListState(
                isLoading: _loading,
                hasData: false,
                error: _error,
                onRetry: _load,
                emptyIcon: Icons.person_off_rounded,
                emptyTitle: 'Data tidak ditemukan',
                child: const SizedBox(),
              )
            else ...[
              _header(intern),
              const SizedBox(height: 16),
              _summary(),
              const SizedBox(height: 16),
              _info(intern),
              const SizedBox(height: 16),
              _reportCard(),
              const SizedBox(height: 16),
              _attendanceCard(),
              const SizedBox(height: 16),
              _logbookCard(),
            ],
          ],
        ),
      ),
    );
  }

  Widget _header(Map<String, dynamic> intern) {
    return MHero.tone(
      MentorTone.intern,
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(3),
            decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle),
            child: InternAvatar.of(intern, size: 64),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  intern['name']?.toString() ?? '-',
                  style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: Color(0xFF0F172A)),
                ),
                const SizedBox(height: 3),
                Text(
                  [intern['institution'], intern['major']].where((e) => e != null && e.toString().isNotEmpty).join(' · '),
                  style: TextStyle(fontSize: 12.5, color: MentorTone.intern.fg, height: 1.35),
                ),
                const SizedBox(height: 8),
                intern['is_active'] == true
                    ? MBadge.tone('Aktif', AppTone.green, icon: Icons.check_circle_rounded)
                    : MBadge.tone('Alumni', AppTone.slate, icon: Icons.school_rounded),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _summary() {
    final s = Map<String, dynamic>.from(_data?['summary'] as Map? ?? const {});
    int n(String k) => int.tryParse(s[k]?.toString() ?? '') ?? 0;
    final total = n('hadir') + n('izin') + n('sakit') + n('alfa');
    final logbook = n('logbook');

    return MentorGrid(children: [
      MTile(
        tone: MentorTone.attendance,
        icon: Icons.verified_user_rounded,
        value: '${n('disiplin')}',
        suffix: '%',
        label: 'Kedisiplinan',
        progress: n('disiplin') / 100,
      ),
      MTile(
        tone: AppTone.green,
        icon: Icons.event_available_rounded,
        value: '${n('hadir')}',
        label: 'Hadir',
        suffix: '${n('izin')} izin · ${n('sakit')} sakit · ${n('alfa')} alfa',
        progress: total == 0 ? 0 : n('hadir') / total,
      ),
      MTile(
        tone: MentorTone.logbook,
        icon: Icons.menu_book_rounded,
        value: '$logbook',
        label: 'Logbook',
        suffix: '${n('logbook_approved')} disetujui',
        progress: logbook == 0 ? 0 : n('logbook_approved') / logbook,
      ),
      MTile(
        tone: MentorTone.microSkill,
        icon: Icons.workspace_premium_rounded,
        value: '${n('micro_skill')}',
        label: 'Mikro Skill',
      ),
    ]);
  }

  Widget _info(Map<String, dynamic> intern) {
    final phone = intern['phone']?.toString();
    final email = intern['email']?.toString();

    return MCard(
      icon: Icons.badge_outlined,
      tone: MentorTone.intern,
      title: 'Informasi Peserta',
      child: Column(
        children: [
          MInfoRow(
            icon: Icons.date_range_rounded,
            label: 'Periode Magang',
            value: '${formatDateShort(intern['start_date'])} – ${formatDateShort(intern['end_date'])}',
          ),
          if (intern['education_level'] != null) ...[
            const SizedBox(height: 8),
            MInfoRow(icon: Icons.school_rounded, label: 'Jenjang', value: intern['education_level'].toString()),
          ],
          if (email != null && email.isNotEmpty) ...[
            const SizedBox(height: 8),
            MInfoRow(
              icon: Icons.mail_outline_rounded,
              label: 'Email',
              value: email,
              trailing: IconButton(
                icon: const Icon(Icons.open_in_new_rounded, size: 18),
                onPressed: () => launchUrl(Uri(scheme: 'mailto', path: email)),
              ),
            ),
          ],
          if (phone != null && phone.isNotEmpty) ...[
            const SizedBox(height: 8),
            MInfoRow(
              icon: Icons.phone_outlined,
              iconBg: AppTone.green.bg,
              iconColor: AppTone.green.icon,
              label: 'Telepon',
              value: phone,
              trailing: IconButton(
                icon: const Icon(Icons.call_rounded, size: 18),
                onPressed: () => launchUrl(Uri(scheme: 'tel', path: phone)),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _reportCard() {
    final report = _data?['final_report'] is Map ? Map<String, dynamic>.from(_data!['final_report']) : null;

    return MCard(
      icon: Icons.assignment_turned_in_rounded,
      tone: MentorTone.report,
      title: 'Laporan Akhir',
      child: report == null
          ? const MEmpty(icon: Icons.description_outlined, title: 'Belum mengumpulkan laporan akhir')
          : MentorRow(
              leading: MIconChip(icon: Icons.description_rounded, tone: MentorTone.report),
              title: report['score'] != null ? 'Nilai ${report['score']} (${report['grade'] ?? '-'})' : 'Belum dinilai',
              subtitle: 'Dikumpulkan ${formatDateShort(report['submitted_at'])}',
              trailing: ReportStatusBadge(report),
              onTap: () async {
                await Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => MentorReportDetailPage(reportId: report['id'] as int)),
                );
                _load();
              },
            ),
    );
  }

  Widget _attendanceCard() {
    final rows = _list('attendances');
    return MCard(
      icon: Icons.event_available_rounded,
      tone: MentorTone.attendance,
      title: 'Absensi Terbaru',
      subtitle: '30 catatan terakhir',
      padding: const EdgeInsets.fromLTRB(12, 12, 12, 14),
      child: rows.isEmpty
          ? const MEmpty(icon: Icons.event_busy_rounded, title: 'Belum ada absensi')
          : mentorRows([
              for (final a in rows)
                MentorRow(
                  leading: MIconChip(icon: Icons.calendar_month_rounded, tone: MentorTone.attendance),
                  title: formatDateLong(a['date']),
                  subtitle: a['status'] == 'hadir'
                      ? 'Masuk ${formatToWita(a['check_in'])} · Keluar ${formatToWita(a['check_out'])}'
                      : (a['note']?.toString() ?? ''),
                  trailing: MBadge.status(a['status']?.toString()),
                  bottom: (a['photo_path'] != null || a['photo_checkout'] != null)
                      ? Row(
                          children: [
                            if (a['photo_path'] != null)
                              PrivatePhoto(kind: MentorPhotoKind.attendance, path: a['photo_path'].toString(), width: 56, height: 56, label: 'Masuk'),
                            if (a['photo_path'] != null && a['photo_checkout'] != null) const SizedBox(width: 8),
                            if (a['photo_checkout'] != null)
                              PrivatePhoto(kind: MentorPhotoKind.attendance, path: a['photo_checkout'].toString(), width: 56, height: 56, label: 'Keluar'),
                          ],
                        )
                      : null,
                ),
            ]),
    );
  }

  Widget _logbookCard() {
    final rows = _list('logbooks');
    return MCard(
      icon: Icons.menu_book_rounded,
      tone: MentorTone.logbook,
      title: 'Logbook Terbaru',
      subtitle: '15 catatan terakhir',
      padding: const EdgeInsets.fromLTRB(12, 12, 12, 14),
      child: rows.isEmpty
          ? const MEmpty(icon: Icons.menu_book_outlined, title: 'Belum ada logbook')
          : mentorRows([
              for (final l in rows)
                MentorRow(
                  leading: MIconChip(icon: Icons.edit_note_rounded, tone: MentorTone.logbook),
                  title: formatDateLong(l['date']),
                  subtitle: l['activity']?.toString(),
                  trailing: ApprovalBadge(l['approval_status']?.toString()),
                  onTap: () async {
                    await Navigator.push(
                      context,
                      MaterialPageRoute(builder: (_) => MentorLogbookDetailPage(logbookId: l['id'] as int)),
                    );
                    _load();
                  },
                ),
            ]),
    );
  }
}
