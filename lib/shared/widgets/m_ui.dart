import 'package:flutter/material.dart';
import '../theme/app_theme.dart';

/// Logo SIMAGANG (gambar sudah berisi tulisan berwarna). Tulisan berfont Etna
/// hanya dipakai bila gambar gagal dimuat.
class BrandTitle extends StatelessWidget {
  final double logoSize;
  final double fontSize;

  const BrandTitle({super.key, this.logoSize = 44, this.fontSize = 20});

  @override
  Widget build(BuildContext context) {
    TextSpan part(String text, Color color) => TextSpan(text: text, style: TextStyle(color: color));
    return Image.asset(
      'assets/images/logo.png',
      height: logoSize,
      fit: BoxFit.contain,
      errorBuilder: (context, error, stackTrace) => Text.rich(
        TextSpan(children: [
          part('SI', AppColors.brandSi),
          part('MA', AppColors.brandMa),
          part('GA', AppColors.brandGa),
          part('NG', AppColors.brandNg),
        ]),
        style: TextStyle(fontFamily: 'Etna', fontSize: fontSize, letterSpacing: 0.5, height: 1),
      ),
    );
  }
}

class MIconChip extends StatelessWidget {
  final IconData icon;
  final AppTone tone;
  final double size;
  final bool filled;

  const MIconChip({super.key, required this.icon, this.tone = AppTone.blue, this.size = 36, this.filled = false});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: filled ? tone.icon : tone.bg,
        borderRadius: BorderRadius.circular(size * 0.28),
        boxShadow: filled
            ? [BoxShadow(color: tone.icon.withValues(alpha: 0.45), blurRadius: 14, offset: const Offset(0, 6), spreadRadius: -6)]
            : null,
      ),
      child: Icon(icon, size: size * 0.44, color: filled ? Colors.white : tone.icon),
    );
  }
}

class MBadge extends StatelessWidget {
  final String text;
  final Color background;
  final Color foreground;
  final IconData? icon;

  const MBadge({
    super.key,
    required this.text,
    this.background = AppColors.primarySoft,
    this.foreground = AppColors.primary,
    this.icon,
  });

  /// Lencana dengan warna tone.
  factory MBadge.tone(String text, AppTone tone, {IconData? icon}) =>
      MBadge(text: text, background: tone.bg, foreground: tone.fg, icon: icon);

  factory MBadge.status(String? status) {
    switch ((status ?? '').toLowerCase()) {
      case 'hadir':
        return const MBadge(text: 'Hadir', background: Color(0xFFDCFCE7), foreground: Color(0xFF15803D));
      case 'izin':
        return const MBadge(text: 'Izin', background: Color(0xFFFEF9C3), foreground: Color(0xFFA16207));
      case 'sakit':
        return const MBadge(text: 'Sakit', background: Color(0xFFFFEDD5), foreground: Color(0xFFC2410C));
      case 'alfa':
      case 'alpha':
      case 'tidak hadir':
      case 'tidak_hadir':
        return const MBadge(text: 'Tidak Hadir', background: Color(0xFFFEE2E2), foreground: Color(0xFFB91C1C));
      case '':
        return const MBadge(text: 'Belum Absen', background: Color(0xFFF1F5F9), foreground: AppColors.outline);
      default:
        final s = status!;
        return MBadge(
          text: s[0].toUpperCase() + s.substring(1),
          background: const Color(0xFFF1F5F9),
          foreground: AppColors.outline,
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 4),
      decoration: BoxDecoration(color: background, borderRadius: BorderRadius.circular(999)),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 12, color: foreground),
            const SizedBox(width: 5),
          ],
          Flexible(
            child: Text(
              text,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: foreground),
            ),
          ),
        ],
      ),
    );
  }
}

/// Kartu kontainer (.m-card) dengan header ikon + judul + subjudul + lencana.
class MCard extends StatelessWidget {
  final IconData? icon;
  final AppTone tone;
  final String? title;
  final String? subtitle;
  final Widget? trailing;
  final Widget child;
  final EdgeInsetsGeometry padding;
  final Color? color;
  final Color? borderColor;

