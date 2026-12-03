import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../../../../core/constants.dart';
import '../../../../models/sharing_session.dart';
import '../../../../shared/theme/app_theme.dart';
import '../../../../shared/widgets/m_ui.dart';
import '../../../../shared/utils/date_formatter.dart';
import '../../../auth/providers/auth_provider.dart';
import '../../micro_skill/pages/micro_skill_page.dart';
import '../../sharing_session/pages/sharing_session_edit_page.dart';
import '../../sharing_session/providers/sharing_session_provider.dart';
import '../providers/attendance_provider.dart';
import 'history_page.dart';

class DashboardScreen extends StatefulWidget {
  final Function(int)? onNavigate;

  const DashboardScreen({super.key, this.onNavigate});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  /// Modal peringatan narasumber cukup muncul sekali per sesi aplikasi.
  bool _hasShownSharingAlertModal = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadTodayAttendance();
      _checkSharingSessionAlert();
    });
  }

  Future<void> _loadTodayAttendance() {
    return context.read<AttendanceProvider>().loadTodayAttendance();
  }

  Future<void> _checkSharingSessionAlert() async {
    final sharing = context.read<SharingSessionProvider>();
    try {
      await sharing.fetchSessions();
    } catch (e) {
      // Abaikan jika gagal memuat sharing session untuk alert
      return;
    }

    final alertSession = sharing.incompleteSpeakerSession;
    if (mounted && alertSession != null && !_hasShownSharingAlertModal) {
      _hasShownSharingAlertModal = true;
      Future.delayed(const Duration(milliseconds: 700), () {
        if (!mounted) return;
        final session = context.read<SharingSessionProvider>().incompleteSpeakerSession;
        if (session != null) _showSharingAlertModal(context, session);
      });
    }
  }

  String _formatSessionDate(String? dateStr) {
    if (dateStr == null) return '-';
    try {
      final clean = dateStr.replaceAll(RegExp(r'[Zz]$'), '');
      final dt = DateTime.parse(clean);
      return DateFormat('dd MMM yyyy').format(dt);
    } catch (_) {
      if (dateStr.length >= 10) return dateStr.substring(0, 10);
      return dateStr;
    }
  }

  void _showSharingAlertModal(BuildContext context, SharingSession session) {
    showDialog(
      context: context,
      barrierDismissible: true,
      builder: (context) {
        return Dialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadius.card),
          ),
          backgroundColor: AppColors.surfaceContainerLowest,
          child: Padding(
            padding: const EdgeInsets.all(24.0),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 64,
                  height: 64,
                  decoration: const BoxDecoration(
                    color: Color(0xFFFEF3C7),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.warning_amber_rounded,
                    color: Color(0xFFF59E0B),
                    size: 36,
                  ),
                ),
                const SizedBox(height: 16),
                const Text(
                  'Materi Sharing Session Belum Lengkap',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: AppColors.onSurface,
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 10),
                const Text(
                  'Anda ditunjuk sebagai narasumber pada sharing session yang akan datang. Silakan lengkapi judul dan deskripsi materi sharing session terlebih dahulu.',
                  style: TextStyle(
                    fontSize: 13.5,
                    color: AppColors.outline,
                    height: 1.4,
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 20),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    onPressed: () {
                      Navigator.pop(context);
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => SharingSessionEditPage(
                            session: session,
                          ),
                        ),
                      ).then((_) {
                        _loadTodayAttendance();
                        _checkSharingSessionAlert();
                      });
                    },
                    icon: const Icon(Icons.edit_rounded, size: 18),
                    label: const Text('Lengkapi Sekarang'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFFD97706),
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(AppRadius.button),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text(
                    'Nanti Saja',
                    style: TextStyle(
                      color: AppColors.outline,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildSharingSessionAlertCard(SharingSession session) {
    return MCard(
      icon: Icons.warning_amber_rounded,
      tone: AppTone.amber,
      title: 'Materi Sharing Session Belum Lengkap',
      subtitle: 'Perhatian narasumber',
      color: const Color(0xFFFFFBEB),
      borderColor: const Color(0xFFFDE68A),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text(
            'Anda dijadwalkan sebagai narasumber pada sharing session berikut. Silakan lengkapi judul dan deskripsi materi terlebih dahulu.',
            style: TextStyle(fontSize: 12.5, color: Color(0xFF92400E), height: 1.45),
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(AppRadius.xl),
              border: Border.all(color: const Color(0xFFFEF08A)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  session.title?.isNotEmpty == true ? session.title! : 'Materi Belum Diisi',
                  style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w800, color: AppColors.onSurface),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  children: [
                    MBadge(
                      text: '${_formatSessionDate(session.sessionDate)} • ${session.startTime ?? "-"} WITA',
                      icon: Icons.schedule_rounded,
                      background: const Color(0xFFE0F2FE),
                      foreground: const Color(0xFF0369A1),
                    ),
                    if (session.location != null)
                      MBadge(
                        text: session.location!,
                        icon: Icons.location_on_rounded,
                        background: AppTone.orange.bg,
                        foreground: AppTone.orange.fg,
                      ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          ElevatedButton.icon(
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => SharingSessionEditPage(session: session),
                ),
              ).then((_) {
                _loadTodayAttendance();
                _checkSharingSessionAlert();
              });
            },
            icon: const Icon(Icons.edit_rounded, size: 18),
            label: const Text('Lengkapi Materi Sekarang'),
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.warning),
          ),
        ],
      ),
    );
  }

  Future<void> _handleCheckInOut(bool isCheckIn, {String? status, String? note}) async {
    if (!context.read<AuthProvider>().isInternActive) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Anda sudah tidak aktif sebagai peserta magang.'),
          backgroundColor: AppColors.error,
        ),
      );
      return;
    }
    final attendance = context.read<AttendanceProvider>();
    try {
      if (isCheckIn) {
        await attendance.checkIn(status: status ?? 'hadir', note: note);
      } else {
        await attendance.checkOut();
      }
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              isCheckIn ? 'Check-in berhasil' : 'Check-out berhasil',
            ),
            backgroundColor: AppColors.secondary,
          ),
        );
      }
      // Data hari ini dimuat ulang oleh AttendanceProvider setelah absen.
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Gagal: ${e.toString()}'),
            backgroundColor: AppColors.error,
          ),
        );
      }
    }
  }

  void _showNoteInputDialog(String status) {
    final noteController = TextEditingController();
    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: Text(status == 'izin' ? 'Keterangan Izin' : 'Keterangan Sakit'),
          content: TextField(
            controller: noteController,
            decoration: const InputDecoration(
              hintText: 'Masukkan keterangan...',
              border: OutlineInputBorder(),
            ),
            maxLines: 3,
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Batal'),
            ),
            ElevatedButton(
              onPressed: () {
                final note = noteController.text.trim();
                if (note.isEmpty) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Keterangan tidak boleh kosong')),
                  );
                  return;
                }
                Navigator.pop(context);
                _handleCheckInOut(true, status: status, note: note);
              },
              child: const Text('Kirim'),
            ),
          ],
        );
      },
    );
  }

  void _showCheckInStatusModal() {
    Widget option(BuildContext sheetContext, {
      required AppTone tone,
      required IconData icon,
      required String title,
      required String subtitle,
      required VoidCallback onTap,
    }) {
      return Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: Material(
          color: tone.bg,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadius.xl),
            side: BorderSide(color: tone.line),
          ),
          child: InkWell(
            borderRadius: BorderRadius.circular(AppRadius.xl),
            onTap: () {
              Navigator.pop(sheetContext);
              onTap();
            },
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Row(
                children: [
                  MIconChip(icon: icon, tone: tone, size: 40, filled: true),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(title, style: TextStyle(fontSize: 14, fontWeight: FontWeight.w800, color: tone.fg)),
                        Text(subtitle, style: const TextStyle(fontSize: 12, color: AppColors.outline)),
                      ],
                    ),
                  ),
                  Icon(Icons.chevron_right_rounded, color: tone.icon),
                ],
              ),
            ),
          ),
        ),
      );
    }

    showModalBottomSheet(
      context: context,
      builder: (sheetContext) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 12),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Center(
                  child: Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(color: AppColors.cardBorder, borderRadius: BorderRadius.circular(99)),
                  ),
                ),
                const SizedBox(height: 16),
                const Text(
                  'Pilih Status Kehadiran',
                  style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800, color: AppColors.onSurface),
                ),
                const SizedBox(height: 4),
                const Text(
                  'Status ini dicatat untuk absensi hari ini.',
                  style: TextStyle(fontSize: 12.5, color: AppColors.outline),
                ),
                const SizedBox(height: 16),
                option(sheetContext,
                    tone: AppTone.green,
                    icon: Icons.check_circle_rounded,
                    title: 'Hadir',
                    subtitle: 'Saya hadir di tempat magang',
                    onTap: () => _handleCheckInOut(true, status: 'hadir')),
                option(sheetContext,
                    tone: AppTone.amber,
                    icon: Icons.assignment_late_rounded,
                    title: 'Izin',
                    subtitle: 'Tidak hadir dengan keterangan',
                    onTap: () => _showNoteInputDialog('izin')),
                option(sheetContext,
                    tone: AppTone.rose,
                    icon: Icons.medical_services_rounded,
                    title: 'Sakit',
                    subtitle: 'Tidak hadir karena sakit',
                    onTap: () => _showNoteInputDialog('sakit')),
              ],
            ),
          ),
        );
      },
    );
  }

  /// Nilai ringkasan absensi: dari riwayat, atau dari data profil sebagai cadangan.
  String _summaryValue(Map<String, dynamic> historySummary, AuthProvider auth, List<String> keys) {
    for (final key in keys) {
      final v = historySummary[key] ?? auth.user?['summary']?[key];
      if (v != null) return v.toString();
    }
    return '-';
  }

  String _formatPeriod(dynamic start, dynamic end) {
    String fmt(dynamic v) {
      try {
        return DateFormat('dd MMM yyyy', 'id').format(DateTime.parse(v.toString()));
      } catch (_) {
        return v?.toString() ?? '-';
      }
    }

    return '${fmt(start)} s/d ${fmt(end)}';
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final attendance = context.watch<AttendanceProvider>();
    final alertSession = context.watch<SharingSessionProvider>().incompleteSpeakerSession;
    final isActive = auth.isInternActive;
    final todayData = attendance.todayData;
    final historySummary = attendance.historySummary;
    final isLoading = attendance.isLoading;
    final hasError = attendance.hasError;

    final hadir = _summaryValue(historySummary, auth, ['hadir']);
    final izin = _summaryValue(historySummary, auth, ['izin']);
    final sakit = _summaryValue(historySummary, auth, ['sakit']);
    final alfa = _summaryValue(historySummary, auth, ['alfa', 'alpha']);
    int n(String v) => int.tryParse(v) ?? 0;
    final total = n(hadir) + n(izin) + n(sakit) + n(alfa);
    double pct(String v) => total == 0 ? 0 : n(v) / total;

    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: false,
        titleSpacing: 16,
        title: const BrandTitle(),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 16),
            child: GestureDetector(
              onTap: () => widget.onNavigate?.call(5),
              child: Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(color: AppColors.heroBorder, width: 2),
                  image: DecorationImage(image: NetworkImage(auth.avatarUrl()), fit: BoxFit.cover),
                ),
              ),
            ),
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () async {
          await Future.wait([
            context.read<AuthProvider>().checkAuthStatus(),
            _loadTodayAttendance(),
            _checkSharingSessionAlert(),
          ]);
        },
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(parent: BouncingScrollPhysics()),
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
          children: [
            _buildHero(auth, isActive, hadir, total, pct(hadir)),
            const SizedBox(height: 16),
            if (alertSession != null) ...[
              _buildSharingSessionAlertCard(alertSession),
              const SizedBox(height: 16),
            ],
            if (hasError)
              _buildErrorCard(isLoading)
            else
              _buildTodayCard(todayData, isActive, isLoading),
            const SizedBox(height: 20),
            const MLabel('Ringkasan Kegiatan'),
            const SizedBox(height: 10),
            _buildStatGrid([
              MTile(tone: AppTone.green, icon: Icons.event_available_rounded, value: hadir, label: 'Hadir', progress: pct(hadir)),
              MTile(tone: AppTone.amber, icon: Icons.assignment_late_rounded, value: izin, label: 'Izin', progress: pct(izin)),
              MTile(tone: AppTone.rose, icon: Icons.medical_services_rounded, value: sakit, label: 'Sakit', progress: pct(sakit)),
              MTile(tone: AppTone.slate, icon: Icons.person_off_rounded, value: alfa, label: 'Tidak Hadir', progress: pct(alfa)),
              MTile(
                tone: AppTone.teal,
                icon: Icons.menu_book_rounded,
                value: auth.user?['summary']?['logbook']?.toString() ?? '-',
                label: 'Logbook',
                onTap: () => widget.onNavigate?.call(2),
              ),
              MTile(
                tone: AppTone.violet,
                icon: Icons.workspace_premium_rounded,
                value: auth.user?['summary']?['micro_skill']?.toString() ?? '-',
                label: 'Mikro Skill',
                onTap: _openMicroSkill,
              ),
            ]),
            const SizedBox(height: 20),
            MCard(
              icon: Icons.bolt_rounded,
              tone: AppTone.blue,
              title: 'Aksi Cepat',
              subtitle: 'Pintasan ke aktivitas magang',
              child: _buildStatGrid(
                [
                  MActionTile(
                    tone: AppTone.green,
                    icon: Icons.history_rounded,
                    title: 'Riwayat Absensi',
                    description: 'Rekap kehadiran harian',
                    onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute(builder: (_) => const HistoryScreen()),
                    ),
                  ),
                  MActionTile(
                    tone: AppTone.amber,
                    icon: Icons.edit_note_rounded,
                    title: 'Logbook',
                    description: 'Catat kegiatan harian',
                    onTap: () => widget.onNavigate?.call(2),
                  ),
                  MActionTile(
                    tone: AppTone.orange,
                    icon: Icons.workspace_premium_rounded,
                    title: 'Mikro Skill',
                    description: 'Kumpulkan tugas skill',
                    onTap: _openMicroSkill,
                  ),
                  MActionTile(
                    tone: AppTone.teal,
                    icon: Icons.forum_rounded,
                    title: 'Sharing Session',
                    description: 'Jadwal & materi sesi',
                    onTap: () => widget.onNavigate?.call(4),
                  ),
                ],
                spacing: 10,
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _openMicroSkill() {
    if (widget.onNavigate != null) {
      widget.onNavigate!(3);
    } else {
      Navigator.push(context, MaterialPageRoute(builder: (_) => const MicroSkillPage()));
    }
  }

  /// Grid 2 kolom dengan tinggi baris mengikuti isi.
  Widget _buildStatGrid(List<Widget> children, {double spacing = 12}) {
    final rows = <Widget>[];
    for (var i = 0; i < children.length; i += 2) {
      if (rows.isNotEmpty) rows.add(SizedBox(height: spacing));
      rows.add(IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(child: children[i]),
            SizedBox(width: spacing),
            Expanded(child: i + 1 < children.length ? children[i + 1] : const SizedBox()),
          ],
        ),
      ));
    }
    return Column(children: rows);
  }

  Widget _buildHero(AuthProvider auth, bool isActive, String hadir, int total, double pctHadir) {
    final intern = auth.internData;
    final institution = intern?['institution'] ?? 'Belum ada institusi';
    final details = [
      if (intern?['education_level'] != null) intern!['education_level'],
      if (intern?['major'] != null) intern!['major'],
    ].join(' • ');

    return MHero(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 64,
                height: 64,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(color: Colors.white, width: 2),
                  gradient: const LinearGradient(colors: [Color(0xFF3B82F6), Color(0xFF6366F1)]),
                  boxShadow: const [
                    BoxShadow(color: Color(0x593B82F6), blurRadius: 18, offset: Offset(0, 6)),
                  ],
                  image: DecorationImage(image: NetworkImage(auth.avatarUrl()), fit: BoxFit.cover),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(999),
                        border: Border.all(color: AppColors.heroBorder),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.circle, size: 7, color: isActive ? const Color(0xFF22C55E) : AppColors.outlineVariant),
                          const SizedBox(width: 6),
                          Text(
                            isActive ? 'Anak Magang Aktif' : 'Status: Non-Aktif',
                            style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: AppColors.heroSub),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      auth.user?['name'] ?? 'Peserta',
                      style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: AppColors.onSurface, height: 1.2),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      institution.toString(),
                      style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: AppColors.onSurface),
                    ),
                    if (details.isNotEmpty)
                      Text(details, style: const TextStyle(fontSize: 12.5, color: AppColors.heroSub)),
                    if (intern?['student_id'] != null)
                      Text(
                        'NIM/NIS: ${intern!['student_id']}',
                        style: const TextStyle(fontSize: 12, color: AppColors.heroSub),
                      ),
                  ],
                ),
              ),
            ],
          ),
          if (intern?['start_date'] != null && intern?['end_date'] != null) ...[
            const SizedBox(height: 12),
            Text.rich(
              TextSpan(children: [
                const TextSpan(text: 'Periode: '),
                TextSpan(
                  text: _formatPeriod(intern!['start_date'], intern['end_date']),
                  style: const TextStyle(fontWeight: FontWeight.w700, color: AppColors.onSurface),
                ),
              ]),
              style: const TextStyle(fontSize: 12.5, color: AppColors.heroSub),
            ),
          ],
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.7),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: AppColors.heroBorder),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'TINGKAT KEHADIRAN',
                            style: TextStyle(
                              fontSize: 10.5,
                              fontWeight: FontWeight.w700,
                              letterSpacing: 0.9,
                              color: AppColors.heroSub,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            total == 0 ? 'Belum ada data absensi' : '$hadir dari $total hari tercatat',
                            style: const TextStyle(fontSize: 12, color: AppColors.heroSub),
                          ),
                        ],
                      ),
                    ),
                    Text.rich(
                      TextSpan(children: [
                        TextSpan(text: '${(pctHadir * 100).round()}'),
                        const TextSpan(text: '%', style: TextStyle(fontSize: 16, color: AppColors.heroSub)),
                      ]),
                      style: monoStyle(fontSize: 30, fontWeight: FontWeight.w500),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                MProgressBar(
                  value: pctHadir,
                  height: 6,
                  trackColor: AppColors.track,
                  gradient: const LinearGradient(colors: [Color(0xFF34D399), Color(0xFF10B981)]),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildErrorCard(bool isLoading) {
    return MCard(
      icon: Icons.wifi_off_rounded,
      tone: AppTone.rose,
      title: 'Gagal Memuat Data',
      subtitle: 'Periksa koneksi internet Anda lalu coba lagi.',
      child: ElevatedButton.icon(
        onPressed: isLoading ? null : _loadTodayAttendance,
        icon: isLoading
            ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2))
            : const Icon(Icons.refresh_rounded),
        label: const Text('Coba Lagi'),
        style: ElevatedButton.styleFrom(backgroundColor: AppColors.error),
      ),
    );
  }

  Widget _buildTodayCard(Map<String, dynamic>? todayData, bool isActive, bool isLoading) {
    final data = todayData?['data'];
    final isHoliday = todayData?['is_holiday'] == true;
    final hasCheckedIn = data?['check_in'] != null;
    final hasCheckedOut = data?['check_out'] != null;
    final token = context.read<AuthProvider>().token;

    DateTime date = DateTime.now();
    if (todayData?['server_time'] != null) {
      date = DateTime.tryParse(todayData!['server_time'].toString()) ?? date;
    }

    final Widget badge = isHoliday
        ? MBadge.tone('Hari Libur', AppTone.amber)
        : MBadge.status(data?['status']?.toString());

    String photoUrl(dynamic path) => '${ApiConstants.baseUrl}/attendance/photo/${path.toString().split('/').last}';

    Widget photo(String label, dynamic path) {
      return Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label, style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600, color: AppColors.outline)),
            const SizedBox(height: 6),
            ClipRRect(
              borderRadius: BorderRadius.circular(AppRadius.xl),
              child: AspectRatio(
                aspectRatio: 4 / 3,
                child: Image.network(
                  photoUrl(path),
                  headers: token != null ? {'Authorization': 'Bearer $token'} : null,
                  fit: BoxFit.cover,
                  errorBuilder: (context, error, stackTrace) => Container(
                    color: AppColors.row,
                    child: const Icon(Icons.broken_image_outlined, color: AppColors.outlineVariant),
                  ),
                ),
              ),
            ),
          ],
        ),
      );
    }

    return MCard(
      icon: Icons.event_available_rounded,
      tone: AppTone.green,
      title: 'Status Absensi Hari Ini',
      subtitle: DateFormat('EEEE, dd MMMM yyyy', 'id').format(date),
      trailing: badge,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: MInfoRow(
                  icon: Icons.login_rounded,
                  label: 'Check In',
                  value: formatToWita(data?['check_in']),
                  trailing: hasCheckedIn
                      ? const Icon(Icons.check_circle_rounded, size: 18, color: Color(0xFF10B981))
                      : null,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: MInfoRow(
                  icon: Icons.logout_rounded,
                  iconBg: const Color(0xFFE0E7FF),
                  iconColor: const Color(0xFF4F46E5),
                  label: 'Check Out',
                  value: formatToWita(data?['check_out']),
                  trailing: hasCheckedOut
                      ? const Icon(Icons.check_circle_rounded, size: 18, color: Color(0xFF10B981))
                      : (hasCheckedIn
                          ? const Icon(Icons.hourglass_top_rounded, size: 16, color: Color(0xFFF59E0B))
                          : null),
                ),
              ),
            ],
          ),
          if (data?['photo_path'] != null || data?['photo_checkout'] != null) ...[
            const SizedBox(height: 12),
            Row(
              children: [
                if (data?['photo_path'] != null) photo('Foto Check In', data['photo_path']),
                if (data?['photo_path'] != null && data?['photo_checkout'] != null) const SizedBox(width: 10),
                if (data?['photo_checkout'] != null) photo('Foto Check Out', data['photo_checkout']),
              ],
            ),
          ],
          const SizedBox(height: 14),
          _buildAttendanceButton(
            isActive: isActive,
            isHoliday: isHoliday,
            hasCheckedIn: hasCheckedIn,
            hasCheckedOut: hasCheckedOut,
            isLoading: isLoading,
          ),
        ],
      ),
    );
  }

  Widget _buildAttendanceButton({
    required bool isActive,
    required bool isHoliday,
    required bool hasCheckedIn,
    required bool hasCheckedOut,
    required bool isLoading,
  }) {
    final Color bg;
    final Color fg;
    final IconData icon;
    final String label;
    final VoidCallback onPressed;

    if (!isActive) {
      bg = const Color(0xFFFEE2E2);
      fg = const Color(0xFFB91C1C);
      icon = Icons.block_rounded;
      label = 'Anda Sudah Tidak Aktif Sebagai Peserta Magang';
      onPressed = () => ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Anda sudah tidak aktif sebagai peserta magang.')),
          );
    } else if (isHoliday) {
      bg = const Color(0xFFFEF3C7);
      fg = const Color(0xFFB45309);
      icon = Icons.beach_access_rounded;
      label = 'Hari Libur — Absensi Ditutup';
      onPressed = () => ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Hari ini adalah hari libur, absensi ditutup.')),
          );
    } else if (!hasCheckedIn) {
      bg = AppColors.primary;
      fg = Colors.white;
      icon = Icons.login_rounded;
      label = 'Check In Sekarang';
      onPressed = _showCheckInStatusModal;
    } else if (!hasCheckedOut) {
      bg = const Color(0xFF4F46E5);
      fg = Colors.white;
      icon = Icons.logout_rounded;
      label = 'Check Out';
      onPressed = () => _handleCheckInOut(false);
    } else {
      bg = const Color(0xFFDCFCE7);
      fg = const Color(0xFF15803D);
      icon = Icons.task_alt_rounded;
      label = 'Absensi Hari Ini Selesai';
      onPressed = () {};
    }

    return ElevatedButton(
      onPressed: isLoading ? () {} : onPressed,
      style: ElevatedButton.styleFrom(
        backgroundColor: bg,
        foregroundColor: fg,
        padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 16),
        shadowColor: bg.withValues(alpha: 0.5),
        elevation: fg == Colors.white ? 2 : 0,
      ),
      child: isLoading
          ? SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2, color: fg))
          : Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(icon, size: 19),
                const SizedBox(width: 8),
                Flexible(
                  child: Text(
                    label,
                    textAlign: TextAlign.center,
                    style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w800),
                  ),
                ),
              ],
            ),
    );
  }
}
