// Widget test splash screen (animasi explicit, Materi P12).
// Animasi diuji dengan pump(Duration), bukan pumpAndSettle (catatan Materi P12).
import 'package:absensi/providers/auth_provider.dart';
import 'package:absensi/screens/login_screen.dart';
import 'package:absensi/screens/splash_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

void main() {
  testWidgets('animasi berjalan selama 1,4 detik lalu memanggil onFinished', (tester) async {
    var selesai = 0;
    await tester.pumpWidget(
      MaterialApp(home: SplashScreen(onFinished: () => selesai++)),
    );

    await tester.pump(const Duration(milliseconds: 700));
    expect(tester.hasRunningAnimations, isTrue);
    expect(selesai, 0);

    await tester.pump(const Duration(milliseconds: 800));
    expect(selesai, 1);
    expect(tester.hasRunningAnimations, isFalse);
    expect(find.bySemanticsLabel('Jurnal Absensi'), findsOneWidget);
    expect(find.byKey(const Key('splashMark')), findsOneWidget);

    // Semua huruf nama aplikasi harus terlihat penuh di akhir animasi.
    final huruf = tester.widgetList<Opacity>(find.descendant(
      of: find.byKey(const Key('splashWordmark')),
      matching: find.byType(Opacity),
    ));
    expect(huruf, hasLength(SplashScreen.title.length));
    expect(huruf.every((o) => o.opacity == 1), isTrue);
  });

  testWidgets('animasi dimatikan di pengaturan HP: splash langsung selesai', (tester) async {
    var selesai = 0;
    await tester.pumpWidget(
      MediaQuery(
        data: const MediaQueryData(disableAnimations: true),
        child: MaterialApp(home: SplashScreen(onFinished: () => selesai++)),
      ),
    );
    await tester.pump();

    expect(selesai, 1);
    expect(tester.hasRunningAnimations, isFalse);
  });

  testWidgets('SplashGate menunggu status login sebelum pindah ke Login', (tester) async {
    final auth = AuthProvider();
    await tester.pumpWidget(
      ChangeNotifierProvider.value(
        value: auth,
        child: const MaterialApp(home: SplashGate()),
      ),
    );

    // Animasi selesai, tapi Firebase belum mengirim status: splash tetap tampil.
    await tester.pump(SplashScreen.duration + const Duration(milliseconds: 100));
    expect(find.byType(SplashScreen), findsOneWidget);
    expect(find.byType(LoginScreen), findsNothing);

    // Status pertama datang (belum login): pindah ke Login dengan fade singkat.
    auth.setUser(null);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.byType(LoginScreen), findsOneWidget);
    expect(find.byType(SplashScreen), findsNothing);

    // Timer cadangan 4 detik harus sudah aman dibuang.
    await tester.pump(const Duration(seconds: 5));
  });

  testWidgets('SplashGate tetap lanjut jika status login tidak kunjung datang', (tester) async {
    await tester.pumpWidget(
      ChangeNotifierProvider(
        create: (_) => AuthProvider(),
        child: const MaterialApp(
          home: SplashGate(authTimeout: Duration(seconds: 2)),
        ),
      ),
    );

    await tester.pump(const Duration(seconds: 2));
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.byType(LoginScreen), findsOneWidget);
  });
}
