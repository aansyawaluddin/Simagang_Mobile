import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../../../core/constants.dart';
import '../../../shared/theme/app_theme.dart';
import '../../auth/providers/auth_provider.dart';
import '../providers/logbook_provider.dart';
import 'logbook_form_page.dart';

class LogbookPage extends StatefulWidget {
  const LogbookPage({super.key});

  @override
  State<LogbookPage> createState() => _LogbookPageState();
}

class _LogbookPageState extends State<LogbookPage> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _fetchLogbooks());
  }

  Future<void> _deleteLogbook(int id) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Hapus Logbook'),
        content: const Text('Apakah Anda yakin ingin menghapus catatan ini?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Batal'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            style: TextButton.styleFrom(foregroundColor: AppColors.error),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );

    if (confirm != true || !mounted) return;

    try {
      await context.read<LogbookProvider>().deleteLogbook(id);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Logbook berhasil dihapus')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Gagal menghapus logbook: $e')),
        );
      }
    }
  }

  Future<void> _fetchLogbooks() async {
    try {
      await context.read<LogbookProvider>().fetchLogbooks();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Gagal memuat logbook: $e')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final isActive = context.watch<AuthProvider>().isInternActive;
    final provider = context.watch<LogbookProvider>();
    final logbooks = provider.logbooks;
    final paginatedLogbooks = provider.paginatedLogbooks;
    final lastPage = provider.lastPage;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Catatan Harian'),
        backgroundColor: AppColors.surfaceContainerLowest,
        actions: [
          IconButton(
            icon: const Icon(Icons.sync),
            onPressed: _fetchLogbooks,
            tooltip: 'Sinkronisasi',
          ),
        ],
      ),
      body: provider.isLoading || !provider.hasLoaded
          ? const Center(child: CircularProgressIndicator())
          : logbooks.isEmpty
              ? _buildEmptyState()
              : RefreshIndicator(
                  onRefresh: _fetchLogbooks,
                  child: ListView.separated(
                    padding: const EdgeInsets.all(16),
                    itemCount: paginatedLogbooks.length,
                    separatorBuilder: (context, index) =>
                        const SizedBox(height: 12),
                    itemBuilder: (context, index) {
                      final item = paginatedLogbooks[index];
                      return _buildLogbookCard(item);
                    },
                  ),
                ),
      bottomNavigationBar: (logbooks.isNotEmpty || isActive)
          ? Container(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
              decoration: BoxDecoration(
                color: AppColors.surfaceContainerLowest,
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.06),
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
              child: SafeArea(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (logbooks.isNotEmpty) ...[
                      _buildPaginationRow(lastPage),
                      if (isActive) const SizedBox(height: 12),
                    ],
                    if (isActive)
                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton.icon(
                          // Daftar dimuat ulang oleh LogbookProvider setelah simpan.
                          onPressed: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                  builder: (context) => const LogbookFormPage()),
                            );
                          },
                          icon: const Icon(Icons.add_rounded),
                          label: const Text(
                            'Isi Logbook',
                            style: TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 15,
                            ),
                          ),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.primary,
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(vertical: 13),
                            shape: RoundedRectangleBorder(
                              borderRadius:
                                  BorderRadius.circular(AppRadius.card),
                            ),
                            elevation: 0,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            )
          : null,
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.menu_book, size: 80, color: AppColors.outlineVariant),
          const SizedBox(height: 16),
          Text(
            'Belum ada logbook',
            style: Theme.of(context).textTheme.titleLarge?.copyWith(
              color: AppColors.outline,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Silakan tambah catatan harian Anda',
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
              color: AppColors.outlineVariant,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLogbookCard(Map<String, dynamic> item) {
    final token = context.watch<AuthProvider>().token;
    final date = DateTime.tryParse(item['date'] ?? '') ?? DateTime.now();
    final formattedDate = DateFormat('dd MMM yyyy').format(date);
    final activity = item['activity'] ?? 'Tidak ada aktivitas';
    final isSynced = item['is_synced'] ?? true; // Default to true if coming from API

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(AppRadius.card),
        border: Border.all(color: AppColors.surfaceContainerHigh),
        boxShadow: const [
          BoxShadow(
            color: Color(0x0A000000),
            blurRadius: 10,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  Icon(Icons.calendar_today, size: 16, color: AppColors.primary),
                  const SizedBox(width: 8),
                  Text(
                    formattedDate,
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      color: AppColors.primary,
                    ),
                  ),
                ],
              ),
              Row(
                children: [
                  Icon(
                    isSynced ? Icons.cloud_done : Icons.cloud_upload_outlined,
                    size: 20,
                    color: isSynced ? AppColors.secondary : AppColors.outline,
                    semanticLabel: isSynced ? 'Tersinkronisasi' : 'Draft Offline',
                  ),
                  if (item['id'] != null && isSynced && context.watch<AuthProvider>().isInternActive) ...[
                    const SizedBox(width: 8),
                    PopupMenuButton<String>(
                      icon: const Icon(Icons.more_vert, size: 20, color: AppColors.outline),
                      onSelected: (value) async {
                        if (value == 'edit') {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (context) => LogbookFormPage(initialData: item),
                            ),
                          );
                        } else if (value == 'delete') {
                          _deleteLogbook(item['id'] as int);
                        }
                      },
                      itemBuilder: (context) => [
                        const PopupMenuItem(
                          value: 'edit',
                          child: Row(
                            children: [
                              Icon(Icons.edit, size: 20, color: AppColors.primary),
                              SizedBox(width: 8),
                              Text('Edit'),
                            ],
                          ),
                        ),
                        const PopupMenuItem(
                          value: 'delete',
                          child: Row(
                            children: [
                              Icon(Icons.delete, size: 20, color: AppColors.error),
                              SizedBox(width: 8),
                              Text('Hapus', style: TextStyle(color: AppColors.error)),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            ],
          ),
          const Divider(height: 24),
          if (item['photo_url'] != null && token != null) ...[
            ClipRRect(
              borderRadius: BorderRadius.circular(AppRadius.card),
              child: Image.network(
                ApiConstants.secureUrl(item['photo_url']),
                width: double.infinity,
                height: 200,
                fit: BoxFit.cover,
                headers: {'Authorization': 'Bearer $token'},
                errorBuilder: (context, error, stackTrace) {
                  debugPrint('[Logbook] Gagal memuat foto: ${item['photo_url']}');
                  debugPrint('[Logbook] Error: $error');
                  return Container(
                    width: double.infinity,
                    height: 150,
                    color: AppColors.surfaceContainerLow,
                    child: const Center(
                      child: Icon(Icons.broken_image, size: 40, color: AppColors.outline),
                    ),
                  );
                },
              ),
            ),
            const SizedBox(height: 16),
          ],
          Text(
            activity,
            style: const TextStyle(
              fontSize: 14,
              height: 1.5,
              color: AppColors.onSurface,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPaginationRow(int lastPage) {
    final provider = context.read<LogbookProvider>();
    final currentPage = provider.currentPage;
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Flexible(
          child: Text(
            'Halaman $currentPage / $lastPage',
            style: const TextStyle(
              fontSize: 12,
              color: AppColors.outline,
              fontWeight: FontWeight.w600,
            ),
            overflow: TextOverflow.ellipsis,
          ),
        ),
        const SizedBox(width: 8),
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            _buildPageArrow(Icons.chevron_left_rounded, currentPage > 1, () {
              if (currentPage > 1) {
                provider.goToPage(currentPage - 1);
              }
            }),
            const SizedBox(width: 4),
            Builder(
              builder: (context) {
                List<Widget> buttons = [];
                final pagesToShow = <int>{1, currentPage, lastPage}.toList()..sort();
                for (int i = 0; i < pagesToShow.length; i++) {
                  final pageNum = pagesToShow[i];
                  if (i > 0 && pageNum - pagesToShow[i - 1] > 1) {
                    buttons.add(
                      const Padding(
                        padding: EdgeInsets.symmetric(horizontal: 2),
                        child: Text(
                          '..',
                          style: TextStyle(
                            color: AppColors.outline,
                            fontWeight: FontWeight.bold,
                            fontSize: 12,
                          ),
                        ),
                      ),
                    );
                  }
                  buttons.add(
                    GestureDetector(
                      onTap: () {
                        if (currentPage != pageNum) {
                          provider.goToPage(pageNum);
                        }
                      },
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 2),
                        child: _buildPageNumButton('$pageNum', currentPage == pageNum),
                      ),
                    ),
                  );
                }
                return Row(mainAxisSize: MainAxisSize.min, children: buttons);
              },
            ),
            const SizedBox(width: 4),
            _buildPageArrow(Icons.chevron_right_rounded, currentPage < lastPage, () {
              if (currentPage < lastPage) {
                provider.goToPage(currentPage + 1);
              }
            }),
          ],
        ),
      ],
    );
  }

  Widget _buildPageNumButton(String num, bool isActive) {
    return Container(
      width: 28,
      height: 28,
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
          fontSize: 12,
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
}
