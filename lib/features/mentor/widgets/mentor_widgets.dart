import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../../../core/constants.dart';
import '../../../shared/theme/app_theme.dart';
import '../../../shared/widgets/m_ui.dart';
import '../../auth/providers/auth_provider.dart';

/// Warna menu mentor, mengikuti page-meta.php web.
class MentorTone {
  static const dashboard = AppTone.blue;
  static const intern = AppTone.teal;
  static const attendance = AppTone.green;
  static const logbook = AppTone.amber;
  static const report = AppTone.rose;
  static const microSkill = AppTone.orange;
  static const profile = AppTone.violet;
}

/// Jenis foto privat yang disajikan endpoint mentor (butuh token).
enum MentorPhotoKind { attendance, logbook, microSkill }

String mentorPhotoUrl(MentorPhotoKind kind, String path) {
  final file = path.split('/').last;
  final base = switch (kind) {
    MentorPhotoKind.attendance => ApiConstants.mentorAttendancePhoto,
    MentorPhotoKind.logbook => ApiConstants.mentorLogbookPhoto,
    MentorPhotoKind.microSkill => ApiConstants.mentorMicroSkillPhoto,
  };
  return '${ApiConstants.baseUrl}$base/$file';
}

DateTime? _parseDate(dynamic value) {
  if (value == null) return null;
  // Buang penanda zona waktu: jam dari server sudah WITA (lihat formatToWita).
  final raw = value.toString().replaceAll(RegExp(r'[Zz]$'), '').replaceAll(RegExp(r'[+-]\d{2}:\d{2}$'), '');
  return DateTime.tryParse(raw);
}

/// `Rabu, 03 Des 2026`
String formatDateLong(dynamic value) {
  final d = _parseDate(value);
  return d == null ? '-' : DateFormat('EEEE, dd MMM yyyy', 'id').format(d);
}

/// `03 Des 2026`
String formatDateShort(dynamic value) {
  final d = _parseDate(value);
  return d == null ? '-' : DateFormat('dd MMM yyyy', 'id').format(d);
}

/// `03 Des 2026, 14:05`
String formatDateTime(dynamic value) {
  final d = _parseDate(value);
  return d == null ? '-' : DateFormat('dd MMM yyyy, HH:mm', 'id').format(d);
}

/// Foto profil peserta (storage publik) dengan cadangan inisial nama.
class InternAvatar extends StatelessWidget {
  final String? name;
  final String? photoPath;
  final double size;
  final AppTone tone;

  const InternAvatar({super.key, this.name, this.photoPath, this.size = 40, this.tone = MentorTone.intern});

  factory InternAvatar.of(Map<String, dynamic>? intern, {double size = 40, AppTone tone = MentorTone.intern}) =>
      InternAvatar(name: intern?['name']?.toString(), photoPath: intern?['photo_path']?.toString(), size: size, tone: tone);

  @override
  Widget build(BuildContext context) {
    final initials = (name ?? '?')
        .trim()
        .split(RegExp(r'\s+'))
        .where((w) => w.isNotEmpty)
        .take(2)
        .map((w) => w[0].toUpperCase())
        .join();

    final fallback = Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(color: tone.bg, shape: BoxShape.circle, border: Border.all(color: tone.line)),
      child: Text(
        initials.isEmpty ? '?' : initials,
        style: TextStyle(fontSize: size * 0.36, fontWeight: FontWeight.w800, color: tone.fg),
      ),
    );

    if (photoPath == null || photoPath!.isEmpty) return fallback;

    return ClipOval(
      child: Image.network(
        '${ApiConstants.storageUrl}/$photoPath',
        width: size,
        height: size,
        fit: BoxFit.cover,
        errorBuilder: (_, _, _) => fallback,
      ),
    );
  }
}

/// Foto privat (absensi/logbook/mikro skill) yang dimuat dengan token; ketuk untuk perbesar.
class PrivatePhoto extends StatelessWidget {
  final MentorPhotoKind kind;
  final String path;
  final double width;
  final double height;
  final String? label;

  const PrivatePhoto({super.key, required this.kind, required this.path, this.width = 64, this.height = 64, this.label});

