import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../../../models/sharing_session.dart';
import '../../../shared/theme/app_theme.dart';
import '../providers/sharing_session_provider.dart';
import 'sharing_session_detail_page.dart';

class SharingSessionPage extends StatefulWidget {
  const SharingSessionPage({super.key});

  @override
  State<SharingSessionPage> createState() => _SharingSessionPageState();
}

class _SharingSessionPageState extends State<SharingSessionPage> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _fetchSessions());
  }

  /// Error sudah disimpan di provider dan ditampilkan di layar.
  Future<void> _fetchSessions() async {
    try {
      await context.read<SharingSessionProvider>().fetchSessions();
    } catch (_) {}
  }

  String _formatDate(String? dateStr) {
    if (dateStr == null) return '-';
    try {
      final date = DateTime.parse(dateStr);
      return DateFormat('dd MMMM yyyy', 'id').format(date);
    } catch (e) {
      return dateStr;
    }
  }

  String _getWeekTitle(DateTime monday) {
    final now = DateTime.now();
    final currentMonday = DateTime(now.year, now.month, now.day)
        .subtract(Duration(days: now.weekday - 1));
    final diffDays = monday.difference(currentMonday).inDays;

    if (diffDays == 0) {
      return 'Minggu Ini';
    } else if (diffDays == 7) {
      return 'Minggu Depan';
    } else if (diffDays == -7) {
      return 'Minggu Lalu';
    } else {
      final weekNum = ((monday.day - 1) ~/ 7) + 1;
      final monthYear = DateFormat('MMMM yyyy', 'id').format(monday);
      return 'Minggu ke-$weekNum • $monthYear';
    }
  }

  String _getWeekDateRange(DateTime monday) {
    final sunday = monday.add(const Duration(days: 6));
    final startStr = DateFormat('d MMM', 'id').format(monday);
    final endStr = DateFormat('d MMM yyyy', 'id').format(sunday);
    return '$startStr - $endStr';
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<SharingSessionProvider>();
    final groupedSessions = provider.groupedByWeek;
    final pageWeekKeys = provider.pageWeekKeys;
    final lastPage = provider.lastPage;

    return Scaffold(
      backgroundColor: AppColors.surface,
      appBar: AppBar(
        title: const Text(
          'Sharing Session',
          style: TextStyle(
            fontWeight: FontWeight.bold,
            fontSize: 18,
          ),
        ),
        elevation: 0,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh_rounded),
            onPressed: _fetchSessions,
            tooltip: 'Segarkan Data',
          ),
        ],
      ),
      body: provider.isLoading || !provider.hasLoaded
          ? const Center(child: CircularProgressIndicator())
          : provider.error != null
              ? Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        provider.error!,
                        style: const TextStyle(color: AppColors.error),
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 16),
                      ElevatedButton(
                        onPressed: _fetchSessions,
                        child: const Text('Coba Lagi'),
                      ),
                    ],
                  ),
                )
              : provider.sessions.isEmpty
                  ? Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.event_note_rounded,
                            size: 64,
                            color: AppColors.outline.withOpacity(0.4),
                          ),
                          const SizedBox(height: 16),
                          const Text(
                            'Belum ada jadwal Sharing Session.',
                            style: TextStyle(
                              fontSize: 15,
                              color: AppColors.outline,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ],
                      ),
                    )
                  : Column(
                      children: [
                        Expanded(
                          child: RefreshIndicator(
                            onRefresh: _fetchSessions,
                            child: ListView.builder(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 16,
                                vertical: 12,
                              ),
                              itemCount: pageWeekKeys.length,
                              itemBuilder: (context, index) {
                                final monday = pageWeekKeys[index];
                                final weekSessions = groupedSessions[monday]!;
                                final weekTitle = _getWeekTitle(monday);
                                final dateRange = _getWeekDateRange(monday);

                                return Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    _buildWeekHeader(
                                      weekTitle,
                                      dateRange,
                                      weekSessions.length,
                                    ),
                                    const SizedBox(height: 12),
                                    ...weekSessions.map(
                                      (session) => Padding(
                                        padding: const EdgeInsets.only(
                                            bottom: 12),
                                        child: _buildSessionCard(session),
                                      ),
                                    ),
                                    const SizedBox(height: 8),
                                  ],
                                );
                              },
                            ),
                          ),
                        ),
                        _buildPaginationBar(lastPage),
                      ],
                    ),
    );
  }

  Widget _buildPaginationBar(int lastPage) {
    final provider = context.read<SharingSessionProvider>();
    final currentPage = provider.currentPage;
    return Container(
      padding: const EdgeInsets.symmetric(
        vertical: 12,
        horizontal: 16,
      ),
      decoration: BoxDecoration(
        color: AppColors.surfaceContainerLowest,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.04),
            blurRadius: 10,
            offset: const Offset(0, -2),
          ),
        ],
        border: Border(
          top: BorderSide(
            color: AppColors.outlineVariant.withOpacity(0.4),
          ),
        ),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            'Halaman $currentPage dari $lastPage',
            style: const TextStyle(
              fontSize: 12.5,
              color: AppColors.outline,
              fontWeight: FontWeight.w600,
            ),
          ),
          Row(
            children: [
              _buildPageArrow(Icons.chevron_left_rounded, currentPage > 1, () {
                if (currentPage > 1) {
                  provider.goToPage(currentPage - 1);
                }
              }),
              const SizedBox(width: 6),
              Builder(
                builder: (context) {
                  List<Widget> buttons = [];
                  for (int i = 1; i <= lastPage; i++) {
                    if (i == 1 ||
                        i == lastPage ||
                        (i >= currentPage - 1 && i <= currentPage + 1)) {
                      buttons.add(
                        GestureDetector(
                          onTap: () {
                            if (currentPage != i) {
                              provider.goToPage(i);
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
                          padding: EdgeInsets.symmetric(horizontal: 4),
                          child: Text(
                            '...',
                            style: TextStyle(
                              color: AppColors.outline,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      );
                    }
                  }
                  return Row(children: buttons);
                },
              ),
              const SizedBox(width: 2),
              _buildPageArrow(Icons.chevron_right_rounded, currentPage < lastPage, () {
                if (currentPage < lastPage) {
                  provider.goToPage(currentPage + 1);
                }
              }),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildPageNumButton(String num, bool isActive) {
    return Container(
      width: 32,
      height: 32,
      decoration: BoxDecoration(
        color: isActive ? AppColors.primary : Colors.transparent,
        border: isActive
            ? null
            : Border.all(color: AppColors.outlineVariant.withOpacity(0.6)),
        borderRadius: BorderRadius.circular(8),
      ),
      alignment: Alignment.center,
      child: Text(
        num,
        style: TextStyle(
          color: isActive ? Colors.white : AppColors.onSurface,
          fontSize: 12.5,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }

  Widget _buildPageArrow(IconData icon, bool isEnabled, VoidCallback onTap) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: isEnabled ? onTap : null,
        borderRadius: BorderRadius.circular(8),
        child: Container(
          width: 32,
          height: 32,
          decoration: BoxDecoration(
            color: isEnabled
                ? Colors.transparent
                : AppColors.surfaceContainerLow.withOpacity(0.5),
            border: Border.all(
              color: isEnabled
                  ? AppColors.outlineVariant
                  : AppColors.outlineVariant.withOpacity(0.4),
            ),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Icon(
            icon,
            size: 18,
            color: isEnabled
                ? AppColors.onSurface
                : AppColors.outline.withOpacity(0.4),
          ),
        ),
      ),
    );
  }

  Widget _buildWeekHeader(String title, String dateRange, int count) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: AppColors.surfaceContainerLow,
        borderRadius: BorderRadius.circular(AppRadius.card),
        border: Border.all(
          color: AppColors.primary.withOpacity(0.18),
          width: 1.2,
        ),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: AppColors.primary,
              borderRadius: BorderRadius.circular(10),
            ),
            child: const Icon(
              Icons.calendar_month_rounded,
              color: Colors.white,
              size: 18,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 14.5,
                    color: AppColors.primary,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  dateRange,
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppColors.outline,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
            decoration: BoxDecoration(
              color: AppColors.primary,
              borderRadius: BorderRadius.circular(99),
            ),
            child: Text(
              '$count Sesi',
              style: const TextStyle(
                color: Colors.white,
                fontSize: 11.5,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSessionCard(SharingSession session) {
    final isUserInvolved = session.isSpeaker || session.isModerator;

    return Card(
      elevation: 2,
      shadowColor: Colors.black.withOpacity(0.06),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.card),
        side: BorderSide(
          color: isUserInvolved
              ? AppColors.primary.withOpacity(0.5)
              : AppColors.outlineVariant.withOpacity(0.6),
          width: isUserInvolved ? 1.5 : 1.0,
        ),
      ),
      color: AppColors.surfaceContainerLowest,
      child: InkWell(
        onTap: () {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => SharingSessionDetailPage(
                sessionId: session.id,
                session: session,
              ),
            ),
          );
        },
        borderRadius: BorderRadius.circular(AppRadius.card),
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Status badges row
              if (session.isSpeaker ||
                  session.isModerator ||
                  session.evaluationIsOpen) ...[
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    if (session.isSpeaker)
                      _buildBadge(
                          'Pemateri', AppColors.primary, Icons.mic_rounded),
                    if (session.isModerator)
                      _buildBadge('Moderator', AppColors.secondary,
                          Icons.support_agent_rounded),
                    if (session.evaluationIsOpen)
                      _buildBadge('Evaluasi Dibuka', const Color(0xFF16A34A),
                          Icons.fact_check_rounded),
                  ],
                ),
                const SizedBox(height: 10),
              ],

              // Title
              Text(
                session.title ?? 'Tanpa Judul',
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 16,
                  height: 1.3,
                  color: AppColors.onSurface,
                ),
              ),
              const SizedBox(height: 12),

              // Divider
              Divider(
                color: AppColors.outlineVariant.withOpacity(0.4),
                height: 1,
              ),
              const SizedBox(height: 12),

              // Date & Time
              Row(
                children: [
                  const Icon(Icons.calendar_today_rounded,
                      size: 14, color: AppColors.outline),
                  const SizedBox(width: 6),
                  Text(
                    _formatDate(session.sessionDate),
                    style: const TextStyle(
                      fontSize: 12.5,
                      color: AppColors.outline,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  const SizedBox(width: 14),
                  const Icon(Icons.access_time_rounded,
                      size: 14, color: AppColors.outline),
                  const SizedBox(width: 6),
                  Text(
                    session.startTime?.substring(0, 5) ?? '-',
                    style: const TextStyle(
                      fontSize: 12.5,
                      color: AppColors.outline,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),

              // Speaker & Location row
              Row(
                children: [
                  const Icon(Icons.person_rounded,
                      size: 15, color: AppColors.primary),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      'Pemateri: ${session.speakerName ?? '-'}',
                      style: const TextStyle(
                        fontSize: 12.5,
                        color: AppColors.onSurface,
                        fontWeight: FontWeight.w600,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  if (session.location != null &&
                      session.location!.isNotEmpty) ...[
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(
                        color: AppColors.surfaceContainerHigh,
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(Icons.location_on_rounded,
                              size: 12, color: AppColors.primary),
                          const SizedBox(width: 4),
                          ConstrainedBox(
                            constraints: const BoxConstraints(maxWidth: 110),
                            child: Text(
                              session.location!,
                              style: const TextStyle(
                                fontSize: 11,
                                color: AppColors.onSurface,
                                fontWeight: FontWeight.w600,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildBadge(String label, Color color, IconData icon) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3.5),
      decoration: BoxDecoration(
        color: color.withOpacity(0.12),
        borderRadius: BorderRadius.circular(99),
        border: Border.all(color: color.withOpacity(0.3), width: 1),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 13, color: color),
          const SizedBox(width: 5),
          Text(
            label,
            style: TextStyle(
              color: color,
              fontSize: 11,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}
