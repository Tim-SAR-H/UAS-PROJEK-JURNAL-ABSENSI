// Widget test layar Login (Materi P09).
// AuthProvider dibuat tanpa Firebase karena FirebaseAuth baru diambil saat login.
import 'package:absensi/providers/auth_provider.dart';
import 'package:absensi/screens/login_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

Widget buatApp() {
  return ChangeNotifierProvider(
    create: (_) => AuthProvider(),
    child: const MaterialApp(home: LoginScreen()),
  );
}

void main() {
  testWidgets('form Login tampil lengkap', (tester) async {
    await tester.pumpWidget(buatApp());

    expect(find.text('Jurnal Absensi'), findsOneWidget);
    expect(find.byKey(const Key('emailField')), findsOneWidget);
    expect(find.byKey(const Key('passwordField')), findsOneWidget);
    expect(find.byKey(const Key('submitButton')), findsOneWidget);
  });

  testWidgets('tombol masuk dengan form kosong memunculkan validasi', (tester) async {
    await tester.pumpWidget(buatApp());

    await tester.tap(find.byKey(const Key('submitButton')));
    await tester.pump();

    expect(find.text('Email wajib diisi'), findsOneWidget);
    expect(find.text('Kata sandi wajib diisi'), findsOneWidget);
  });

  testWidgets('email salah format dan sandi pendek ditolak', (tester) async {
    await tester.pumpWidget(buatApp());

    await tester.enterText(find.byKey(const Key('emailField')), 'hafizh');
    await tester.enterText(find.byKey(const Key('passwordField')), '123');
    await tester.tap(find.byKey(const Key('submitButton')));
    await tester.pump();

    expect(find.text('Format email tidak valid'), findsOneWidget);
    expect(find.text('Kata sandi minimal 6 karakter'), findsOneWidget);
  });

  testWidgets('tombol toggle berpindah ke mode daftar', (tester) async {
    await tester.pumpWidget(buatApp());

    await tester.tap(find.byType(TextButton).last);
    await tester.pump();

    expect(find.text('Pendaftaran Akun'), findsOneWidget);
  });
}