  @override
  Widget build(BuildContext context) {
    final token = context.read<AuthProvider>().token;
    final url = mentorPhotoUrl(kind, path);
    final headers = {'Authorization': 'Bearer ${token ?? ''}'};

    Widget broken(double w, double h) => Container(
          width: w,
          height: h,
          color: AppColors.surfaceContainer,
          child: const Icon(Icons.broken_image_outlined, size: 20, color: AppColors.outlineVariant),
        );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        GestureDetector(
          onTap: () => showDialog(
            context: context,
            builder: (_) => Dialog(
              insetPadding: const EdgeInsets.all(16),
              clipBehavior: Clip.antiAlias,
              child: Stack(
                children: [
                  InteractiveViewer(
                    child: Image.network(url, headers: headers, fit: BoxFit.contain, errorBuilder: (_, _, _) => broken(240, 240)),
                  ),
                  Positioned(
                    top: 4,
                    right: 4,
                    child: IconButton.filledTonal(
                      onPressed: () => Navigator.pop(context),
                      icon: const Icon(Icons.close_rounded),
                    ),
                  ),
                ],
              ),
            ),
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(10),
            child: Image.network(
              url,
              headers: headers,
              width: width,
              height: height,
              fit: BoxFit.cover,
              errorBuilder: (_, _, _) => broken(width, height),
            ),
          ),
        ),
        if (label != null) ...[
          const SizedBox(height: 3),
          Text(label!, style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w600, color: AppColors.outline)),
        ],
      ],
    );
  }
}

/// Badge status persetujuan logbook.
class ApprovalBadge extends StatelessWidget {
  final String? status;
  const ApprovalBadge(this.status, {super.key});

  @override
  Widget build(BuildContext context) {
    if (status == 'approved') {
      return MBadge.tone('Disetujui', AppTone.green, icon: Icons.verified_rounded);
    }
    return MBadge.tone('Menunggu', AppTone.amber, icon: Icons.schedule_rounded);
  }
}

/// Badge status laporan akhir.
class ReportStatusBadge extends StatelessWidget {
  final Map<String, dynamic> report;
  const ReportStatusBadge(this.report, {super.key});

  @override
  Widget build(BuildContext context) {
    final status = report['status']?.toString();
    if (report['needs_revision'] == true) {
      return MBadge.tone('Perlu Revisi', AppTone.rose, icon: Icons.edit_note_rounded);
    }
    if (status == 'approved' || report['grade'] != null) {
      return MBadge.tone('Dinilai${report['grade'] != null ? ' · ${report['grade']}' : ''}', AppTone.green, icon: Icons.verified_rounded);
    }
    return MBadge.tone('Belum Dinilai', AppTone.amber, icon: Icons.schedule_rounded);
  }
}

/// Dropdown filter peserta (opsi dari kunci `interns` di respons API).
class InternFilterField extends StatelessWidget {
  final List<Map<String, dynamic>> options;
  final int? value;
  final ValueChanged<int?> onChanged;

  const InternFilterField({super.key, required this.options, required this.value, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    final ids = options.map((o) => o['id']).toSet();
    return DropdownButtonFormField<int?>(
      initialValue: ids.contains(value) ? value : null,
      isExpanded: true,
      decoration: const InputDecoration(
        prefixIcon: Icon(Icons.person_search_rounded, size: 20),
        contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 12),
      ),
      items: [
        const DropdownMenuItem<int?>(value: null, child: Text('Semua peserta')),
        for (final o in options)
          DropdownMenuItem<int?>(
            value: o['id'] as int?,
            child: Text(
              '${o['name']}${o['is_active'] == false ? ' (alumni)' : ''}',
              overflow: TextOverflow.ellipsis,
            ),
          ),
      ],
      onChanged: onChanged,
    );
  }
}

/// Tampilan isi daftar: loading pertama, error dengan tombol coba lagi, atau kosong.
class MentorListState extends StatelessWidget {
  final bool isLoading;
  final bool hasData;
  final String? error;
  final VoidCallback onRetry;
  final IconData emptyIcon;
  final String emptyTitle;
  final String? emptySubtitle;
  final Widget child;