  const MCard({
    super.key,
    this.icon,
    this.tone = AppTone.blue,
    this.title,
    this.subtitle,
    this.trailing,
    required this.child,
    this.padding = const EdgeInsets.fromLTRB(16, 14, 16, 18),
    this.color,
    this.borderColor,
  });

  @override
  Widget build(BuildContext context) {
    final hasHead = title != null;
    return Container(
      width: double.infinity,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: color ?? AppColors.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(AppRadius.card),
        border: Border.all(color: borderColor ?? AppColors.cardBorder),
        boxShadow: AppShadow.card,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          if (hasHead)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
              child: Row(
                children: [
                  if (icon != null) ...[
                    MIconChip(icon: icon!, tone: tone),
                    const SizedBox(width: 12),
                  ],
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          title!,
                          style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: AppColors.onSurface),
                        ),
                        if (subtitle != null) ...[
                          const SizedBox(height: 2),
                          Text(subtitle!, style: const TextStyle(fontSize: 12.5, color: AppColors.outline)),
                        ],
                      ],
                    ),
                  ),
                  if (trailing != null) ...[
                    const SizedBox(width: 8),
                    trailing!,
                  ],
                ],
              ),
            ),
          Padding(padding: padding, child: child),
        ],
      ),
    );
  }
}

/// Tile statistik (.m-tile): ikon putih, angka besar, label bertone, bar progres.
class MTile extends StatelessWidget {
  final AppTone tone;
  final IconData icon;
  final String value;
  final String? suffix;
  final String label;

  /// 0..1; null = tanpa bar.
  final double? progress;
  final VoidCallback? onTap;

