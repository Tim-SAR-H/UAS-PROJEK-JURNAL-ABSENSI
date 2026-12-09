// Unit test provider (Materi P09): service palsu disuntikkan
// lewat constructor, jadi test berjalan tanpa Firebase dan tanpa internet.
import 'dart:async';

import 'package:absensi/models/journal_model.dart';
import 'package:absensi/models/user_model.dart';
import 'package:absensi/providers/api_provider.dart';
import 'package:absensi/providers/auth_provider.dart';
import 'package:absensi/providers/journal_provider.dart';
import 'package:absensi/providers/view_state.dart';
import 'package:absensi/services/api_service.dart';
import 'package:absensi/services/firestore_service.dart';
import 'package:flutter_test/flutter_test.dart';

class FakeFirestoreService implements FirestoreService {
  final controller = StreamController<List<JournalModel>>.broadcast();
  List<JournalModel> onceResult = [];

  @override
  Stream<List<JournalModel>> streamJournals() => controller.stream;

  @override
  Future<List<JournalModel>> getJournalsOnce() async => onceResult;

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

class FakeApiService implements ApiService {
  FakeApiService({this.users = const [], this.error});

  final List<UserModel> users;
  final Exception? error;

  @override
  Future<List<UserModel>> fetchUsers({String? token}) async {
    if (error != null) throw error!;
    return users;
  }
}

JournalModel jurnal(String id, String nim, String status, int hari) => JournalModel(
      id: id,
      nim: nim,
      status: status,
      note: 'catatan $id',
      createdAt: DateTime(2026, 12, hari),
    );

void main() {
  group('JournalProvider', () {
    late FakeFirestoreService service;
    late JournalProvider provider;

    setUp(() {
      service = FakeFirestoreService();
      provider = JournalProvider(service: service);
    });

    tearDown(() => provider.dispose());

    test('Stream: loading lalu loaded dengan urutan terbaru di atas', () async {
      provider.startListening();
      expect(provider.state, ViewState.loading);

      service.controller.add([
        jurnal('a', '20115001', 'Hadir', 1),
        jurnal('b', '20115002', 'Sakit', 3),
      ]);
      await Future<void>.delayed(Duration.zero);

      expect(provider.state, ViewState.loaded);
      expect(provider.journals.first.id, 'b');
    });

    test('filter status, pencarian, dan statistik dihitung di memori', () async {
      provider.startListening();
      service.controller.add([
        jurnal('a', '20115001', 'Hadir', 1),
        jurnal('b', '20115002', 'Hadir', 2),
        jurnal('c', '20115003', 'Alpa', 3),
      ]);
      await Future<void>.delayed(Duration.zero);

      expect(provider.hadirCount, 2);
      expect(provider.alpaCount, 1);

      provider.setStatusFilter('Hadir');
      expect(provider.filteredJournals.length, 2);

      provider.setSearchQuery('20115002');
      expect(provider.filteredJournals.single.id, 'b');
    });

    test('Stream error menjadi ViewState.error, data kosong menjadi empty', () async {
      provider.startListening();
      service.controller.add([]);
      await Future<void>.delayed(Duration.zero);
      expect(provider.state, ViewState.empty);

      service.controller.addError(Exception('permission-denied'));
      await Future<void>.delayed(Duration.zero);
      expect(provider.state, ViewState.error);
      expect(provider.errorMessage, contains('permission-denied'));
    });

    test('stopListening (logout) mengosongkan data dan filter', () async {
      provider.startListening();
      service.controller.add([jurnal('a', '20115001', 'Hadir', 1)]);
      await Future<void>.delayed(Duration.zero);
      provider.setStatusFilter('Hadir');

      provider.stopListening();

      expect(provider.journals, isEmpty);
      expect(provider.statusFilter, 'Semua');
      expect(provider.state, ViewState.initial);
    });

    test('refreshOnce memakai Future get()', () async {
      service.onceResult = [jurnal('x', '20115009', 'Izin', 5)];
      await provider.refreshOnce();

      expect(provider.state, ViewState.loaded);
      expect(provider.izinCount, 1);
    });

    test('anti-duplikat: mahasiswa yang sama ditolak di sesi sama, boleh di sesi lain', () async {
      provider.startListening();
      service.controller.add([
        JournalModel(
          id: '1',
          nim: '2411500011 - Budi',
          status: 'Hadir',
          note: 'hadir',
          session: 'Pertemuan 1',
          createdAt: DateTime(2026, 12, 1),
        ),
      ]);
      await Future<void>.delayed(Duration.zero);

      expect(
        () => provider.addJournal(
          nim: '2411500011 - budi',
          status: 'Hadir',
          note: 'dobel',
          session: 'Pertemuan 1',
        ),
        throwsStateError,
      );

      await provider.addJournal(
        nim: '2411500011 - Budi',
        status: 'Hadir',
        note: 'hadir lagi',
        session: 'Pertemuan 2',
      );
    });
  });

  group('ApiProvider', () {
    test('data API masuk ke state loaded', () async {
      final provider = ApiProvider(
        apiService: FakeApiService(users: [
          UserModel(id: 1, email: 'a@b.c', firstName: 'George', lastName: 'Bluth', avatar: ''),
        ]),
      );

      await provider.loadUsers();

      expect(provider.state, ViewState.loaded);
      expect(provider.users.single.fullName, 'George Bluth');
    });

    test('error API menjadi pesan tanpa awalan "Exception:"', () async {
      final provider = ApiProvider(
        apiService: FakeApiService(error: Exception('Timeout: Server tidak merespons.')),
      );

      await provider.loadUsers();

      expect(provider.state, ViewState.error);
      expect(provider.errorMessage, 'Timeout: Server tidak merespons.');
    });
  });

  group('AuthProvider', () {
    test('kode error Firebase diterjemahkan ke bahasa Indonesia', () {
      expect(AuthProvider.pesanError('invalid-credential'),
          'Email atau password yang Anda masukkan salah.');
      expect(AuthProvider.pesanError('email-already-in-use'), contains('sudah terdaftar'));
      expect(AuthProvider.pesanError('kode-aneh'), contains('kode-aneh'));
    });
  });
}
