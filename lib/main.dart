import 'package:firebase_auth/firebase_auth.dart' hide AuthProvider;
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'firebase_options.dart';
import 'providers/auth_provider.dart';
import 'providers/api_provider.dart';
import 'providers/journal_provider.dart';
import 'services/native_service.dart';
import 'screens/splash_screen.dart';
import 'theme/app_theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Inisialisasi Firebase dengan options platform
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);

  // Penanganan emulator debug (Sesuai Materi P04). setSettings hanya ada di
  // Android dan iOS; di Windows/web pemanggilan ini membuat aplikasi gagal dibuka.
  final isMobile = !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.android ||
          defaultTargetPlatform == TargetPlatform.iOS);
  if (kDebugMode && isMobile) {
    await FirebaseAuth.instance.setSettings(
      appVerificationDisabledForTesting: true,
    );
  }

  final authProvider = AuthProvider()..startListening();

  runApp(
    MultiProvider(
      providers: [
        // 1. AuthProvider (P04)
        ChangeNotifierProvider.value(value: authProvider),
        // 2. JournalProvider - Firestore Domain Provider (P05 & P06)
        ChangeNotifierProvider(create: (_) => JournalProvider()),
        // 3. ApiProvider - Dio REST API Provider (P02 & P03)
        ChangeNotifierProvider(create: (_) => ApiProvider()),
        // Jembatan Platform Channel ke Kotlin (P10), bisa diganti versi palsu saat test
        Provider<NativeService>(create: (_) => NativeService()),
      ],
      child: const MyApp(),
    ),
  );
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Jurnal Absensi Mahasiswa',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      // Splash (animasi explicit P12) lalu navigasi reaktif berbasis status
      // autentikasi (Auth Gating P04). Logikanya ada di SplashGate.
      home: const SplashGate(),
    );
  }
}
