import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../../../profile/widgets/profile_avatar_button.dart';
import '../../../../models/sharing_session.dart';
import '../../../../shared/theme/app_theme.dart';
import '../../../../shared/widgets/m_ui.dart';
import '../providers/sharing_session_provider.dart';
import 'sharing_session_detail_page.dart';

class SharingSessionPage extends StatefulWidget {
  const SharingSessionPage({super.key});

  @override
  State<SharingSessionPage> createState() => _SharingSessionPageState();
}

class _SharingSessionPageState extends State<SharingSessionPage> {
  static const _tone = AppTone.sharing;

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
    final involved = provider.sessions.where((s) => s.isSpeaker || s.isModerator).length;

    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: false,
        titleSpacing: 16,
        title: const BrandTitle(),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh_rounded, color: AppColors.outline),
            onPressed: _fetchSessions,
            tooltip: 'Segarkan Data',
          ),
          const SizedBox(width: 4),
          const ProfileAvatarButton(fallbackName: 'Peserta'),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: _fetchSessions,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(parent: BouncingScrollPhysics()),
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
          children: [
            MPageHeader(
              tone: _tone,
              icon: Icons.forum_rounded,
              title: 'Sharing Session',
              subtitle: 'Agenda diskusi dan transfer pengetahuan antar peserta magang.',
              bottom: provider.hasLoaded && provider.error == null
                  ? Row(
                      children: [
                        Expanded(child: _headerStat('Total Sesi', '${provider.sessions.length}', Icons.event_note_rounded)),
                        const SizedBox(width: 10),
                        Expanded(child: _headerStat('Tugas Saya', '$involved', Icons.mic_rounded)),
                      ],
                    )
                  : null,
            ),
            const SizedBox(height: 16),
            if (provider.isLoading || !provider.hasLoaded)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 48),
                child: Center(child: CircularProgressIndicator()),
              )
            else if (provider.error != null)
              MCard(
                child: MEmpty(
                  icon: Icons.cloud_off_rounded,
                  title: provider.error!,
                  action: ElevatedButton.icon(
                    onPressed: _fetchSessions,
                    icon: const Icon(Icons.refresh_rounded),
                    label: const Text('Coba Lagi'),
                  ),
                ),
              )
            else if (provider.sessions.isEmpty)
              const MCard(
                child: MEmpty(icon: Icons.event_note_rounded, title: 'Belum ada jadwal Sharing Session.'),
              )
            else ...[
              for (final monday in pageWeekKeys) ...[
                _buildWeekHeader(_getWeekTitle(monday), _getWeekDateRange(monday), groupedSessions[monday]!.length),
                const SizedBox(height: 10),
                for (final session in groupedSessions[monday]!) ...[
                  _buildSessionCard(session),
                  const SizedBox(height: 10),
                ],
                const SizedBox(height: 10),
              ],
              MPagination(
                currentPage: provider.currentPage,
                lastPage: provider.lastPage,
                onPageChanged: provider.goToPage,
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _headerStat(String label, String value, IconData icon) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.75),
        borderRadius: BorderRadius.circular(AppRadius.xl),
        border: Border.all(color: _tone.line),
      ),
      child: Row(
        children: [
          Icon(icon, size: 18, color: _tone.icon),
          const SizedBox(width: 8),
          Expanded(
            child: Text(label, style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: _tone.fg)),
          ),
          Text(value, style: monoStyle(fontSize: 17)),
        ],
      ),
    );
  }

  Widget _buildWeekHeader(String title, String dateRange, int count) {
    return Row(
      children: [
        MIconChip(icon: Icons.calendar_month_rounded, tone: _tone, size: 32),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 14, color: AppColors.onSurface)),
              Text(dateRange, style: const TextStyle(fontSize: 11.5, color: AppColors.outline)),
            ],
          ),
        ),
        MBadge.tone('$count Sesi', _tone),
      ],
    );
  }

  Widget _buildSessionCard(SharingSession session) {
    final isUserInvolved = session.isSpeaker || session.isModerator;
    final date = DateTime.tryParse(session.sessionDate ?? '');

    return Material(
      color: AppColors.surfaceContainerLowest,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.card),
        side: BorderSide(color: isUserInvolved ? _tone.icon.withValues(alpha: 0.55) : AppColors.cardBorder),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => SharingSessionDetailPage(sessionId: session.id, session: session),
            ),
          );
        },
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 50,
                padding: const EdgeInsets.symmetric(vertical: 8),
                decoration: BoxDecoration(
                  color: _tone.bg,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: _tone.line),
                ),
                child: Column(
                  children: [
                    Text(date != null ? DateFormat('dd').format(date) : '--', style: monoStyle(fontSize: 18, color: _tone.fg)),
                    Text(
                      date != null ? DateFormat('MMM', 'id').format(date).toUpperCase() : '',
                      style: TextStyle(fontSize: 10, fontWeight: FontWeight.w800, color: _tone.fg),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (session.isSpeaker || session.isModerator || session.evaluationIsOpen) ...[
                      Wrap(
                        spacing: 6,
                        runSpacing: 6,
                        children: [
                          if (session.isSpeaker) MBadge.tone('Pemateri', AppTone.blue, icon: Icons.mic_rounded),
                          if (session.isModerator) MBadge.tone('Moderator', AppTone.violet, icon: Icons.support_agent_rounded),
                          if (session.evaluationIsOpen) MBadge.tone('Evaluasi Dibuka', AppTone.green, icon: Icons.fact_check_rounded),
                        ],
                      ),
                      const SizedBox(height: 8),
                    ],
                    Text(
                      session.title ?? 'Tanpa Judul',
                      style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 14.5, height: 1.3, color: AppColors.onSurface),
                    ),
                    const SizedBox(height: 6),
                    Text.rich(
                      TextSpan(children: [
                        const TextSpan(text: 'Pemateri: '),
                        TextSpan(
                          text: session.speakerName ?? '-',
                          style: const TextStyle(fontWeight: FontWeight.w700, color: AppColors.onSurface),
                        ),
                      ]),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 12, color: AppColors.outline),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: [
                        MBadge(
                          text: '${session.startTime != null && session.startTime!.length >= 5 ? session.startTime!.substring(0, 5) : (session.startTime ?? '-')} WITA',
                          icon: Icons.schedule_rounded,
                          background: const Color(0xFFE0F2FE),
                          foreground: const Color(0xFF0369A1),
                        ),
                        if (session.location != null && session.location!.isNotEmpty)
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
              const Padding(
                padding: EdgeInsets.only(left: 4, top: 2),
                child: Icon(Icons.chevron_right_rounded, color: AppColors.outlineVariant),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