  const MTile({
    super.key,
    required this.tone,
    required this.icon,
    required this.value,
    required this.label,
    this.suffix,
    this.progress,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: tone.bg,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.card),
        side: BorderSide(color: tone.line),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(14, 14, 14, 14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(12),
                      boxShadow: [
                        const BoxShadow(color: Color(0x0F0F172A), blurRadius: 2, offset: Offset(0, 1)),
                        BoxShadow(
                          color: tone.icon.withValues(alpha: 0.35),
                          blurRadius: 12,
                          offset: const Offset(0, 6),
                          spreadRadius: -8,
                        ),
                      ],
                    ),
                    child: Icon(icon, size: 18, color: tone.icon),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text.rich(
                          TextSpan(children: [
                            TextSpan(text: value),
                            if (suffix != null)
                              TextSpan(
                                text: suffix,
                                style: TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.onSurface.withValues(alpha: 0.65),
                                ),
                              ),
                          ]),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.w800,
                            letterSpacing: -0.4,
                            height: 1.1,
                            color: AppColors.onSurface,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          label,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: tone.fg),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              if (progress != null) ...[
                const SizedBox(height: 10),
                MProgressBar(value: progress!, color: tone.icon, height: 4),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// Bar progres membulat dengan animasi masuk.
class MProgressBar extends StatelessWidget {
  final double value;
  final Color? color;
  final Gradient? gradient;
  final double height;
  final Color trackColor;

  const MProgressBar({
    super.key,
    required this.value,
    this.color,
    this.gradient,
    this.height = 5,
    this.trackColor = const Color(0x2E64748B),
  });

  @override
  Widget build(BuildContext context) {
    final v = value.isNaN ? 0.0 : value.clamp(0.0, 1.0);
    return ClipRRect(
      borderRadius: BorderRadius.circular(99),
      child: Container(
        height: height,
        color: trackColor,
        alignment: Alignment.centerLeft,
        child: TweenAnimationBuilder<double>(
          tween: Tween(begin: 0, end: v),
          duration: const Duration(milliseconds: 1100),
          curve: Curves.easeOutCubic,
          builder: (context, t, _) => FractionallySizedBox(
            widthFactor: t,
            child: Container(
              decoration: BoxDecoration(
                color: gradient == null ? (color ?? AppColors.primary) : null,
                gradient: gradient,
                borderRadius: BorderRadius.circular(99),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Banner hero lembut (.m-hero) dengan cahaya radial di pojok kanan atas.
class MHero extends StatelessWidget {
  final Widget child;
  final Color background;
  final Color border;
  final Color glow;
  final EdgeInsetsGeometry padding;

  const MHero({
    super.key,
    required this.child,
    this.background = AppColors.hero,
    this.border = AppColors.heroBorder,
    this.glow = const Color(0x2E3B82F6),
    this.padding = const EdgeInsets.all(20),
  });

  /// Banner bertone untuk judul halaman (.hero-strip di page-ui.css).
  factory MHero.tone(AppTone tone, {required Widget child, EdgeInsetsGeometry? padding}) {
    return MHero(
      background: tone.bg,
      border: tone.line,
      glow: tone.icon.withValues(alpha: 0.16),
      padding: padding ?? const EdgeInsets.all(18),
      child: child,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(AppRadius.hero),
        border: Border.all(color: border),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [background, Color.lerp(background, Colors.white, 0.55)!],
        ),
      ),
      child: Stack(
        // Isi banner selebar banner, supaya konten yang di-center benar-benar di tengah.
        fit: StackFit.passthrough,
        children: [
          Positioned(
            right: -60,
            top: -80,
            child: IgnorePointer(
              child: Container(
                width: 240,
                height: 240,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: RadialGradient(colors: [glow, glow.withValues(alpha: 0)], stops: const [0, 0.7]),
                ),
              ),
            ),
          ),
          Padding(padding: padding, child: child),
        ],
      ),
    );
  }
}

/// Judul halaman bergaya banner web: chip ikon bertone + judul + deskripsi.
class MPageHeader extends StatelessWidget {
  final AppTone tone;
  final IconData icon;
  final String title;
  final String? subtitle;
  final Widget? trailing;
  final Widget? bottom;

  const MPageHeader({
    super.key,
    required this.tone,
    required this.icon,
    required this.title,
    this.subtitle,
    this.trailing,
    this.bottom,
  });

  @override
  Widget build(BuildContext context) {
    return MHero.tone(
      tone,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              MIconChip(icon: icon, tone: tone, size: 46, filled: true),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.3,
                        color: Color(0xFF0F172A),
                      ),
                    ),
                    if (subtitle != null) ...[
                      const SizedBox(height: 3),
                      Text(subtitle!, style: const TextStyle(fontSize: 12.5, color: Color(0xFF55637A), height: 1.4)),
                    ],
                  ],
                ),
              ),
              if (trailing != null) ...[
                const SizedBox(width: 8),
                trailing!,
              ],
            ],
          ),
          if (bottom != null) ...[
            const SizedBox(height: 14),
            bottom!,
          ],
        ],
      ),
    );
  }
}

/// Tile aksi cepat (.m-action-tile).
class MActionTile extends StatelessWidget {
  final AppTone tone;
  final IconData icon;
  final String title;
  final String? description;
  final VoidCallback onTap;

  const MActionTile({
    super.key,
    required this.tone,
    required this.icon,
    required this.title,
    this.description,
    required this.onTap,
  });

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
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: tone.bg,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: tone.line),
                ),
                child: Icon(icon, size: 18, color: tone.icon),
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: AppColors.onSurface),
                    ),
                  ),
                  const Icon(Icons.arrow_forward_rounded, size: 14, color: AppColors.outlineVariant),
                ],
              ),
              if (description != null) ...[
                const SizedBox(height: 3),
                Text(
                  description!,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 11.5, color: AppColors.outline, height: 1.3),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// Keadaan kosong (.m-empty).
class MEmpty extends StatelessWidget {
  final IconData icon;
  final String title;
  final String? subtitle;
  final Widget? action;

  const MEmpty({super.key, required this.icon, required this.title, this.subtitle, this.action});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 32, horizontal: 16),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 40, color: AppColors.outlineVariant.withValues(alpha: 0.7)),
          const SizedBox(height: 10),
          Text(
            title,
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600, color: AppColors.outline),
          ),
          if (subtitle != null) ...[
            const SizedBox(height: 4),
            Text(
              subtitle!,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 12, color: AppColors.outlineVariant),
            ),
          ],
          if (action != null) ...[
            const SizedBox(height: 16),
            action!,
          ],
        ],
      ),
    );
  }
}

