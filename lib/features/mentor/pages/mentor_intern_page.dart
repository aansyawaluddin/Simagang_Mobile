import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../shared/widgets/m_ui.dart';
import '../providers/mentor_providers.dart';
import '../widgets/mentor_widgets.dart';
import 'mentor_intern_detail_page.dart';
import 'mentor_navigation.dart';

/// Daftar anak bimbingan (aktif / alumni) dengan pencarian.
class MentorInternPage extends StatefulWidget {
  final ValueChanged<int> onNavigate;
  const MentorInternPage({super.key, required this.onNavigate});

  @override
  State<MentorInternPage> createState() => _MentorInternPageState();
}

class _MentorInternPageState extends State<MentorInternPage> {
  static const _tone = MentorTone.intern;
  final _searchController = TextEditingController();
  Timer? _debounce;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final provider = context.read<MentorInternProvider>();
      if (!provider.loaded) provider.setFilters({'status': 'active'});
    });
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _searchController.dispose();
    super.dispose();
  }

  void _onSearch(String value) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 450), () {
      context.read<MentorInternProvider>().setFilters({'search': value.trim()});
    });
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<MentorInternProvider>();
    final status = provider.filters['status']?.toString() ?? 'active';
    final institutions = (provider.extra['institutions'] as List?)?.map((e) => e.toString()).toList() ?? const <String>[];
    final institution = provider.filters['institution']?.toString();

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
              icon: Icons.groups_rounded,
              title: 'Anak Bimbingan',
              subtitle: 'Daftar peserta magang yang Anda bimbing.',
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _searchController,
              onChanged: _onSearch,
              textInputAction: TextInputAction.search,
              decoration: InputDecoration(
                hintText: 'Cari nama peserta',
                prefixIcon: const Icon(Icons.search_rounded, size: 20),
                suffixIcon: _searchController.text.isEmpty
                    ? null
                    : IconButton(
                        icon: const Icon(Icons.close_rounded, size: 18),
                        onPressed: () {
                          _searchController.clear();
                          provider.setFilters({'search': null});
                          setState(() {});
                        },
                      ),
              ),
            ),
            const SizedBox(height: 12),
            MentorChoiceChips<String>(
              tone: _tone,
              selected: status,
              choices: [
                ('active', 'Aktif (${provider.count('active')})'),
                ('alumni', 'Alumni (${provider.count('alumni')})'),
              ],
              onSelected: (v) => provider.setFilters({'status': v}),
            ),
            if (institutions.length > 1) ...[
              const SizedBox(height: 12),
              DropdownButtonFormField<String?>(
                initialValue: institutions.contains(institution) ? institution : null,
                isExpanded: true,
                decoration: const InputDecoration(
                  prefixIcon: Icon(Icons.school_outlined, size: 20),
                  contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                ),
                items: [
                  const DropdownMenuItem<String?>(value: null, child: Text('Semua kampus')),
                  for (final i in institutions)
                    DropdownMenuItem<String?>(value: i, child: Text(i, overflow: TextOverflow.ellipsis)),
                ],
                onChanged: (v) => provider.setFilters({'institution': v}),
              ),
            ],
            const SizedBox(height: 16),
            MCard(
              icon: Icons.list_alt_rounded,
              tone: _tone,
              title: status == 'active' ? 'Peserta Aktif' : 'Alumni',
              subtitle: '${provider.total} peserta',
              padding: const EdgeInsets.fromLTRB(12, 12, 12, 14),
              child: MentorListState(
                isLoading: provider.isLoading,
                hasData: provider.items.isNotEmpty,
                error: provider.error,
                onRetry: () => provider.fetch(),
                emptyIcon: Icons.group_off_rounded,
                emptyTitle: status == 'active' ? 'Belum ada peserta aktif' : 'Belum ada alumni',
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    mentorRows([
                      for (final i in provider.items)
                        MentorRow(
                          leading: InternAvatar.of(i, size: 44),
                          title: i['name']?.toString() ?? '-',
                          subtitle: [i['institution'], i['major']].where((e) => e != null && e.toString().isNotEmpty).join(' · '),
                          onTap: () => Navigator.push(
                            context,
                            MaterialPageRoute(builder: (_) => MentorInternDetailPage(internId: i['id'] as int)),
                          ),
                          bottom: Wrap(
                            spacing: 6,
                            runSpacing: 6,
                            children: [
                              MBadge.tone('${i['attendances_count'] ?? 0} absensi', MentorTone.attendance, icon: Icons.event_available_rounded),
                              MBadge.tone('${i['logbooks_count'] ?? 0} logbook', MentorTone.logbook, icon: Icons.menu_book_rounded),
                              MBadge.tone('${i['micro_skills_count'] ?? 0} mikro skill', MentorTone.microSkill, icon: Icons.workspace_premium_rounded),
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
