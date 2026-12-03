import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../../../core/constants.dart';
import '../../../shared/theme/app_theme.dart';
import '../../../shared/utils/date_formatter.dart';
import '../../auth/providers/auth_provider.dart';
import '../providers/attendance_history_provider.dart';

class HistoryScreen extends StatefulWidget {
  final Function(int)? onNavigate;

  const HistoryScreen({super.key, this.onNavigate});

  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _fetchHistory());
  }

  /// Muat halaman [page] (default: halaman aktif) dan tampilkan error bila gagal.
  Future<void> _fetchHistory({int? page}) async {
    try {
      final provider = context.read<AttendanceHistoryProvider>();
      if (page != null && page != provider.currentPage) {
        await provider.goToPage(page);
      } else {
        await provider.fetchHistory(page: page);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Gagal memuat history: $e')));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final textTheme = theme.textTheme;
    final auth = context.watch<AuthProvider>();
    final history = context.watch<AttendanceHistoryProvider>();
    final records = history.records;
    final historySummary = history.summary;
    final currentPage = history.currentPage;
    final token = auth.token;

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
              onTap: () {
                widget.onNavigate?.call(5);
              },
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
              await _fetchHistory(page: 1);
            },
            child: SingleChildScrollView(
              physics: const AlwaysScrollableScrollPhysics(parent: BouncingScrollPhysics()),
              padding: const EdgeInsets.only(
              left: containerMargin,
              right: containerMargin,
              top: stackMd,
              bottom: 100, // Bottom navigation height compensation
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Header Title & Action Button
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Riwayat Absensi', style: textTheme.headlineLarge),
                    const SizedBox(height: 4),
                    Text(
                      'Pantau kehadiran dan performa magang harian Anda di sini.',
                      style: textTheme.bodyMedium?.copyWith(
                        color: AppColors.outline,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: stackLg),

                // Stats Summary Cards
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
                      value: historySummary['hadir']?.toString() ?? '-',
                      label: 'Hadir',
                    ),
                    _buildBentoItem(
                      textTheme: textTheme,
                      borderColor: AppColors.tertiary,
                      iconColor: AppColors.tertiary,
                      icon: Icons.medical_services,
                      value: historySummary['sakit']?.toString() ?? '-',
                      label: 'Sakit',
                    ),
                    _buildBentoItem(
                      textTheme: textTheme,
                      borderColor: Colors.orange,
                      iconColor: Colors.orange,
                      icon: Icons.assignment_late,
                      value: historySummary['izin']?.toString() ?? '-',
                      label: 'Izin',
                    ),
                    _buildBentoItem(
                      textTheme: textTheme,
                      borderColor: AppColors.error,
                      iconColor: AppColors.error,
                      icon: Icons.event_busy,
                      value: historySummary['alfa']?.toString() ?? '-',
                      label: 'Alfa',
                    ),
                  ],
                ),
                const SizedBox(height: stackLg),

                // "+ Absensi Baru" Action Button
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(AppRadius.card),
                      ),
                      elevation: 0,
                    ),
                    onPressed: () {},
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(Icons.add, size: 22),
                        const SizedBox(width: 8),
                        Text(
                          'Absensi Baru',
                          style: textTheme.titleMedium?.copyWith(
                            color: Colors.white,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: stackLg),

                // Attendance List Container
                Container(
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
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Padding(
                        padding: const EdgeInsets.all(stackMd),
                        child: Text(
                          'Data Absensi',
                          style: textTheme.titleMedium,
                        ),
                      ),
                      const Divider(
                        height: 1,
                        color: AppColors.surfaceContainerLow,
                      ),

                      // Records ListView
                      ListView.separated(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        itemCount: records.length,
                        separatorBuilder: (context, index) => const Divider(
                          height: 1,
                          color: AppColors.surfaceContainerLow,
                        ),
                        itemBuilder: (context, index) {
                          final record = records[index];
                          final dateStr = record['date'] ?? '';
                          final dateObj = DateTime.tryParse(dateStr);
                          final displayDate = dateObj != null
                              ? DateFormat(
                                  'EEEE, dd MMM yyyy',
                                  'id',
                                ).format(dateObj)
                              : dateStr;
                          final status = (record['status'] as String? ?? 'Alfa')
                              .toUpperCase();
                          final checkIn = formatToWita(record['check_in']);
                          final checkOut = formatToWita(record['check_out']);
                          final photoCheckIn = record['photo_path'];
                          final photoCheckOut = record['photo_checkout'];

                          return Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 16,
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    // Date & Week Info
                                    Expanded(
                                      flex: 3,
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            displayDate,
                                            style: const TextStyle(
                                              fontWeight: FontWeight.bold,
                                              fontSize: 14,
                                              color: AppColors.onSurface,
                                            ),
                                          ),
                                          const SizedBox(height: 2),
                                          const Text(
                                            'Riwayat Absen',
                                            style: TextStyle(
                                              fontSize: 11,
                                              color: AppColors.outline,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),

                                    // Status Badge
                                    Expanded(
                                      flex: 2,
                                      child: Container(
                                        padding: const EdgeInsets.symmetric(
                                          vertical: 4,
                                          horizontal: 8,
                                        ),
                                        decoration: BoxDecoration(
                                          color: status == 'HADIR'
                                              ? AppColors.primary.withOpacity(
                                                  0.1,
                                                )
                                              : AppColors.outlineVariant
                                                    .withOpacity(0.1),
                                          borderRadius: BorderRadius.circular(
                                            4,
                                          ),
                                        ),
                                        child: Text(
                                          status,
                                          textAlign: TextAlign.center,
                                          style: TextStyle(
                                            fontSize: 10,
                                            fontWeight: FontWeight.bold,
                                            color: status == 'HADIR'
                                                ? AppColors.primary
                                                : AppColors.outlineVariant,
                                          ),
                                        ),
                                      ),
                                    ),

                                    // Time Info
                                    Expanded(
                                      flex: 2,
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.end,
                                        children: [
                                          Text(
                                            checkIn,
                                            style: const TextStyle(
                                              fontSize: 12,
                                              fontWeight: FontWeight.bold,
                                              color: AppColors.primary,
                                            ),
                                          ),
                                          const SizedBox(height: 2),
                                          Text(
                                            checkOut,
                                            style: const TextStyle(
                                              fontSize: 11,
                                              color: AppColors.outline,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                                if (photoCheckIn != null ||
                                    photoCheckOut != null)
                                  const SizedBox(height: 12),
                                if (photoCheckIn != null ||
                                    photoCheckOut != null)
                                  Row(
                                    children: [
                                      if (photoCheckIn != null)
                                        _buildPhotoThumbnail(
                                          photoCheckIn,
                                          'In',
                                          token,
                                        ),
                                      if (photoCheckIn != null &&
                                          photoCheckOut != null)
                                        const SizedBox(width: 8),
                                      if (photoCheckOut != null)
                                        _buildPhotoThumbnail(
                                          photoCheckOut,
                                          'Out',
                                          token,
                                        ),
                                    ],
                                  ),
                              ],
                            ),
                          );
                        },
                      ),

                      // Pagination Controls
                      Container(
                        padding: const EdgeInsets.all(16),
                        decoration: const BoxDecoration(
                          color: AppColors.surfaceContainerLow,
                          borderRadius: BorderRadius.only(
                            bottomLeft: Radius.circular(AppRadius.card),
                            bottomRight: Radius.circular(AppRadius.card),
                          ),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Row(
                              children: [
                                _buildPageArrow(Icons.chevron_left, () {
                                  if (currentPage > 1) {
                                    _fetchHistory(page: currentPage - 1);
                                  }
                                }),
                                const SizedBox(width: 4),
                                Builder(
                                  builder: (context) {
                                    final lastPage = history.lastPage;
                                    List<Widget> buttons = [];
                                    for (int i = 1; i <= lastPage; i++) {
                                      if (i == 1 || i == lastPage || (i >= currentPage - 1 && i <= currentPage + 1)) {
                                        buttons.add(
                                          GestureDetector(
                                            onTap: () {
                                              if (currentPage != i) {
                                                _fetchHistory(page: i);
                                              }
                                            },
                                            child: Padding(
                                              padding: const EdgeInsets.only(right: 4),
                                              child: _buildPageNumButton('$i', currentPage == i),
                                            ),
                                          ),
                                        );
                                      } else if (i == currentPage - 2 || i == currentPage + 2) {
                                        buttons.add(
                                          const Padding(
                                            padding: EdgeInsets.only(right: 4, left: 4),
                                            child: Text('...'),
                                          ),
                                        );
                                      }
                                    }
                                    return Row(children: buttons);
                                  },
                                ),
                                _buildPageArrow(Icons.chevron_right, () {
                                  final lastPage = history.lastPage;
                                  if (currentPage < lastPage) {
                                    _fetchHistory(page: currentPage + 1);
                                  }
                                }),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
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
  }) {
    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: AppColors.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(AppRadius.card),
        border: Border.all(color: Colors.grey.withOpacity(0.2), width: 1),
        boxShadow: const [
          BoxShadow(
            color: Color(0x05000000),
            blurRadius: 10,
            offset: Offset(0, 2),
          ),
        ],
      ),
      child: Stack(
        children: [
          Positioned(
            right: -10,
            bottom: -10,
            child: Icon(
              icon,
              size: 60,
              color: borderColor.withOpacity(0.1),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: borderColor.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Icon(
                        icon,
                        color: iconColor,
                        size: 20,
                      ),
                    ),
                  ],
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      value,
                      style: textTheme.headlineMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                        color: AppColors.onSurface,
                      ),
                    ),
                    Text(
                      label,
                      style: textTheme.labelMedium?.copyWith(
                        color: AppColors.outline,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPageArrow(IconData icon, VoidCallback onTap) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(8),
        child: Container(
          width: 32,
          height: 32,
          decoration: BoxDecoration(
            border: Border.all(color: AppColors.outlineVariant),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Icon(icon, size: 16, color: AppColors.onSurface),
        ),
      ),
    );
  }

  Widget _buildPhotoThumbnail(String path, String label, String? token) {
    if (token == null) return const SizedBox();
    final filename = path.split('/').last;
    final url = '${ApiConstants.baseUrl}/attendance/photo/$filename';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(fontSize: 10, color: AppColors.outline),
        ),
        const SizedBox(height: 4),
        ClipRRect(
          borderRadius: BorderRadius.circular(4),
          child: Image.network(
            url,
            headers: {'Authorization': 'Bearer $token'},
            width: 50,
            height: 50,
            fit: BoxFit.cover,
            errorBuilder: (context, error, stackTrace) => Container(
              width: 50,
              height: 50,
              color: AppColors.surfaceContainerHigh,
              child: const Icon(
                Icons.broken_image,
                size: 20,
                color: AppColors.outline,
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildPageNumButton(String num, bool isActive) {
    return Container(
      width: 32,
      height: 32,
      decoration: BoxDecoration(
        color: isActive ? AppColors.primary : Colors.transparent,
        border: isActive ? null : Border.all(color: AppColors.outlineVariant),
        borderRadius: BorderRadius.circular(8),
      ),
      alignment: Alignment.center,
      child: Text(
        num,
        style: TextStyle(
          color: isActive ? Colors.white : AppColors.onSurface,
          fontSize: 12,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }
}