/// Label seksi huruf kapital kecil (.m-label / .sb-cap).
class MLabel extends StatelessWidget {
  final String text;
  const MLabel(this.text, {super.key});

  @override
  Widget build(BuildContext context) {
    return Text(
      text.toUpperCase(),
      style: const TextStyle(
        fontSize: 11,
        fontWeight: FontWeight.w700,
        letterSpacing: 1.1,
        color: AppColors.outlineVariant,
      ),
    );
  }
}

/// Baris info berlatar abu lembut (kotak check-in/out di dashboard web).
class MInfoRow extends StatelessWidget {
  final IconData icon;
  final Color iconBg;
  final Color iconColor;
  final String label;
  final String value;
  final Widget? trailing;

  const MInfoRow({
    super.key,
    required this.icon,
    required this.label,
    required this.value,
    this.iconBg = const Color(0xFFDBEAFE),
    this.iconColor = const Color(0xFF2563EB),
    this.trailing,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.row,
        borderRadius: BorderRadius.circular(AppRadius.xl),
        border: Border.all(color: AppColors.rowBorder),
      ),
      child: Row(
        children: [
          Container(
            width: 32,
            height: 32,
            decoration: BoxDecoration(color: iconBg, borderRadius: BorderRadius.circular(8)),
            child: Icon(icon, size: 15, color: iconColor),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label, style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600, color: AppColors.outline)),
                const SizedBox(height: 1),
                Text(value, style: monoStyle(fontSize: 13.5, fontWeight: FontWeight.w500)),
              ],
            ),
          ),
          ?trailing,
        ],
      ),
    );
  }
}

/// Kontrol halaman (paginasi) bergaya web.
class MPagination extends StatelessWidget {
  final int currentPage;
  final int lastPage;
  final ValueChanged<int> onPageChanged;

  const MPagination({super.key, required this.currentPage, required this.lastPage, required this.onPageChanged});

  @override
  Widget build(BuildContext context) {
    if (lastPage <= 1) return const SizedBox.shrink();
    Widget btn(IconData icon, int? target) {
      final enabled = target != null;
      return Material(
        color: Colors.white,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(10),
          side: const BorderSide(color: AppColors.cardBorder),
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(10),
          onTap: enabled ? () => onPageChanged(target) : null,
          child: SizedBox(
            width: 40,
            height: 40,
            child: Icon(icon, size: 20, color: enabled ? AppColors.onSurface : AppColors.outlineVariant.withValues(alpha: 0.5)),
          ),
        ),
      );
    }

    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        btn(Icons.chevron_left_rounded, currentPage > 1 ? currentPage - 1 : null),
        const SizedBox(width: 12),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          decoration: BoxDecoration(
            color: AppColors.primarySoft,
            borderRadius: BorderRadius.circular(10),
          ),
          child: Text(
            'Halaman $currentPage dari $lastPage',
            style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: AppColors.primary),
          ),
        ),
        const SizedBox(width: 12),
        btn(Icons.chevron_right_rounded, currentPage < lastPage ? currentPage + 1 : null),
      ],
    );
  }
}

/// Label field formulir (huruf tebal kecil seperti form web).
class MFieldLabel extends StatelessWidget {
  final String text;
  final bool optional;
  final String? hint;

