import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../../shared/theme/app_theme.dart';
import '../../../shared/widgets/m_ui.dart';
import '../data/mentor_service.dart';
import '../providers/mentor_providers.dart';
import '../widgets/mentor_widgets.dart';
import 'mentor_intern_detail_page.dart';
import 'mentor_navigation.dart';

/// Katalog mikro skill dengan jumlah pengumpulan anak bimbingan.
class MentorMicroSkillPage extends StatefulWidget {
  final ValueChanged<int> onNavigate;
  const MentorMicroSkillPage({super.key, required this.onNavigate});

  @override
  State<MentorMicroSkillPage> createState() => _MentorMicroSkillPageState();
}

class _MentorMicroSkillPageState extends State<MentorMicroSkillPage> {
  static const _tone = MentorTone.microSkill;
  final _searchController = TextEditingController();
  Timer? _debounce;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final provider = context.read<MentorMicroSkillProvider>();
      if (!provider.loaded && !provider.isLoading) provider.fetch(page: 1);
    });
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<MentorMicroSkillProvider>();

    return Scaffold(
      appBar: mentorTabAppBar(context, onProfile: () => widget.onNavigate(MentorNavigation.profileTab)),
      body: RefreshIndicator(
        onRefresh: () => provider.fetch(),
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(parent: BouncingScrollPhysics()),
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
          children: [
            MPageHeader(
              tone: _tone,
              icon: Icons.workspace_premium_rounded,
              title: 'Mikro Skill',
              subtitle: '${provider.totalSubmissions} tugas dikumpulkan anak bimbingan Anda.',
              bottom: SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const MentorLeaderboardPage())),
                  icon: const Icon(Icons.emoji_events_rounded, size: 18),
                  label: const Text('Lihat Peringkat Peserta'),
                  style: OutlinedButton.styleFrom(
                    backgroundColor: Colors.white,
                    foregroundColor: _tone.fg,
                    side: BorderSide(color: _tone.line),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _searchController,
              textInputAction: TextInputAction.search,
              onChanged: (v) {
                _debounce?.cancel();
                _debounce = Timer(const Duration(milliseconds: 450), () => provider.setFilters({'q': v.trim()}));
              },
              decoration: const InputDecoration(
                hintText: 'Cari judul mikro skill',
                prefixIcon: Icon(Icons.search_rounded, size: 20),
              ),
            ),
            const SizedBox(height: 16),
            MCard(
              icon: Icons.list_alt_rounded,
              tone: _tone,
              title: 'Daftar Mikro Skill',
              subtitle: 'Diurutkan dari yang paling banyak dikumpulkan',
              padding: const EdgeInsets.fromLTRB(12, 12, 12, 14),
              child: MentorListState(
                isLoading: provider.isLoading,
                hasData: provider.items.isNotEmpty,
                error: provider.error,
                onRetry: () => provider.fetch(),
                emptyIcon: Icons.workspace_premium_outlined,
                emptyTitle: 'Mikro skill tidak ditemukan',
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    mentorRows([
                      for (final m in provider.items)
                        MentorRow(
                          leading: MIconChip(icon: Icons.workspace_premium_rounded, tone: _tone),
                          title: m['title']?.toString() ?? '-',
                          subtitle: '${m['total'] ?? 0} peserta mengumpulkan',
                          trailing: Text('${m['total'] ?? 0}', style: monoStyle(fontSize: 16, fontWeight: FontWeight.w600, color: _tone.fg)),
                          onTap: () => Navigator.push(
                            context,
                            MaterialPageRoute(builder: (_) => MentorMicroSkillDetailPage(microSkill: m)),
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

/// Pengumpulan satu mikro skill oleh anak bimbingan.
class MentorMicroSkillDetailPage extends StatefulWidget {
  final Map<String, dynamic> microSkill;
  const MentorMicroSkillDetailPage({super.key, required this.microSkill});

  @override
  State<MentorMicroSkillDetailPage> createState() => _MentorMicroSkillDetailPageState();
}

class _MentorMicroSkillDetailPageState extends State<MentorMicroSkillDetailPage> {
  static const _tone = MentorTone.microSkill;
  final _service = MentorService();
  List<Map<String, dynamic>> _items = [];
  int _page = 1;
  int _lastPage = 1;
  int _total = 0;
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load(1);
  }

  Future<void> _load(int page) async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final res = await _service.microSkillDetail(widget.microSkill['id'] as int, page: page);
      final data = Map<String, dynamic>.from(res['data'] as Map);
      final meta = Map<String, dynamic>.from(res['meta'] as Map? ?? const {});
      if (!mounted) return;
      setState(() {
        _items = ((data['submissions'] as List?) ?? const []).whereType<Map>().map((e) => Map<String, dynamic>.from(e)).toList();
        _page = (meta['current_page'] as num?)?.toInt() ?? 1;
        _lastPage = (meta['last_page'] as num?)?.toInt() ?? 1;
        _total = (meta['total'] as num?)?.toInt() ?? _items.length;
      });
    } catch (e) {
      if (mounted) setState(() => _error = MentorService.errorMessage(e));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final link = widget.microSkill['link']?.toString();

    return Scaffold(
      appBar: AppBar(titleSpacing: 0, title: const Text('Detail Mikro Skill')),
      body: RefreshIndicator(
        onRefresh: () => _load(_page),
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(parent: BouncingScrollPhysics()),
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
          children: [
            MPageHeader(
              tone: _tone,
              icon: Icons.workspace_premium_rounded,
              title: widget.microSkill['title']?.toString() ?? '-',
              subtitle: '$_total peserta bimbingan sudah mengumpulkan',
              bottom: link != null && link.isNotEmpty
                  ? SizedBox(
                      width: double.infinity,
                      child: OutlinedButton.icon(
                        onPressed: () => launchUrl(Uri.parse(link), mode: LaunchMode.externalApplication),
                        icon: const Icon(Icons.open_in_new_rounded, size: 18),
                        label: const Text('Buka Materi'),
                        style: OutlinedButton.styleFrom(backgroundColor: Colors.white, foregroundColor: _tone.fg, side: BorderSide(color: _tone.line)),
                      ),
                    )
                  : null,
            ),
            const SizedBox(height: 16),
            MCard(
              icon: Icons.task_alt_rounded,
              tone: _tone,
              title: 'Pengumpulan',
              padding: const EdgeInsets.fromLTRB(12, 12, 12, 14),
              child: MentorListState(
                isLoading: _loading,
                hasData: _items.isNotEmpty,
                error: _error,
                onRetry: () => _load(_page),
                emptyIcon: Icons.inbox_outlined,
                emptyTitle: 'Belum ada yang mengumpulkan',
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    mentorRows([
                      for (final s in _items)
                        MentorRow(
                          leading: InternAvatar.of(s['intern'] as Map<String, dynamic>?, tone: _tone),
                          title: (s['intern'] as Map?)?['name']?.toString() ?? '-',
                          subtitle: 'Dikumpulkan ${formatDateTime(s['submitted_at'] ?? s['created_at'])}',
                          onTap: () {
                            final id = (s['intern'] as Map?)?['id'];
                            if (id is int) {
                              Navigator.push(context, MaterialPageRoute(builder: (_) => MentorInternDetailPage(internId: id)));
                            }
                          },
                          bottom: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              if ((s['description']?.toString() ?? '').isNotEmpty)
                                Text(s['description'].toString(), style: const TextStyle(fontSize: 12.5, height: 1.45)),
                              if (s['photo_path'] != null) ...[
                                const SizedBox(height: 8),
                                PrivatePhoto(kind: MentorPhotoKind.microSkill, path: s['photo_path'].toString(), width: 96, height: 96),
                              ],
                            ],
                          ),
                        ),
                    ]),
                    const SizedBox(height: 14),
                    MPagination(currentPage: _page, lastPage: _lastPage, onPageChanged: _load),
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

/// Peringkat anak bimbingan berdasarkan jumlah mikro skill.
class MentorLeaderboardPage extends StatefulWidget {
  const MentorLeaderboardPage({super.key});

  @override
  State<MentorLeaderboardPage> createState() => _MentorLeaderboardPageState();
}

class _MentorLeaderboardPageState extends State<MentorLeaderboardPage> {
  static const _tone = MentorTone.microSkill;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => context.read<MentorLeaderboardProvider>().fetch(page: 1));
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<MentorLeaderboardProvider>();
    final offset = (provider.currentPage - 1) * 20;
    final max = provider.items.isEmpty ? 0 : ((provider.items.first['total'] as num?)?.toInt() ?? 0);

    return Scaffold(
      appBar: AppBar(titleSpacing: 0, title: const Text('Peringkat Mikro Skill')),
      body: RefreshIndicator(
        onRefresh: () => provider.fetch(),
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(parent: BouncingScrollPhysics()),
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
          children: [
            const MPageHeader(
              tone: _tone,
              icon: Icons.emoji_events_rounded,
              title: 'Peringkat Peserta',
              subtitle: 'Berdasarkan jumlah mikro skill yang dikumpulkan.',
            ),
            const SizedBox(height: 16),
            MCard(
              icon: Icons.leaderboard_rounded,
              tone: _tone,
              title: 'Peringkat',
              padding: const EdgeInsets.fromLTRB(12, 12, 12, 14),
              child: MentorListState(
                isLoading: provider.isLoading,
                hasData: provider.items.isNotEmpty,
                error: provider.error,
                onRetry: () => provider.fetch(),
                emptyIcon: Icons.emoji_events_outlined,
                emptyTitle: 'Belum ada data',
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    mentorRows([
                      for (var i = 0; i < provider.items.length; i++)
                        _rankRow(offset + i + 1, provider.items[i], max),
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

  Widget _rankRow(int rank, Map<String, dynamic> row, int max) {
    const medals = {1: Color(0xFFF59E0B), 2: Color(0xFF94A3B8), 3: Color(0xFFB45309)};
    final total = (row['total'] as num?)?.toInt() ?? 0;

    return MentorRow(
      leading: SizedBox(
        width: 70,
        child: Row(
          children: [
            SizedBox(
              width: 26,
              child: medals[rank] != null
                  ? Icon(Icons.emoji_events_rounded, color: medals[rank], size: 22)
                  : Text('$rank', textAlign: TextAlign.center, style: monoStyle(fontSize: 13, color: AppColors.outline)),
            ),
            const SizedBox(width: 4),
            InternAvatar.of(row, size: 40, tone: _tone),
          ],
        ),
      ),
      title: row['name']?.toString() ?? '-',
      subtitle: row['institution']?.toString(),
      trailing: Text('$total', style: monoStyle(fontSize: 16, fontWeight: FontWeight.w600, color: _tone.fg)),
      onTap: () {
        final id = row['intern_id'];
        if (id is int) Navigator.push(context, MaterialPageRoute(builder: (_) => MentorInternDetailPage(internId: id)));
      },
      bottom: MProgressBar(value: max == 0 ? 0 : total / max, color: _tone.icon, height: 6),
    );
  }
}