  const MentorListState({
    super.key,
    required this.isLoading,
    required this.hasData,
    required this.error,
    required this.onRetry,
    required this.emptyIcon,
    required this.emptyTitle,
    this.emptySubtitle,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    if (isLoading && !hasData) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 36),
        child: Center(child: CircularProgressIndicator()),
      );
    }
    if (error != null && !hasData) {
      return MEmpty(
        icon: Icons.cloud_off_rounded,
        title: 'Gagal memuat data',
        subtitle: error,
        action: OutlinedButton.icon(
          onPressed: onRetry,
          icon: const Icon(Icons.refresh_rounded, size: 18),
          label: const Text('Coba lagi'),
        ),
      );
    }
    if (!hasData) {
      return MEmpty(icon: emptyIcon, title: emptyTitle, subtitle: emptySubtitle);
    }
    return child;
  }
}

/// AppBar halaman tab mentor: logo + avatar yang membuka tab Profil.
PreferredSizeWidget mentorTabAppBar(BuildContext context, {VoidCallback? onProfile}) {
  final auth = context.watch<AuthProvider>();
  return AppBar(
    automaticallyImplyLeading: false,
    titleSpacing: 16,
    title: const BrandTitle(),
    actions: [
      Padding(
        padding: const EdgeInsets.only(right: 16),
        child: GestureDetector(
          onTap: onProfile,
          child: CircleAvatar(
            radius: 19,
            backgroundColor: AppColors.heroBorder,
            child: CircleAvatar(radius: 17, backgroundImage: NetworkImage(auth.avatarUrl(fallbackName: 'Mentor'))),
          ),
        ),
      ),
    ],
  );
}

/// Baris filter berbentuk chip yang bisa digeser.
class MentorChoiceChips<T> extends StatelessWidget {
  final List<(T, String)> choices;
  final T selected;
  final ValueChanged<T> onSelected;
  final AppTone tone;

  const MentorChoiceChips({super.key, required this.choices, required this.selected, required this.onSelected, required this.tone});

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          for (final (value, label) in choices) ...[
            ChoiceChip(
              label: Text(label),
              selected: value == selected,
              onSelected: (_) => onSelected(value),
              selectedColor: tone.bg,
              labelStyle: TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w700,
                color: value == selected ? tone.fg : AppColors.outline,
              ),
              side: BorderSide(color: value == selected ? tone.line : AppColors.cardBorder),
              backgroundColor: Colors.white,
              showCheckmark: false,
            ),
            const SizedBox(width: 8),
          ],
        ],
      ),
    );
  }
}

/// Grid dua kolom untuk tile statistik (tinggi baris mengikuti isi).
class MentorGrid extends StatelessWidget {
  final List<Widget> children;
  const MentorGrid({super.key, required this.children});

  @override
  Widget build(BuildContext context) {
    final rows = <Widget>[];
    for (var i = 0; i < children.length; i += 2) {
      if (rows.isNotEmpty) rows.add(const SizedBox(height: 12));
      rows.add(IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(child: children[i]),
            const SizedBox(width: 12),
            Expanded(child: i + 1 < children.length ? children[i + 1] : const SizedBox()),
          ],
        ),
      ));
    }
    return Column(children: rows);
  }
}

/// Baris daftar bergaya `.m-row` web.
class MentorRow extends StatelessWidget {
  final Widget leading;
  final String title;
  final String? subtitle;
  final Widget? trailing;
  final Widget? bottom;
  final VoidCallback? onTap;

  const MentorRow({super.key, required this.leading, required this.title, this.subtitle, this.trailing, this.bottom, this.onTap});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.row,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.xl),
        side: const BorderSide(color: AppColors.rowBorder),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  leading,
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700, color: AppColors.onSurface),
                        ),
                        if (subtitle != null && subtitle!.isNotEmpty) ...[
                          const SizedBox(height: 2),
                          Text(
                            subtitle!,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontSize: 11.5, color: AppColors.outline, height: 1.35),
                          ),
                        ],
                      ],
                    ),
                  ),
                  if (trailing != null) ...[const SizedBox(width: 8), trailing!],
                  if (onTap != null && trailing == null)
                    const Icon(Icons.chevron_right_rounded, color: AppColors.outlineVariant),
                ],
              ),
              if (bottom != null) ...[const SizedBox(height: 10), bottom!],
            ],
          ),
        ),
      ),
    );
  }
}

/// Daftar baris dengan jarak antar-item.
Widget mentorRows(List<Widget> rows) {
  return Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      for (var i = 0; i < rows.length; i++) ...[
        if (i > 0) const SizedBox(height: 8),
        rows[i],
      ],
    ],
  );
}