  const MFieldLabel(this.text, {super.key, this.optional = false, this.hint});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text.rich(
            TextSpan(children: [
              TextSpan(text: text),
              if (optional)
                const TextSpan(
                  text: '  (opsional)',
                  style: TextStyle(fontWeight: FontWeight.w500, color: AppColors.outlineVariant),
                ),
            ]),
            style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: Color(0xFF334155)),
          ),
          if (hint != null) ...[
            const SizedBox(height: 2),
            Text(hint!, style: const TextStyle(fontSize: 11.5, color: AppColors.outline)),
          ],
        ],
      ),
    );
  }
}

/// Kotak pilihan bergaya input (mis. pemilih tanggal).
class MPickerBox extends StatelessWidget {
  final IconData icon;
  final String text;
  final VoidCallback? onTap;
  final IconData trailingIcon;

  const MPickerBox({
    super.key,
    required this.icon,
    required this.text,
    this.onTap,
    this.trailingIcon = Icons.expand_more_rounded,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.input),
        side: const BorderSide(color: AppColors.inputBorder),
      ),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppRadius.input),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
          child: Row(
            children: [
              Icon(icon, size: 19, color: AppColors.primary),
              const SizedBox(width: 12),
              Expanded(
                child: Text(text, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: AppColors.onSurface)),
              ),
              Icon(trailingIcon, color: AppColors.outline),
            ],
          ),
        ),
      ),
    );
  }
}

/// Area unggah file/foto dengan garis putus-putus dan pratinjau opsional.
class MUploadBox extends StatelessWidget {
  final VoidCallback? onTap;
  final Widget? preview;
  final String title;
  final String subtitle;
  final IconData icon;
  final double height;

  const MUploadBox({
    super.key,
    this.onTap,
    this.preview,
    this.title = 'Pilih Gambar',
    this.subtitle = 'Ketuk untuk memilih dari galeri',
    this.icon = Icons.add_photo_alternate_outlined,
    this.height = 170,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AppRadius.xl),
      child: CustomPaint(
        painter: _DashedBorderPainter(color: preview == null ? AppColors.heroBorder : Colors.transparent),
        child: Container(
          height: height,
          width: double.infinity,
          clipBehavior: Clip.antiAlias,
          decoration: BoxDecoration(
            color: preview == null ? const Color(0xFFF8FAFF) : AppColors.row,
            borderRadius: BorderRadius.circular(AppRadius.xl),
          ),
          child: preview != null
              ? Stack(
                  fit: StackFit.expand,
                  children: [
                    preview!,
                    Positioned(
                      right: 10,
                      bottom: 10,
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                        decoration: BoxDecoration(
                          color: Colors.black.withValues(alpha: 0.55),
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: const Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(Icons.edit_rounded, size: 13, color: Colors.white),
                            SizedBox(width: 5),
                            Text('Ganti', style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: Colors.white)),
                          ],
                        ),
                      ),
                    ),
                  ],
                )
              : Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Container(
                      width: 46,
                      height: 46,
                      decoration: BoxDecoration(color: AppColors.primarySoft, borderRadius: BorderRadius.circular(12)),
                      child: Icon(icon, color: AppColors.primary),
                    ),
                    const SizedBox(height: 10),
                    Text(title, style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700, color: AppColors.onSurface)),
                    const SizedBox(height: 2),
                    Text(subtitle, style: const TextStyle(fontSize: 11.5, color: AppColors.outline)),
                  ],
                ),
        ),
      ),
    );
  }
}

class _DashedBorderPainter extends CustomPainter {
  final Color color;
  _DashedBorderPainter({required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    if (color.a == 0) return;
    final paint = Paint()
      ..color = color
      ..strokeWidth = 1.5
      ..style = PaintingStyle.stroke;
    final path = Path()
      ..addRRect(RRect.fromRectAndRadius(Offset.zero & size, const Radius.circular(AppRadius.xl)));
    for (final metric in path.computeMetrics()) {
      double distance = 0;
      while (distance < metric.length) {
        canvas.drawPath(metric.extractPath(distance, distance + 6), paint);
        distance += 11;
      }
    }
  }

  @override
  bool shouldRepaint(covariant _DashedBorderPainter oldDelegate) => oldDelegate.color != color;
}
