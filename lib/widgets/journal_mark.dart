import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

/// Logo Jurnal Absensi yang digambar dengan widget: halaman jurnal bergaris
/// yang dicap "hadir". Proporsinya sama dengan ikon aplikasi
/// (tool/generate_icon.py), sehingga splash dan ikon terlihat satu keluarga.
///
/// Setiap bagian punya nilai progres 0..1 supaya bisa dianimasikan dari luar:
/// [tileScale] dan [tileRound] membentuk tetes tinta yang melebar menjadi kotak,
/// [page] memunculkan halaman, [stamp] menekan cap ke halaman.
class JournalMark extends StatelessWidget {
  const JournalMark({
    super.key,
    this.size = 120,
    this.tileScale = 1,
    this.tileRound = 0,
    this.page = 1,
    this.stamp = 1,
    this.stampOpacity = 1,
  });

  final double size;

  /// Skala kotak biru (0.3 = tetes tinta kecil, 1 = kotak ikon).
  final double tileScale;

  /// 1 = bulat penuh (tetes), 0 = sudut membulat seperti ikon.
  final double tileRound;

  /// Progres halaman jurnal muncul (0..1).
  final double page;

  /// Skala cap: >1 saat masih di udara, 1 saat sudah menempel.
  final double stamp;

  /// Kepekatan tinta cap (0..1).
  final double stampOpacity;

  static const Color _blueTop = Color(0xFF3A70FF);
  static const Color _blueBottom = Color(0xFF1F4FE6);
  static const Color _rule = Color(0xFFC7D4FC);
  static const Color _margin = Color(0xFFEC5C58);

  @override
  Widget build(BuildContext context) {
    final s = size;
    final radius = s * (0.22 + (0.5 - 0.22) * tileRound);

    return SizedBox.square(
      dimension: s,
      child: Stack(
        clipBehavior: Clip.none,
        alignment: Alignment.center,
        children: [
          // Kotak biru / tetes tinta
          Transform.scale(
            scale: tileScale,
            child: Container(
              width: s,
              height: s,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(radius),
                gradient: const LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [_blueTop, _blueBottom],
                ),
                boxShadow: [
                  BoxShadow(
                    color: AppTheme.primaryColor.withValues(alpha: 0.28 * tileScale),
                    blurRadius: s * 0.18,
                    offset: Offset(0, s * 0.08),
                  ),
                ],
              ),
            ),
          ),

          // Halaman jurnal
          if (page > 0)
            Opacity(
              opacity: page.clamp(0.0, 1.0),
              child: Transform.translate(
                offset: Offset(-0.035 * s, -0.03 * s + (1 - page) * 0.08 * s),
                child: Transform.rotate(
                  angle: 6 * math.pi / 180,
                  child: _Page(width: s * 0.5, height: s * 0.62, unit: s),
                ),
              ),
            ),

          // Cap "hadir"
          if (stampOpacity > 0)
            Transform.translate(
              offset: Offset(0.175 * s, 0.19 * s),
              child: Opacity(
                opacity: stampOpacity.clamp(0.0, 1.0),
                child: Transform.scale(
                  scale: stamp,
                  child: Transform.rotate(
                    angle: -14 * math.pi / 180,
                    child: _Stamp(diameter: s * 0.36, unit: s),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _Page extends StatelessWidget {
  const _Page({required this.width, required this.height, required this.unit});

  final double width;
  final double height;
  final double unit;

  @override
  Widget build(BuildContext context) {
    Widget line({required double top, required double from, required double to, required Color color, required double thick}) {
      return Positioned(
        top: height * top - thick / 2,
        left: width * from,
        width: width * (to - from),
        height: thick,
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(thick / 2),
          ),
        ),
      );
    }

    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(unit * 0.055),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF0A1E6E).withValues(alpha: 0.30),
            blurRadius: unit * 0.06,
            offset: Offset(unit * 0.012, unit * 0.03),
          ),
        ],
      ),
      child: Stack(
        children: [
          // garis margin merah
          Positioned(
            left: width * 0.15 - unit * 0.0055,
            top: height * 0.10,
            bottom: height * 0.10,
            width: unit * 0.011,
            child: const ColoredBox(color: JournalMark._margin),
          ),
          line(top: 0.16, from: 0.24, to: 0.56, color: AppTheme.primaryColor, thick: unit * 0.024),
          for (var i = 0; i < 4; i++)
            line(top: 0.30 + i * 0.15, from: 0.24, to: 0.84, color: JournalMark._rule, thick: unit * 0.014),
        ],
      ),
    );
  }
}

class _Stamp extends StatelessWidget {
  const _Stamp({required this.diameter, required this.unit});

  final double diameter;
  final double unit;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: diameter,
      height: diameter,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: const Color(0xFFECF6EC).withValues(alpha: 0.82),
        border: Border.all(color: AppTheme.hadirText, width: unit * 0.026),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF002800).withValues(alpha: 0.25),
            blurRadius: unit * 0.04,
            offset: Offset(0, unit * 0.02),
          ),
        ],
      ),
      padding: EdgeInsets.all(diameter * 0.075),
      child: Container(
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          border: Border.all(
            color: AppTheme.hadirText.withValues(alpha: 0.9),
            width: unit * 0.009,
          ),
        ),
        child: Icon(Icons.check_rounded, color: AppTheme.hadirText, size: diameter * 0.62),
      ),
    );
  }
}
