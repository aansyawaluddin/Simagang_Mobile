import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../shared/widgets/m_ui.dart';
import '../providers/mentor_providers.dart';
import '../widgets/mentor_widgets.dart';
import 'mentor_logbook_detail_page.dart';
import 'mentor_navigation.dart';

/// Logbook anak bimbingan; ketuk untuk komentar dan persetujuan.
class MentorLogbookPage extends StatefulWidget {
  final ValueChanged<int> onNavigate;
  const MentorLogbookPage({super.key, required this.onNavigate});

  @override
  State<MentorLogbookPage> createState() => _MentorLogbookPageState();
}

class _MentorLogbookPageState extends State<MentorLogbookPage> {
  static const _tone = MentorTone.logbook;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final provider = context.read<MentorLogbookProvider>();
      if (!provider.loaded && !provider.isLoading) provider.fetch(page: 1);
    });
  }

  Future<void> _open(Map<String, dynamic> logbook) async {
    final provider = context.read<MentorLogbookProvider>();
    final updated = await Navigator.push<Map<String, dynamic>>(
      context,
      MaterialPageRoute(builder: (_) => MentorLogbookDetailPage(logbookId: logbook['id'] as int)),
    );
    if (updated != null) {
      provider.replaceItem(logbook['id'] as int, {
        'approval_status': updated['approval_status'],
        'comments_count': (updated['comments'] as List?)?.length ?? logbook['comments_count'],
      });
      if (mounted) context.read<MentorDashboardProvider>().fetch();
    }
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<MentorLogbookProvider>();
    final approval = provider.filters['approval']?.toString() ?? '';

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
              icon: Icons.menu_book_rounded,
              title: 'Logbook Bimbingan',
              subtitle: 'Tinjau aktivitas harian, beri komentar, dan setujui logbook.',
            ),
            const SizedBox(height: 16),
            InternFilterField(
              options: provider.internOptions,
              value: provider.filters['intern_id'] as int?,
              onChanged: (v) => provider.setFilters({'intern_id': v}),
            ),
            const SizedBox(height: 10),
            MentorChoiceChips<String>(
              tone: _tone,
              selected: approval,
              choices: const [('', 'Semua'), ('pending', 'Menunggu'), ('approved', 'Disetujui')],
              onSelected: (v) => provider.setFilters({'approval': v}),
            ),
            const SizedBox(height: 16),
            MCard(
              icon: Icons.list_alt_rounded,
              tone: _tone,
              title: 'Daftar Logbook',
              subtitle: '${provider.total} logbook · halaman ${provider.currentPage} dari ${provider.lastPage}',
              padding: const EdgeInsets.fromLTRB(12, 12, 12, 14),
              child: MentorListState(
                isLoading: provider.isLoading,
                hasData: provider.items.isNotEmpty,
                error: provider.error,
                onRetry: () => provider.fetch(),
                emptyIcon: Icons.menu_book_outlined,
                emptyTitle: approval == 'pending' ? 'Tidak ada logbook yang menunggu' : 'Belum ada logbook',
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    mentorRows([
                      for (final l in provider.items)
                        MentorRow(
                          leading: InternAvatar.of(l['intern'] as Map<String, dynamic>?, tone: _tone),
                          title: (l['intern'] as Map?)?['name']?.toString() ?? '-',
                          subtitle: formatDateLong(l['date']),
                          trailing: ApprovalBadge(l['approval_status']?.toString()),
                          onTap: () => _open(l),
                          bottom: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                l['activity']?.toString() ?? '',
                                maxLines: 3,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(fontSize: 12.5, height: 1.45),
                              ),
                              if (l['photo_path'] != null || (l['comments_count'] ?? 0) > 0) ...[
                                const SizedBox(height: 8),
                                Wrap(
                                  spacing: 6,
                                  children: [
                                    if (l['photo_path'] != null) MBadge.tone('Ada foto', _tone, icon: Icons.photo_outlined),
                                    if ((l['comments_count'] ?? 0) > 0)
                                      MBadge.tone('${l['comments_count']} komentar', MentorTone.dashboard, icon: Icons.chat_bubble_outline_rounded),
                                  ],
                                ),
                              ],
                            ],
                          ),
                        ),
                    ]),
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
}
