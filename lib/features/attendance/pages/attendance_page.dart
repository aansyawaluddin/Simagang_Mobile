import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../../../core/constants.dart';
import '../../../models/sharing_session.dart';
import '../../../shared/theme/app_theme.dart';
import '../../../shared/utils/date_formatter.dart';
import '../../auth/providers/auth_provider.dart';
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

  Widget _buildSharingSessionAlertCard(TextTheme textTheme, SharingSession session) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: const Color(0xFFFFFBEB),
        border: Border.all(color: const Color(0xFFFDE68A), width: 1.5),
        borderRadius: BorderRadius.circular(AppRadius.card),
        boxShadow: const [
          BoxShadow(
            color: Color(0x0D000000),
            blurRadius: 16,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: const Color(0xFFFEF3C7),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: const [
                    Icon(
                      Icons.warning_amber_rounded,
                      color: Color(0xFFB45309),
                      size: 16,
                    ),
                    SizedBox(width: 6),
                    Text(
                      'PERHATIAN NARASUMBER',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFFB45309),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            'Materi Sharing Session Belum Lengkap',
            style: textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.bold,
              color: const Color(0xFF92400E),
            ),
          ),
          const SizedBox(height: 6),
          const Text(
            'Anda dijadwalkan sebagai narasumber pada sharing session berikut. Silakan lengkapi judul dan deskripsi materi terlebih dahulu.',
            style: TextStyle(
              fontSize: 13,
              color: Color(0xFF92400E),
              height: 1.4,
            ),
          ),
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: const Color(0xFFFEF08A)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  session.title?.isNotEmpty == true
                      ? session.title!
                      : 'Materi Belum Diisi',
                  style: textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.bold,
                    color: AppColors.onSurface,
                  ),
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    const Icon(
                      Icons.calendar_today_rounded,
                      size: 14,
                      color: AppColors.outline,
                    ),
                    const SizedBox(width: 6),
                    Text(
                      '${_formatSessionDate(session.sessionDate)} • ${session.startTime ?? "-"} WITA',
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.outline,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
                if (session.location != null) ...[
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      const Icon(
                        Icons.location_on_rounded,
                        size: 14,
                        color: AppColors.primary,
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          session.location!,
                          style: const TextStyle(
                            fontSize: 12,
                            color: AppColors.outline,
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: () {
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
              label: const Text('Lengkapi Materi Sekarang'),
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFFD97706),
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 13),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(AppRadius.button),
                ),
                elevation: 0,
              ),
            ),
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
    showModalBottomSheet(
      context: context,
      backgroundColor: AppColors.surfaceContainerLowest,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(AppRadius.card),
        ),
      ),
      builder: (context) {
        final textTheme = Theme.of(context).textTheme;
        return Padding(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Pilih Status Kehadiran', style: textTheme.titleLarge),
              const SizedBox(height: 16),
              ListTile(
                leading: const Icon(
                  Icons.check_circle,
                  color: AppColors.secondary,
                ),
                title: const Text('Hadir'),
                onTap: () {
                  Navigator.pop(context);
                  _handleCheckInOut(true, status: 'hadir');
                },
              ),
              ListTile(
                leading: const Icon(Icons.info, color: AppColors.primary),
                title: const Text('Izin'),
                onTap: () {
                  Navigator.pop(context);
                  _showNoteInputDialog('izin');
                },
              ),
              ListTile(
                leading: const Icon(
                  Icons.local_hospital,
                  color: AppColors.tertiary,
                ),
                title: const Text('Sakit'),
                onTap: () {
                  Navigator.pop(context);
                  _showNoteInputDialog('sakit');
                },
              ),
            ],
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final textTheme = theme.textTheme;

    final auth = context.watch<AuthProvider>();
    final attendance = context.watch<AttendanceProvider>();
    final alertSession = context.watch<SharingSessionProvider>().incompleteSpeakerSession;
    final isActive = auth.isInternActive;
    final todayData = attendance.todayData;
    final historySummary = attendance.historySummary;
    final isLoading = attendance.isLoading;
    final hasError = attendance.hasError;
    final token = auth.token;

    // Margins from Stitch Design System
    const double containerMargin = 20.0;
    const double stackMd = 16.0;
    const double stackLg = 24.0;

    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        automaticallyImplyLeading: false,
        title: Image.asset(
          'assets/images/logo.png',
          height: 40,
          errorBuilder: (context, error, stackTrace) {
            return Text(
              'SIMAGANG',
              style: textTheme.titleLarge?.copyWith(
                color: AppColors.primary,
                fontWeight: FontWeight.bold,
              ),
            );
          },
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: containerMargin),
            child: GestureDetector(
              onTap: () => widget.onNavigate?.call(5),
              child: Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(color: AppColors.surfaceDim, width: 2),
                  image: DecorationImage(
                    image: NetworkImage(auth.avatarUrl()),
                    fit: BoxFit.cover,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
      body: LayoutBuilder(
        builder: (context, constraints) {
          final isWide = constraints.maxWidth > 600;

          return RefreshIndicator(
            onRefresh: () async {
              await Future.wait([
                context.read<AuthProvider>().checkAuthStatus(),
                _loadTodayAttendance(),
                _checkSharingSessionAlert(),
              ]);
            },
            child: SingleChildScrollView(
              physics: const AlwaysScrollableScrollPhysics(
                parent: BouncingScrollPhysics(),
              ),
              padding: const EdgeInsets.only(
                left: containerMargin,
                right: containerMargin,
                top: stackMd,
                bottom: 100, // Account for Bottom Navigation Bar
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Profile Hero Section
                  Container(
                    padding: const EdgeInsets.all(stackLg),
                    decoration: BoxDecoration(
                      color: AppColors.surfaceContainerLowest,
                      borderRadius: BorderRadius.circular(AppRadius.card),
                      boxShadow: const [
                        BoxShadow(
                          color: Color(0x0D000000), // rgba(0, 0, 0, 0.05)
                          blurRadius: 20,
                          offset: Offset(0, 4),
                        ),
                      ],
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [

                              const SizedBox(height: 4),
                              Text(
                                auth.user?['name'] ??
                                    'Peserta',
                                style: textTheme.titleLarge,
                              ),
                              const SizedBox(height: 4),

                              Text(
                                '${auth.user?['intern_data']?['education_level'] ?? 'Tingkat Pendidikan'} • ${auth.user?['intern_data']?['institution'] ?? 'Belum ada institusi'}',
                                style: textTheme.labelMedium?.copyWith(
                                  color: AppColors.outlineVariant,
                                ),
                              ),
                              if (auth.user?['intern_data']?['major'] != null || auth.user?['intern_data']?['student_id'] != null) ...[
                                const SizedBox(height: 2),
                                Text(
                                  [
                                    if (auth.user?['intern_data']?['major'] != null)
                                      auth.user!['intern_data']['major'],
                                    if (auth.user?['intern_data']?['student_id'] != null)
                                      'NIM/NIS: ${auth.user!['intern_data']['student_id']}'
                                  ].join(' • '),
                                  style: textTheme.labelSmall?.copyWith(
                                    color: AppColors.outline,
                                  ),
                                ),
                              ],
                              if (auth.user?['intern_data']?['start_date'] != null && auth.user?['intern_data']?['end_date'] != null) ...[

                                const SizedBox(height: 6),
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                  decoration: BoxDecoration(
                                    color: AppColors.primary.withOpacity(0.1),
                                    borderRadius: BorderRadius.circular(4),
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Flexible(
                                        child: Text(
                                          'Periode: ${DateFormat('dd MMM yyyy', 'id').format(DateTime.parse(auth.user!['intern_data']['start_date']))} - ${DateFormat('dd MMM yyyy', 'id').format(DateTime.parse(auth.user!['intern_data']['end_date']))}',
                                          style: textTheme.labelSmall?.copyWith(
                                            color: AppColors.primary,
                                            fontWeight: FontWeight.bold,
                                            fontSize: 9,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                        const SizedBox(width: 16),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(12),
                          child: Image.network(
                            auth.avatarUrl(),
                            width: 90,
                            height: 120,
                            fit: BoxFit.cover,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: stackLg),

                  // Sharing Session Alert for Intern Presenter (if any)
                  if (alertSession != null) ...[
                    _buildSharingSessionAlertCard(textTheme, alertSession),
                    const SizedBox(height: stackLg),
                  ],

                  // Attendance Status Card or Error State
                  if (hasError)
                    Container(
                      padding: const EdgeInsets.all(stackLg),
                      width: double.infinity,
                      decoration: BoxDecoration(
                        color: AppColors.error.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(AppRadius.card),
                      ),
                      child: Column(
                        children: [
                          const Icon(
                            Icons.error_outline,
                            color: AppColors.error,
                            size: 48,
                          ),
                          const SizedBox(height: 16),
                          Text(
                            'Gagal Memuat Data',
                            style: textTheme.titleMedium?.copyWith(
                              color: AppColors.error,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            'Silakan periksa koneksi internet Anda dan coba lagi.',
                            textAlign: TextAlign.center,
                            style: textTheme.bodyMedium?.copyWith(
                              color: AppColors.error,
                            ),
                          ),
                          const SizedBox(height: 16),
                          ElevatedButton.icon(
                            onPressed: isLoading ? null : _loadTodayAttendance,
                            icon: isLoading
                                ? const SizedBox(
                                    width: 16,
                                    height: 16,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                    ),
                                  )
                                : const Icon(Icons.refresh),
                            label: const Text('Coba Lagi'),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppColors.error,
                              foregroundColor: Colors.white,
                            ),
                          ),
                        ],
                      ),
                    )
                  else
                    // Attendance Status Card
                    Container(
                      padding: const EdgeInsets.all(stackLg),
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          colors: [
                            AppColors.primary,
                            AppColors.primaryContainer,
                          ],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                        borderRadius: BorderRadius.circular(AppRadius.card),
                        boxShadow: const [
                          BoxShadow(
                            color: Color(0x262563EB), // rgba(37, 99, 235, 0.15)
                            blurRadius: 16,
                            offset: Offset(0, 8),
                          ),
                        ],
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'Status Absensi Hari Ini',
                                      style: textTheme.titleMedium?.copyWith(
                                        color: Colors.white,
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      todayData != null &&
                                              todayData['server_time'] != null
                                          ? DateFormat(
                                              'EEEE, dd MMM yyyy',
                                              'id',
                                            ).format(
                                              DateTime.parse(
                                                todayData['server_time'],
                                              ),
                                            )
                                          : DateFormat(
                                              'EEEE, dd MMM yyyy',
                                              'id',
                                            ).format(DateTime.now()),
                                      style: TextStyle(
                                        color: Colors.white70,
                                        fontSize: 12,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(width: 8),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 6,
                                ),
                                decoration: BoxDecoration(
                                  color: todayData?['is_holiday'] == true
                                      ? Colors.orange.withOpacity(0.1)
                                      : todayData?['data'] != null
                                          ? Colors.green.withOpacity(0.1)
                                          : Colors.red.withOpacity(0.1),
                                  borderRadius: BorderRadius.circular(9999),
                                ),
                                child: Text(
                                  todayData?['is_holiday'] == true
                                      ? 'HARI LIBUR'
                                      : todayData?['data'] != null
                                          ? (todayData!['data']['status']
                                                    as String)
                                                .toUpperCase()
                                          : 'BELUM ABSEN',
                                  style: TextStyle(
                                    color: todayData?['is_holiday'] == true
                                        ? Colors.orange
                                        : todayData?['data'] != null
                                            ? Colors.green
                                            : Colors.red,
                                    fontSize: 10,
                                    fontWeight: FontWeight.bold,
                                    letterSpacing: 1.0,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: stackLg),
                          Row(
                            children: [
                              Expanded(
                                child: Container(
                                  padding: const EdgeInsets.all(12),
                                  decoration: BoxDecoration(
                                    color: Colors.white.withOpacity(0.1),
                                    borderRadius: BorderRadius.circular(
                                      AppRadius.lg,
                                    ),
                                    border: Border.all(
                                      color: Colors.white.withOpacity(0.1),
                                    ),
                                  ),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        'Check In',
                                        style: TextStyle(
                                          color: Colors.white70,
                                          fontSize: 12,
                                        ),
                                      ),
                                      SizedBox(height: 4),
                                      Text(
                                        formatToWita(
                                          todayData?['data']?['check_in'],
                                        ),
                                        style: TextStyle(
                                          color: Colors.white,
                                          fontSize: 18,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Container(
                                  padding: const EdgeInsets.all(12),
                                  decoration: BoxDecoration(
                                    color: Colors.white.withOpacity(0.1),
                                    borderRadius: BorderRadius.circular(
                                      AppRadius.lg,
                                    ),
                                    border: Border.all(
                                      color: Colors.white.withOpacity(0.1),
                                    ),
                                  ),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        'Check Out',
                                        style: TextStyle(
                                          color: Colors.white70,
                                          fontSize: 12,
                                        ),
                                      ),
                                      SizedBox(height: 4),
                                      Text(
                                        formatToWita(
                                          todayData?['data']?['check_out'],
                                        ),
                                        style: TextStyle(
                                          color: Colors.white,
                                          fontSize: 18,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: stackLg),
                          if (todayData?['data']?['photo_path'] != null ||
                              todayData?['data']?['photo_checkout'] !=
                                  null) ...[
                            Row(
                              children: [
                                if (todayData?['data']?['photo_path'] != null)
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        const Text(
                                          'Foto Check In',
                                          style: TextStyle(
                                            color: Colors.white70,
                                            fontSize: 12,
                                          ),
                                        ),
                                        const SizedBox(height: 8),
                                        Container(
                                          height: 80,
                                          width: 80,
                                          decoration: BoxDecoration(
                                            borderRadius: BorderRadius.circular(
                                              AppRadius.lg,
                                            ),
                                            border: Border.all(
                                              color: Colors.white.withOpacity(
                                                0.3,
                                              ),
                                              width: 2,
                                            ),
                                            image: DecorationImage(
                                              image: NetworkImage(
                                                '${ApiConstants.baseUrl}/attendance/photo/${todayData!['data']['photo_path'].split('/').last}',
                                                headers: token != null
                                                    ? {
                                                        'Authorization':
                                                            'Bearer $token',
                                                      }
                                                    : null,
                                              ),
                                              fit: BoxFit.cover,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                if (todayData?['data']?['photo_path'] !=
                                        null &&
                                    todayData?['data']?['photo_checkout'] !=
                                        null)
                                  const SizedBox(width: 16),
                                if (todayData?['data']?['photo_checkout'] !=
                                    null)
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        const Text(
                                          'Foto Check Out',
                                          style: TextStyle(
                                            color: Colors.white70,
                                            fontSize: 12,
                                          ),
                                        ),
                                        const SizedBox(height: 8),
                                        Container(
                                          height: 80,
                                          width: 80,
                                          decoration: BoxDecoration(
                                            borderRadius: BorderRadius.circular(
                                              AppRadius.lg,
                                            ),
                                            border: Border.all(
                                              color: Colors.white.withOpacity(
                                                0.3,
                                              ),
                                              width: 2,
                                            ),
                                            image: DecorationImage(
                                              image: NetworkImage(
                                                '${ApiConstants.baseUrl}/attendance/photo/${todayData!['data']['photo_checkout'].split('/').last}',
                                                headers: token != null
                                                    ? {
                                                        'Authorization':
                                                            'Bearer $token',
                                                      }
                                                    : null,
                                              ),
                                              fit: BoxFit.cover,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                              ],
                            ),
                            const SizedBox(height: stackLg),
                          ],
                          SizedBox(
                            width: double.infinity,
                            child:
                                ElevatedButton.styleFrom(
                                  backgroundColor: !isActive
                                      ? const Color(0xFFDC2626)
                                      : (todayData?['is_holiday'] == true
                                          ? const Color(0xFFF59E0B)
                                          : AppColors.surfaceContainerLowest),
                                  foregroundColor: !isActive ||
                                          todayData?['is_holiday'] == true
                                      ? Colors.white
                                      : AppColors.primary,
                                  elevation: !isActive ||
                                          todayData?['is_holiday'] == true
                                      ? 3
                                      : 0,
                                  shadowColor: !isActive
                                      ? const Color(0xFFDC2626).withOpacity(0.4)
                                      : (todayData?['is_holiday'] == true
                                          ? const Color(0xFFF59E0B)
                                              .withOpacity(0.4)
                                          : null),
                                  padding: const EdgeInsets.symmetric(
                                    vertical: 16,
                                    horizontal: 16,
                                  ),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(
                                      AppRadius.card,
                                    ),
                                    side: !isActive
                                        ? const BorderSide(
                                            color: Color(0xFFEF4444),
                                            width: 1.2,
                                          )
                                        : (todayData?['is_holiday'] == true
                                            ? const BorderSide(
                                                color: Color(0xFFFBBF24),
                                                width: 1.2,
                                              )
                                            : BorderSide.none),
                                  ),
                                ).buildElevatedButton(
                                  onPressed: isLoading
                                      ? () {}
                                      : (!isActive
                                          ? () {
                                              ScaffoldMessenger.of(context)
                                                  .showSnackBar(
                                                const SnackBar(
                                                    content: Text(
                                                        'Anda sudah tidak aktif sebagai peserta magang.')),
                                              );
                                            }
                                          : (todayData?['is_holiday'] == true
                                              ? () {
                                                  ScaffoldMessenger.of(context)
                                                      .showSnackBar(
                                                    const SnackBar(
                                                        content: Text(
                                                            'Hari ini adalah hari libur, absensi ditutup.')),
                                                  );
                                                }
                                              : () {
                                                  bool hasCheckedIn =
                                                      todayData?['data']
                                                              ?['check_in'] !=
                                                          null;
                                                  bool hasCheckedOut =
                                                      todayData?['data']
                                                              ?['check_out'] !=
                                                          null;

                                                  if (!hasCheckedIn) {
                                                    _showCheckInStatusModal();
                                                  } else if (!hasCheckedOut) {
                                                    _handleCheckInOut(false);
                                                  }
                                                })),
                                  child: Row(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      if (isLoading)
                                        const SizedBox(
                                          width: 20,
                                          height: 20,
                                          child: CircularProgressIndicator(
                                            strokeWidth: 2,
                                          ),
                                        )
                                      else ...[
                                        if (todayData?['is_holiday'] != true) ...[
                                          Icon(
                                            !isActive
                                                ? Icons.block
                                                : (todayData?['data']?['check_in'] ==
                                                        null
                                                    ? Icons.login
                                                    : Icons.logout),
                                            size: !isActive ? 22 : 20,
                                            color: !isActive ? Colors.white : null,
                                          ),
                                          const SizedBox(width: 8),
                                        ],
                                        Expanded(
                                          child: Text(
                                            !isActive
                                                ? 'Anda Sudah Tidak Aktif Sebagai Peserta Magang'
                                                : (todayData?['is_holiday'] ==
                                                        true
                                                    ? 'Hari Libur'
                                                    : (todayData?['data']?['check_in'] ==
                                                            null
                                                        ? 'Check In Sekarang'
                                                        : (todayData?['data']?['check_out'] ==
                                                                null
                                                            ? 'Check Out'
                                                            : 'Sudah Selesai'))),
                                            textAlign: TextAlign.center,
                                            style: TextStyle(
                                              fontWeight: !isActive ||
                                                      todayData?['is_holiday'] ==
                                                          true
                                                  ? FontWeight.w700
                                                  : FontWeight.bold,
                                              fontSize:
                                                  !isActive ? 13.5 : 16,
                                              letterSpacing: !isActive ||
                                                      todayData?['is_holiday'] ==
                                                          true
                                                  ? 0.3
                                                  : 0.0,
                                              height: !isActive ||
                                                      todayData?['is_holiday'] ==
                                                          true
                                                  ? 1.3
                                                  : 1.2,
                                              color: !isActive ||
                                                      todayData?['is_holiday'] ==
                                                          true
                                                  ? Colors.white
                                                  : null,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ],
                                  ),
                                ),
                          ),
                        ],
                      ),
                    ),
                  const SizedBox(height: stackLg),

                  // Ringkasan Kegiatan
                  Text('Ringkasan Kegiatan', style: textTheme.titleMedium),
                  const SizedBox(height: 12),
                  GridView.count(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    crossAxisCount: isWide ? 4 : 2,
                    crossAxisSpacing: 12,
                    mainAxisSpacing: 12,
                    childAspectRatio: 1.2,
                    children: [
                      _buildBentoItem(
                        textTheme: textTheme,
                        borderColor: AppColors.secondary,
                        iconColor: AppColors.secondary,
                        icon: Icons.event_available,
                        value: historySummary['hadir']?.toString() ?? auth.user?['summary']?['hadir']?.toString() ?? '-',
                        label: 'Hadir',
                      ),
                      _buildBentoItem(
                        textTheme: textTheme,
                        borderColor: AppColors.tertiary,
                        iconColor: AppColors.tertiary,
                        icon: Icons.medical_services,
                        value: historySummary['sakit']?.toString() ?? auth.user?['summary']?['sakit']?.toString() ?? '-',
                        label: 'Sakit',
                      ),
                      _buildBentoItem(
                        textTheme: textTheme,
                        borderColor: Colors.orange,
                        iconColor: Colors.orange,
                        icon: Icons.assignment_late,
                        value: historySummary['izin']?.toString() ?? auth.user?['summary']?['izin']?.toString() ?? '-',
                        label: 'Izin',
                      ),
                      _buildBentoItem(
                        textTheme: textTheme,
                        borderColor: AppColors.primary,
                        iconColor: AppColors.primary,
                        icon: Icons.assignment,
                        value:
                            auth
                                .user?['summary']?['logbook']
                                ?.toString() ??
                            '-',
                        label: 'Logbook',
                      ),
                      _buildBentoItem(
                        textTheme: textTheme,
                        borderColor: const Color(0xFF005236),
                        iconColor: const Color(0xFF005236),
                        icon: Icons.psychology,
                        value:
                            auth
                                .user?['summary']?['micro_skill']
                                ?.toString() ??
                            '-',
                        label: 'Micro Skill',
                        onTap: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (context) => const MicroSkillPage(),
                            ),
                          );
                        },
                      ),
                      _buildBentoItem(
                        textTheme: textTheme,
                        borderColor: AppColors.error,
                        iconColor: AppColors.error,
                        icon: Icons.event_busy,
                        value: historySummary['alfa']?.toString() ?? 
                            (auth.user?['summary']?['alfa'] ?? 
                             auth.user?['summary']?['alpha'])?.toString() ?? '-',
                        label: 'Alfa',
                      ),
                    ],
                  ),
                  const SizedBox(height: stackLg),

                  // Akses Cepat
                  Text('Akses Cepat', style: textTheme.titleMedium),
                  const SizedBox(height: 12),
                  Column(
                    children: [
                      _buildQuickLink(
                        icon: Icons.history,
                        title: 'Riwayat Absensi',
                        onTap: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => const HistoryScreen(),
                            ),
                          );
                        },
                      ),
                    ],
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildBentoItem({
    required TextTheme textTheme,
    required Color borderColor,
    required Color iconColor,
    required IconData icon,
    required String value,
    required String label,
    bool hasProBadge = false,
    VoidCallback? onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AppRadius.card),
      child: Container(
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          color: AppColors.surfaceContainerLowest,
          borderRadius: BorderRadius.circular(AppRadius.card),
          border: Border.all(color: Colors.grey.withOpacity(0.2), width: 1),
          boxShadow: const [
            BoxShadow(
              color: Color(0x0A000000), // Very soft black shadow
              blurRadius: 10,
              offset: Offset(0, 2),
            ),
          ],
        ),
        child: Stack(
          children: [
            // Subtle gray watermark icon
            Positioned(
              right: -12,
              bottom: -12,
              child: Icon(icon, size: 72, color: Colors.grey.withOpacity(0.05)),
            ),
            // Main content
            Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: iconColor.withOpacity(0.1),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(icon, color: iconColor, size: 20),
                  ),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Text(
                            value,
                            style: textTheme.headlineMedium?.copyWith(
                              height: 1.1,
                              fontWeight: FontWeight.bold,
                              color: AppColors.onSurface,
                            ),
                          ),
                          if (hasProBadge) ...[
                            const SizedBox(width: 6),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 6,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                color: iconColor.withOpacity(0.1),
                                borderRadius: BorderRadius.circular(9999),
                              ),
                              child: Text(
                                'PRO',
                                style: TextStyle(
                                  color: iconColor,
                                  fontSize: 8,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(
                        label,
                        style: textTheme.labelMedium?.copyWith(
                          color: AppColors.outline,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildQuickLink({
    required IconData icon,
    required String title,
    required VoidCallback onTap,
  }) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppRadius.card),
        child: Ink(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          decoration: BoxDecoration(
            color: AppColors.surfaceContainerLowest,
            borderRadius: BorderRadius.circular(AppRadius.card),
            boxShadow: const [
              BoxShadow(
                color: Color(0x0D000000),
                blurRadius: 20,
                offset: Offset(0, 4),
              ),
            ],
          ),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: AppColors.primary.withOpacity(0.05),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.history,
                  color: AppColors.primary,
                  size: 20,
                ),
              ).replaceWidgetIfIconDiffers(icon),
              const SizedBox(width: 16),
              Expanded(
                child: Text(
                  title,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                    color: AppColors.onSurface,
                  ),
                ),
              ),
              const Icon(Icons.chevron_right, color: AppColors.outlineVariant),
            ],
          ),
        ),
      ),
    );
  }
}

// Helper extension to dynamically replace widgets in helper methods
extension _WidgetHelper on Widget {
  Widget replaceWidgetIfIconDiffers(IconData newIcon) {
    if (this is Container) {
      final container = this as Container;
      if (container.child is Icon) {
        return Container(
          padding: container.padding,
          decoration: container.decoration,
          child: Icon(newIcon, color: AppColors.primary, size: 20),
        );
      }
    }
    return this;
  }
}

extension _ButtonHelper on ButtonStyle {
  Widget buildElevatedButton({
    required VoidCallback onPressed,
    required Widget child,
  }) {
    return ElevatedButton(onPressed: onPressed, style: this, child: child);
  }
}
