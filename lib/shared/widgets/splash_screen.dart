import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

/// Layar pemuatan yang meniru splash screen web SIMAGANG
/// (resources/views/components/splash-screen.blade.php + public/css/splash.css):
/// logo Komdigi dengan dua cincin berdenyut, tulisan SIMAGANG berwarna yang
/// muncul bergantian, bar kemajuan berkilau, persentase, dan teks tahapan.
class SplashLoading extends StatefulWidget {
  const SplashLoading({super.key});

  @override
  State<SplashLoading> createState() => _SplashLoadingState();
}

class _SplashLoadingState extends State<SplashLoading> with SingleTickerProviderStateMixin {
  static const _ink = Color(0xFF0F172A);
  static const _muted = Color(0xFF64748B);
  static const _track = Color(0xFFDBE4EF);
  static const _ring = Color(0x47086BB0); // rgba(8,107,176,.28)
  static const _glow = Color(0x382DABE2); // rgba(45,171,226,.22)
  static const _fillColors = [Color(0xFF086BB0), Color(0xFF2DABE2)];

  static const _word = [
    ('SI', Color(0xFF9D272A)),
    ('MA', Color(0xFF086BB0)),
    ('GA', Color(0xFF2DABE2)),
    ('NG', Color(0xFFEFC400)),
  ];

  // Sama dengan STAGES di public/js/splash.js.
  static const _stages = [
    (0, 'Menyiapkan tampilan…'),
    (35, 'Memuat komponen…'),
    (70, 'Menyelaraskan data…'),
    (94, 'Hampir selesai…'),
  ];

  late final Ticker _ticker;
  Duration _elapsed = Duration.zero;

  @override
  void initState() {
    super.initState();
    _ticker = createTicker((elapsed) => setState(() => _elapsed = elapsed))..start();
  }

  @override
  void dispose() {
    _ticker.dispose();
    super.dispose();
  }

  double get _t => _elapsed.inMicroseconds / 1e6;

  /// Kemajuan semu: naik cepat lalu melambat mendekati 94%, seperti di web.
  /// Layar ini hilang sendiri begitu pengecekan login selesai.
  double get _progress => 94 * (1 - math.exp(-_t / 1.4));

  /// Animasi "rise" web: muncul dari 12px di bawah sambil memudar masuk.
  Widget _rise(Widget child, {double delay = 0, double duration = 0.6}) {
    final raw = ((_t - delay) / duration).clamp(0.0, 1.0);
    final v = Curves.easeOutCubic.transform(raw);
    return Opacity(
      opacity: v,
      child: Transform.translate(offset: Offset(0, 12 * (1 - v)), child: child),
    );
  }

  Widget _ringAt(double offset) {
    final p = ((_t + offset) % 2.2) / 2.2;
    final v = Curves.easeOut.transform(p);
    return Transform.scale(
      scale: 0.78 + (1.45 - 0.78) * v,
      child: Opacity(
        opacity: 0.9 * (1 - v),
        child: Container(
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(color: _ring, width: 2),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.sizeOf(context);
    final progress = _progress;
    final pct = progress.round();
    var status = _stages.first.$2;
    for (final s in _stages) {
      if (pct >= s.$1) status = s.$2;
    }

    // Glow bernapas (3.6 dtk) dan kilau bar (1.5 dtk).
    final breathe = (1 - math.cos(_t / 3.6 * 2 * math.pi)) / 2;
    final shimmer = Curves.easeInOut.transform((_t % 1.5) / 1.5);
    final glowSize = math.min(560.0, size.width * 1.2);
    final barWidth = math.min(320.0, size.width * 0.84);

    return Scaffold(
      body: Container(
        width: double.infinity,
        height: double.infinity,
        decoration: const BoxDecoration(
          gradient: RadialGradient(
            center: Alignment(0, -0.32),
            radius: 1.1,
            colors: [Color(0xFFE4F0FF), Color(0xFFF4F8FD), Colors.white],
            stops: [0, 0.52, 1],
          ),
        ),
        child: Stack(
          alignment: Alignment.center,
          children: [
            Align(
              alignment: const Alignment(0, -0.28),
              child: Opacity(
                opacity: 0.75 + 0.25 * breathe,
                child: Transform.scale(
                  scale: 1 + 0.06 * breathe,
                  child: Container(
                    width: glowSize,
                    height: glowSize,
                    decoration: const BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: RadialGradient(colors: [_glow, Color(0x002DABE2)], stops: [0, 0.62]),
                    ),
                  ),
                ),
              ),
            ),
            SizedBox(
              width: barWidth,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  _rise(
                    duration: 0.7,
                    SizedBox(
                      width: 92,
                      height: 92,
                      child: Stack(
                        fit: StackFit.expand,
                        children: [
                          _ringAt(0),
                          _ringAt(1.1),
                          Center(
                            child: Image.asset('assets/images/logo_komdigi.png', width: 58, height: 58, fit: BoxFit.contain),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        for (var i = 0; i < _word.length; i++)
                          _rise(
                            delay: 0.08 * (i + 1),
                            Text(
                              _word[i].$1,
                              style: TextStyle(
                                fontSize: math.min(46, math.max(34, size.width * 0.10)),
                                fontWeight: FontWeight.w800,
                                height: 1.05,
                                letterSpacing: 1.6,
                                color: _word[i].$2,
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 6),
                  _rise(
                    delay: 0.4,
                    const Text(
                      'Sistem Manajemen Magang',
                      style: TextStyle(fontSize: 13, letterSpacing: 0.26, color: _muted),
                    ),
                  ),
                  const SizedBox(height: 30),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(999),
                    child: SizedBox(
                      // Lebar penuh: track selalu utuh, isi bar tumbuh dari kiri.
                      width: double.infinity,
                      height: 6,
                      child: Stack(
                        children: [
                          const Positioned.fill(child: ColoredBox(color: _track)),
                          FractionallySizedBox(
                            // Terisi dari kiri, sama seperti transform-origin: left di web.
                            alignment: Alignment.centerLeft,
                            widthFactor: progress / 100,
                            heightFactor: 1,
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(999),
                              child: Stack(
                                children: [
                                  const Positioned.fill(
                                    child: DecoratedBox(
                                      decoration: BoxDecoration(gradient: LinearGradient(colors: _fillColors)),
                                    ),
                                  ),
                                  Positioned.fill(
                                    child: FractionalTranslation(
                                      translation: Offset(-1 + 2 * shimmer, 0),
                                      child: const DecoratedBox(
                                        decoration: BoxDecoration(
                                          gradient: LinearGradient(
                                            colors: [Color(0x00FFFFFF), Color(0x8CFFFFFF), Color(0x00FFFFFF)],
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(child: Text(status, style: const TextStyle(fontSize: 12, color: _muted))),
                      Text(
                        '$pct%',
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: _ink,
                          fontFeatures: [FontFeature.tabularFigures()],
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            Positioned(
              left: 0,
              right: 0,
              bottom: math.max(22, MediaQuery.paddingOf(context).bottom + 12),
              child: const Opacity(
                opacity: 0.8,
                child: Text(
                  'BBLSDM KOMDIGI MAKASSAR',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 11, letterSpacing: 0.66, color: _muted),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
