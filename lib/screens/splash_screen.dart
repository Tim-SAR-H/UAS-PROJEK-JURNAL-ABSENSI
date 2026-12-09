import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../providers/auth_provider.dart';
import '../theme/app_theme.dart';
import '../widgets/journal_mark.dart';
import 'login_screen.dart';
import 'main_shell.dart';

/// Kurva ease-out kuat untuk elemen yang masuk, dan ease-in-out kuat untuk
/// bentuk yang berubah di tempat.
const Curve _easeOut = Cubic(0.23, 1, 0.32, 1);
const Curve _easeInOut = Cubic(0.77, 0, 0.175, 1);

/// Splash screen dengan animasi EXPLICIT (Materi P12).
///
/// Pola wajib: SingleTickerProviderStateMixin, controller + Tween dibuat di
/// initState lalu forward(), dan controller dibuang di dispose().
/// Satu AnimationController menggerakkan semua bagian lewat Interval,
/// jadi urutannya selalu sinkron:
/// 1. tetes tinta jatuh,
/// 2. tetes melebar menjadi kotak ikon,
/// 3. halaman jurnal muncul,
/// 4. cap "hadir" ditekan ke halaman (sedikit memantul),
/// 5. nama aplikasi muncul huruf demi huruf.
class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key, required this.onFinished});

  /// Dipanggil sekali saat animasi selesai.
  final VoidCallback onFinished;

  static const Duration duration = Duration(milliseconds: 1400);
  static const String title = 'Jurnal Absensi';

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  late final Animation<double> _drop;
  late final Animation<double> _morph;
  late final Animation<double> _page;
  late final Animation<double> _stampPress;
  late final Animation<double> _stampInk;
  late final Animation<double> _subtitle;

  bool _started = false;
  bool _finished = false;

  /// Memanggil onFinished tepat sekali, setelah frame selesai digambar,
  /// supaya SplashGate tidak memanggil setState di tengah proses build.
  void _finish() {
    if (_finished) return;
    _finished = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) widget.onFinished();
    });
  }

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(vsync: this, duration: SplashScreen.duration)
      ..addStatusListener((status) {
        if (status == AnimationStatus.completed) _finish();
      });

    Animation<double> part(double begin, double end, Curve curve) => CurvedAnimation(
          parent: _controller,
          curve: Interval(begin, end, curve: curve),
        );

    _drop = part(0.00, 0.22, _easeOut);
    _morph = part(0.15, 0.42, _easeInOut);
    _page = part(0.36, 0.58, _easeOut);
    // easeOutBack: cap sedikit melewati ukurannya lalu kembali, seperti stempel ditekan.
    _stampPress = Tween<double>(begin: 1.4, end: 1.0)
        .animate(part(0.52, 0.74, Curves.easeOutBack));
    _stampInk = part(0.52, 0.60, _easeOut);
    _subtitle = part(0.82, 1.00, _easeOut);

    _controller.forward();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    // Jika pengguna mematikan animasi di pengaturan HP, lompat ke hasil akhir.
    // MediaQuery baru bisa dibaca di sini, bukan di initState.
    if (MediaQuery.of(context).disableAnimations) {
      _controller.value = 1; // status completed -> _finish()
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.scaffoldBackground,
      body: Center(
        child: AnimatedBuilder(
          animation: _controller,
          builder: (context, _) {
            return Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Opacity(
                  opacity: _drop.value,
                  child: Transform.translate(
                    offset: Offset(0, (1 - _drop.value) * -48),
                    child: JournalMark(
                      key: const Key('splashMark'),
                      size: 120,
                      // tetes kecil (0.3) melebar menjadi kotak ikon (1.0)
                      tileScale: 0.27 + 0.03 * _drop.value + 0.70 * _morph.value,
                      tileRound: 1 - _morph.value,
                      page: _page.value,
                      stamp: _stampPress.value,
                      stampOpacity: _stampInk.value,
                    ),
                  ),
                ),
                const SizedBox(height: 28),
                _Wordmark(controller: _controller),
                const SizedBox(height: 8),
                Opacity(
                  opacity: _subtitle.value,
                  child: Text(
                    'Catatan kehadiran kelas',
                    style: TextStyle(
                      fontSize: 13,
                      letterSpacing: 0.4,
                      color: Colors.grey.shade600,
                    ),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

/// Nama aplikasi muncul huruf demi huruf (jeda 28 ms per huruf). Huruf
/// terakhir selesai tepat saat controller mencapai 1.0.
class _Wordmark extends StatelessWidget {
  const _Wordmark({required this.controller});

  final AnimationController controller;

  @override
  Widget build(BuildContext context) {
    const text = SplashScreen.title;
    const start = 0.60;
    const span = 0.14;
    final step = (1 - span - start) / (text.length - 1);

    return Semantics(
      key: const Key('splashWordmark'),
      label: text,
      excludeSemantics: true,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (var i = 0; i < text.length; i++)
            Builder(builder: (context) {
              final begin = start + i * step;
              final t = _easeOut.transform(
                ((controller.value - begin) / span).clamp(0.0, 1.0),
              );
              return Opacity(
                opacity: t,
                child: Transform.translate(
                  offset: Offset(0, (1 - t) * 6),
                  child: Text(
                    text[i],
                    style: const TextStyle(
                      fontSize: 26,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 0.2,
                      color: Color(0xFF1E293B),
                    ),
                  ),
                ),
              );
            }),
        ],
      ),
    );
  }
}

/// Pintu masuk aplikasi: splash tampil sampai animasinya selesai DAN status
/// login dari Firebase sudah diketahui. Dengan begitu pengguna yang sudah login
/// tidak lagi melihat layar Login berkedip sebelum masuk ke Home.
class SplashGate extends StatefulWidget {
  const SplashGate({super.key, this.authTimeout = const Duration(seconds: 4)});

  /// Batas tunggu status login (misalnya jaringan sangat lambat).
  final Duration authTimeout;

  @override
  State<SplashGate> createState() => _SplashGateState();
}

class _SplashGateState extends State<SplashGate> {
  bool _animationDone = false;
  bool _timedOut = false;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer(widget.authTimeout, () {
      if (mounted) setState(() => _timedOut = true);
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<AuthProvider>(
      builder: (context, auth, _) {
        final ready = _animationDone && (auth.isReady || _timedOut);
        if (!ready) {
          return SplashScreen(
            key: const ValueKey('splash'),
            onFinished: () => setState(() => _animationDone = true),
          );
        } else if (auth.isAuthenticated) {
          return const MainShell(key: ValueKey('home'));
        } else {
          return const LoginScreen(key: ValueKey('login'));
        }
      },
    );
  }
}
