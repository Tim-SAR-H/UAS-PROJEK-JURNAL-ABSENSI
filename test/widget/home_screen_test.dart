// Widget test Home: sesi pertemuan, 4 kartu statistik, filter, dan data kosong.
// Firestore diganti service palsu lewat constructor (Materi P09).
import 'dart:async';

import 'package:absensi/models/journal_model.dart';
import 'package:absensi/providers/journal_provider.dart';
import 'package:absensi/screens/home_screen.dart';
import 'package:absensi/services/firestore_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

class _FakeFirestore implements FirestoreService {
  final controller = StreamController<List<JournalModel>>.broadcast();

  @override
  Stream<List<JournalModel>> streamJournals() => controller.stream;

  @override
  Future<List<JournalModel>> getJournalsOnce() async => [];

  @override
  Future<void> addJournal({
    required String nim,
    required String status,
    required String note,
    String session = JournalModel.defaultSession,
  }) async {}

  @override
  Future<void> updateJournal({
    required String id,
    required String nim,
    required String status,
    required String note,
    String? session,
  }) async {}

  @override
  Future<void> deleteJournal(String id) async {}
}

void main() {
  late _FakeFirestore service;

  Future<void> tampilkanHome(
    WidgetTester tester,
    List<JournalModel> data,
  ) async {
    tester.view.physicalSize = const Size(1080, 4800);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    service = _FakeFirestore();
    await tester.pumpWidget(
      ChangeNotifierProvider(
        create: (_) => JournalProvider(service: service),
        child: const MaterialApp(home: HomeScreen()),
      ),
    );
    await tester.pump();
    service.controller.add(data);
    await tester.pump();
  }

  testWidgets('menampilkan sesi pertemuan, statistik 4 status, dan daftar hadir', (
    tester,
  ) async {
    final now = DateTime.now();
    await tampilkanHome(tester, [
      JournalModel(
        id: '1',
        nim: '2411500011 - Budi Santoso',
        status: 'Hadir',
        note: 'tepat waktu',
        session: 'Pertemuan 1 • 02 Des',
        createdAt: now,
      ),
      JournalModel(
        id: '2',
        nim: '2411500014 - Siti Rahmawati',
        status: 'Izin',
        note: 'keperluan keluarga',
        session: 'Pertemuan 1 • 02 Des',
        createdAt: now,
      ),
      JournalModel(
        id: '3',
        nim: '2411500005 - Dimas Pratama',
        status: 'Sakit',
        note: 'surat dokter',
        session: 'Pertemuan 1 • 02 Des',
        createdAt: now,
      ),
    ]);

    expect(find.text('Absensi Kelas'), findsOneWidget);
    expect(find.text('Pertemuan 1 • 02 Des'), findsOneWidget);
    expect(find.text('3 catatan'), findsOneWidget);
    expect(find.text('2411500011 - Budi Santoso'), findsOneWidget);
    expect(find.text('Catat Absensi'), findsOneWidget);
  });

  testWidgets('filter status tanpa hasil menawarkan "Tampilkan semua"', (
    tester,
  ) async {
    await tampilkanHome(tester, [
      JournalModel(
        id: '1',
        nim: '2411500011',
        status: 'Hadir',
        note: 'hadir',
        createdAt: DateTime.now(),
      ),
    ]);

    await tester.tap(find.byKey(const Key('stat_Alpa')));
    await tester.pump();
    expect(find.text('Tidak ada jurnal yang cocok.'), findsOneWidget);

    await tester.tap(find.text('Tampilkan semua'));
    await tester.pump();
    expect(find.text('2411500011'), findsOneWidget);
  });

  testWidgets('data kosong menampilkan halaman jurnal tanpa cap', (
    tester,
  ) async {
    await tampilkanHome(tester, []);
    expect(find.text('Halaman jurnal masih kosong'), findsOneWidget);
  });

  testWidgets('dialog tambah sesi bekerja saat Batal maupun Tambah Sesi tanpa error', (
    tester,
  ) async {
    await tampilkanHome(tester, [
      JournalModel(
        id: '1',
        nim: '2411500011',
        status: 'Hadir',
        note: 'hadir',
        createdAt: DateTime.now(),
      ),
    ]);

    // Buka dialog lalu tekan Batal
    await tester.tap(find.byKey(const Key('addSessionButton')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Batal'));
    await tester.pumpAndSettle();
    expect(find.text('Buat Sesi Pertemuan'), findsNothing);

    // Buka dialog lalu tambah sesi baru
    await tester.tap(find.byKey(const Key('addSessionButton')));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const Key('sessionNameField')),
      'Pertemuan 2 • 09 Des',
    );
    await tester.tap(find.byKey(const Key('confirmAddSessionButton')));
    await tester.pumpAndSettle();
    expect(find.text('Pertemuan 2 • 09 Des'), findsOneWidget);
  });
}
