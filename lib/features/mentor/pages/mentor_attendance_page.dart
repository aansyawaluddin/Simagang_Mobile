import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../../../shared/theme/app_theme.dart';
import '../../../shared/utils/date_formatter.dart';
import '../../../shared/widgets/m_ui.dart';
import '../providers/mentor_providers.dart';
import '../widgets/mentor_widgets.dart';
import 'mentor_intern_detail_page.dart';
import 'mentor_navigation.dart';

/// Rekap absensi anak bimbingan dengan filter peserta, status, dan tanggal.
class MentorAttendancePage extends StatefulWidget {
  final ValueChanged<int> onNavigate;
  const MentorAttendancePage({super.key, required this.onNavigate});

  @override
  State<MentorAttendancePage> createState() => _MentorAttendancePageState();
}

class _MentorAttendancePageState extends State<MentorAttendancePage> {
  static const _tone = MentorTone.attendance;
  static final _apiDate = DateFormat('yyyy-MM-dd');

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final provider = context.read<MentorAttendanceProvider>();
      if (!provider.loaded && !provider.isLoading) provider.fetch(page: 1);
    });
  }

  Future<void> _pickRange(MentorAttendanceProvider provider) async {
    final from = DateTime.tryParse(provider.filters['date_from']?.toString() ?? '');
    final to = DateTime.tryParse(provider.filters['date_to']?.toString() ?? '');
    final now = DateTime.now();

    final range = await showDateRangePicker(
      context: context,
      firstDate: DateTime(now.year - 3),
      lastDate: DateTime(now.year, now.month, now.day),
      initialDateRange: from != null && to != null ? DateTimeRange(start: from, end: to) : null,
      helpText: 'Pilih rentang tanggal',
    );
    if (range == null) return;
    provider.setFilters({'date_from': _apiDate.format(range.start), 'date_to': _apiDate.format(range.end)});
  }

  void _openIntern(dynamic id) {
    if (id is! int) return;
    Navigator.push(context, MaterialPageRoute(builder: (_) => MentorInternDetailPage(internId: id)));
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<MentorAttendanceProvider>();
    final f = provider.filters;
    final status = f['status']?.toString() ?? '';
    final from = f['date_from']?.toString();
    final to = f['date_to']?.toString();
    final hasRange = from != null && to != null;
    final absent = provider.absentToday;

    return Scaffold(
      appBar: mentorTabAppBar(context, onProfile: () => widget.onNavigate(MentorNavigation.profileTab)),
      body: RefreshIndicator(
        onRefresh: () => provider.fetch(),
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(parent: BouncingScrollPhysics()),
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
          children: [
            const MPageHeader(
              tone: _tone,
              icon: Icons.event_available_rounded,
              title: 'Absensi Bimbingan',
              subtitle: 'Pantau kehadiran anak bimbingan Anda.',
            ),
            const SizedBox(height: 16),
            InternFilterField(
              options: provider.internOptions,
              value: f['intern_id'] as int?,
              onChanged: (v) => provider.setFilters({'intern_id': v}),
            ),
            const SizedBox(height: 10),
            MPickerBox(
              icon: Icons.date_range_rounded,
              text: hasRange
                  ? (from == to ? formatDateLong(from) : '${formatDateShort(from)} – ${formatDateShort(to)}')
                  : 'Semua tanggal',
              onTap: () => _pickRange(provider),
            ),
            if (hasRange)
              Align(
                alignment: Alignment.centerRight,
                child: TextButton.icon(
                  onPressed: () => provider.setFilters({'date_from': null, 'date_to': null}),
                  icon: const Icon(Icons.close_rounded, size: 16),
                  label: const Text('Hapus filter tanggal'),
                ),
              ),
            const SizedBox(height: 10),
            MentorChoiceChips<String>(
              tone: _tone,
              selected: status,
              choices: const [('', 'Semua'), ('hadir', 'Hadir'), ('izin', 'Izin'), ('sakit', 'Sakit'), ('alfa', 'Tidak Hadir')],
              onSelected: (v) => provider.setFilters({'status': v}),
            ),
            if (absent.isNotEmpty) ...[
              const SizedBox(height: 16),
              MCard(
                icon: Icons.person_off_rounded,
                tone: AppTone.rose,
                title: 'Belum Absen Hari Ini',
                subtitle: '${absent.length} peserta aktif',
                padding: const EdgeInsets.fromLTRB(12, 12, 12, 14),
                child: mentorRows([
                  for (final i in absent)
                    MentorRow(
                      leading: InternAvatar.of(i, tone: AppTone.rose),
                      title: i['name']?.toString() ?? '-',
                      subtitle: i['institution']?.toString(),
                      trailing: MBadge.status(''),
                      onTap: () => _openIntern(i['id']),
                    ),
                ]),
              ),
            ],
            const SizedBox(height: 16),
            MCard(
              icon: Icons.list_alt_rounded,
              tone: _tone,
              title: 'Data Absensi',
              subtitle: '${provider.total} catatan · halaman ${provider.currentPage} dari ${provider.lastPage}',
              padding: const EdgeInsets.fromLTRB(12, 12, 12, 14),
              child: MentorListState(
                isLoading: provider.isLoading,
                hasData: provider.items.isNotEmpty,
                error: provider.error,
                onRetry: () => provider.fetch(),
                emptyIcon: Icons.event_busy_rounded,
                emptyTitle: 'Tidak ada data absensi',
                emptySubtitle: 'Coba ubah filter yang dipakai.',
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    mentorRows([for (final a in provider.items) _record(a)]),
                    const SizedBox(height: 14),
                    MPagination(
                      currentPage: provider.currentPage,
                      lastPage: provider.lastPage,
                      onPageChanged: (page) => provider.fetch(page: page),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _record(Map<String, dynamic> a) {
    final intern = a['intern'] as Map<String, dynamic>?;
    final isPresent = a['status'] == 'hadir';
    final photoIn = a['photo_path']?.toString();
    final photoOut = a['photo_checkout']?.toString();

    return MentorRow(
      leading: InternAvatar.of(intern, tone: _tone),
      title: intern?['name']?.toString() ?? '-',
      subtitle: formatDateLong(a['date']),
      trailing: MBadge.status(a['status']?.toString()),
      onTap: () => _openIntern(intern?['id']),
      bottom: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (isPresent)
            Wrap(
              spacing: 12,
              runSpacing: 2,
              children: [
                _time(Icons.login_rounded, AppColors.primary, formatToWita(a['check_in'])),
                _time(Icons.logout_rounded, const Color(0xFF4F46E5), formatToWita(a['check_out'])),
              ],
            )
          else if ((a['note']?.toString() ?? '').isNotEmpty)
            Text(a['note'].toString(), style: const TextStyle(fontSize: 12, color: AppColors.onSurface, height: 1.4)),
          if (photoIn != null || photoOut != null) ...[
            const SizedBox(height: 8),
            Row(
              children: [
                if (photoIn != null)
                  PrivatePhoto(kind: MentorPhotoKind.attendance, path: photoIn, width: 56, height: 56, label: isPresent ? 'Masuk' : 'Bukti'),
                if (photoIn != null && photoOut != null) const SizedBox(width: 8),
                if (photoOut != null) PrivatePhoto(kind: MentorPhotoKind.attendance, path: photoOut, width: 56, height: 56, label: 'Keluar'),
              ],
            ),
          ],
        ],
      ),
    );
  }

  Widget _time(IconData icon, Color color, String text) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 13, color: color),
        const SizedBox(width: 4),
        Text(text, style: monoStyle(fontSize: 11.5, color: AppColors.onSurface)),
      ],
    );
  }
}
