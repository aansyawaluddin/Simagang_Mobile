import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../../shared/theme/app_theme.dart';
import '../../../shared/widgets/m_ui.dart';
import '../data/mentor_service.dart';
import '../providers/mentor_providers.dart';
import '../widgets/mentor_widgets.dart';
import 'mentor_intern_detail_page.dart';

/// Daftar laporan akhir anak bimbingan.
class MentorReportPage extends StatefulWidget {
  const MentorReportPage({super.key});

  @override
  State<MentorReportPage> createState() => _MentorReportPageState();
}

class _MentorReportPageState extends State<MentorReportPage> {
  static const _tone = MentorTone.report;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final provider = context.read<MentorReportProvider>();
      if (!provider.loaded && !provider.isLoading) provider.fetch(page: 1);
    });
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<MentorReportProvider>();

    return Scaffold(
      appBar: AppBar(titleSpacing: 0, title: const Text('Laporan Akhir')),
      body: RefreshIndicator(
        onRefresh: () => provider.fetch(),
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(parent: BouncingScrollPhysics()),
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
          children: [
            const MPageHeader(
              tone: _tone,
              icon: Icons.assignment_turned_in_rounded,
              title: 'Laporan Akhir',
              subtitle: 'Periksa laporan akhir dan beri nilai anak bimbingan.',
            ),
            const SizedBox(height: 16),
            InternFilterField(
              options: provider.internOptions,
              value: provider.filters['intern_id'] as int?,
              onChanged: (v) => provider.setFilters({'intern_id': v}),
            ),
            const SizedBox(height: 16),
            MCard(
              icon: Icons.list_alt_rounded,
              tone: _tone,
              title: 'Daftar Laporan',
              subtitle: '${provider.total} laporan',
              padding: const EdgeInsets.fromLTRB(12, 12, 12, 14),
              child: MentorListState(
                isLoading: provider.isLoading,
                hasData: provider.items.isNotEmpty,
                error: provider.error,
                onRetry: () => provider.fetch(),
                emptyIcon: Icons.description_outlined,
                emptyTitle: 'Belum ada laporan akhir',
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    mentorRows([
                      for (final r in provider.items)
                        MentorRow(
                          leading: InternAvatar.of(r['intern'] as Map<String, dynamic>?, tone: _tone),
                          title: (r['intern'] as Map?)?['name']?.toString() ?? '-',
                          subtitle: r['score'] != null
                              ? 'Nilai ${r['score']} · dikumpulkan ${formatDateShort(r['submitted_at'] ?? r['created_at'])}'
                              : 'Dikumpulkan ${formatDateShort(r['submitted_at'] ?? r['created_at'])}',
                          trailing: ReportStatusBadge(r),
                          onTap: () async {
                            final changed = await Navigator.push<bool>(
                              context,
                              MaterialPageRoute(builder: (_) => MentorReportDetailPage(reportId: r['id'] as int)),
                            );
                            if (changed == true) provider.fetch();
                          },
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

/// Detail laporan akhir: berkas, link proyek, kegiatan, dan form penilaian.
/// `Navigator.pop(context, true)` bila nilai berubah.
class MentorReportDetailPage extends StatefulWidget {
  final int reportId;
  const MentorReportDetailPage({super.key, required this.reportId});

  @override
  State<MentorReportDetailPage> createState() => _MentorReportDetailPageState();
}

class _MentorReportDetailPageState extends State<MentorReportDetailPage> {
  static const _tone = MentorTone.report;
  final _service = MentorService();
  final _formKey = GlobalKey<FormState>();
  final _scoreController = TextEditingController();
  final _noteController = TextEditingController();

  Map<String, dynamic>? _data;
  String? _error;
  bool _loading = true;
  bool _saving = false;
  bool _changed = false;
  String? _downloading;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _scoreController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  void _fill(Map<String, dynamic> data) {
    _data = data;
    _scoreController.text = data['score']?.toString() ?? '';
    _noteController.text = data['mentor_note']?.toString() ?? '';
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final res = await _service.reportDetail(widget.reportId);
      if (mounted) setState(() => _fill(Map<String, dynamic>.from(res['data'] as Map)));
    } catch (e) {
      if (mounted) setState(() => _error = MentorService.errorMessage(e));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _snack(String message, {bool error = false}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), backgroundColor: error ? AppColors.error : AppColors.secondary),
    );
  }

  Future<void> _grade() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    FocusScope.of(context).unfocus();
    setState(() => _saving = true);
    try {
      final res = await _service.gradeReport(
        widget.reportId,
        int.parse(_scoreController.text.trim()),
        note: _noteController.text.trim(),
      );
      if (!mounted) return;
      setState(() {
        _fill(Map<String, dynamic>.from(res['data'] as Map));
        _changed = true;
      });
      _snack(res['message']?.toString() ?? 'Nilai tersimpan');
    } catch (e) {
      if (mounted) _snack(MentorService.errorMessage(e), error: true);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _download(Map<String, dynamic> file) async {
    final path = file['path']?.toString();
    if (path == null) return;
    setState(() => _downloading = path);
    try {
      final bytes = await _service.downloadReportFile(widget.reportId, path);
      final saved = await FilePicker.saveFile(
        dialogTitle: 'Simpan berkas',
        fileName: file['name']?.toString() ?? path.split('/').last,
        bytes: Uint8List.fromList(bytes),
      );
      if (mounted && saved != null) _snack('Berkas tersimpan');
    } catch (e) {
      if (mounted) _snack('Gagal mengunduh: ${MentorService.errorMessage(e)}', error: true);
    } finally {
      if (mounted) setState(() => _downloading = null);
    }
  }

  @override
  Widget build(BuildContext context) {
    final data = _data;

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) Navigator.pop(context, _changed);
      },
      child: Scaffold(
        appBar: AppBar(titleSpacing: 0, title: const Text('Detail Laporan')),
        body: RefreshIndicator(
          onRefresh: _load,
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(parent: BouncingScrollPhysics()),
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
            children: [
              if (data == null)
                MentorListState(
                  isLoading: _loading,
                  hasData: false,
                  error: _error,
                  onRetry: _load,
                  emptyIcon: Icons.description_outlined,
                  emptyTitle: 'Laporan tidak ditemukan',
                  child: const SizedBox(),
                )
              else
                ..._content(data),
            ],
          ),
        ),
      ),
    );
  }

  List<Widget> _content(Map<String, dynamic> data) {
    final intern = data['intern'] as Map<String, dynamic>?;
    final files = <Map<String, dynamic>>[
      if (data['file'] is Map) Map<String, dynamic>.from(data['file']),
      ...((data['project_files'] as List?) ?? const []).whereType<Map>().map((e) => Map<String, dynamic>.from(e)),
    ];
    final links = ((data['project_links'] as List?) ?? const []).map((e) => e.toString()).where((e) => e.isNotEmpty).toList();
    final activities = ((data['activities'] as List?) ?? const []).map((e) => e is Map ? (e['name'] ?? e['title'] ?? e.toString()) : e).toList();

    return [
      MHero.tone(
        _tone,
        child: InkWell(
          onTap: () {
            final id = intern?['id'];
            if (id is int) Navigator.push(context, MaterialPageRoute(builder: (_) => MentorInternDetailPage(internId: id)));
          },
          child: Row(
            children: [
              InternAvatar.of(intern, size: 52, tone: _tone),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(intern?['name']?.toString() ?? '-',
                        style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800, color: Color(0xFF0F172A))),
                    const SizedBox(height: 2),
                    Text('Dikumpulkan ${formatDateTime(data['submitted_at'] ?? data['created_at'])}',
                        style: TextStyle(fontSize: 12.5, color: _tone.fg)),
                    const SizedBox(height: 8),
                    ReportStatusBadge(data),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
      const SizedBox(height: 16),
      MCard(
        icon: Icons.attach_file_rounded,
        tone: _tone,
        title: 'Berkas',
        subtitle: files.isEmpty ? 'Tidak ada berkas' : '${files.length} berkas',
        child: files.isEmpty && links.isEmpty
            ? const MEmpty(icon: Icons.folder_off_outlined, title: 'Tidak ada berkas atau link')
            : mentorRows([
                for (final f in files)
                  MentorRow(
                    leading: MIconChip(icon: Icons.description_rounded, tone: _tone),
                    title: f['name']?.toString() ?? '-',
                    subtitle: 'Ketuk untuk mengunduh',
                    trailing: _downloading == f['path']
                        ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2))
                        : Icon(Icons.download_rounded, color: _tone.icon),
                    onTap: _downloading == null ? () => _download(f) : null,
                  ),
                for (final l in links)
                  MentorRow(
                    leading: MIconChip(icon: Icons.link_rounded, tone: MentorTone.dashboard),
                    title: l,
                    subtitle: 'Link proyek',
                    trailing: IconButton(
                      icon: const Icon(Icons.copy_rounded, size: 18),
                      tooltip: 'Salin',
                      onPressed: () {
                        Clipboard.setData(ClipboardData(text: l));
                        _snack('Link disalin');
                      },
                    ),
                    onTap: () => launchUrl(Uri.parse(l), mode: LaunchMode.externalApplication),
                  ),
              ]),
      ),
      if (activities.isNotEmpty) ...[
        const SizedBox(height: 16),
        MCard(
          icon: Icons.checklist_rounded,
          tone: AppTone.green,
          title: 'Kegiatan Selama Magang',
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              for (final a in activities)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(Icons.check_circle_rounded, size: 16, color: AppTone.green.icon),
                      const SizedBox(width: 8),
                      Expanded(child: Text(a.toString(), style: const TextStyle(fontSize: 13, height: 1.45))),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ],
      const SizedBox(height: 16),
      MCard(
        icon: Icons.grade_rounded,
        tone: AppTone.amber,
        title: data['score'] != null ? 'Ubah Penilaian' : 'Beri Penilaian',
        subtitle: 'A ≥ 85 · B ≥ 70 · C < 70',
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const MFieldLabel('Nilai (0–100)'),
              TextFormField(
                controller: _scoreController,
                keyboardType: TextInputType.number,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(3)],
                decoration: const InputDecoration(prefixIcon: Icon(Icons.score_rounded, size: 20), hintText: 'contoh: 88'),
                validator: (v) {
                  final n = int.tryParse(v?.trim() ?? '');
                  if (n == null) return 'Nilai wajib diisi';
                  if (n < 0 || n > 100) return 'Nilai harus 0 sampai 100';
                  return null;
                },
              ),
              const SizedBox(height: 14),
              const MFieldLabel('Catatan untuk peserta', optional: true),
              TextFormField(
                controller: _noteController,
                minLines: 3,
                maxLines: 6,
                decoration: const InputDecoration(hintText: 'Masukan atau catatan penilaian'),
              ),
              const SizedBox(height: 16),
              SizedBox(
                height: 50,
                child: ElevatedButton.icon(
                  onPressed: _saving ? null : _grade,
                  icon: _saving
                      ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                      : const Icon(Icons.save_rounded),
                  label: Text(_saving ? 'Menyimpan…' : 'Simpan Nilai'),
                ),
              ),
            ],
          ),
        ),
      ),
    ];
  }
}
