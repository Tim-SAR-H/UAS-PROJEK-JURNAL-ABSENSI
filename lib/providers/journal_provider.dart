import 'dart:async';
import 'package:flutter/material.dart';
import '../models/journal_model.dart';
import '../services/firestore_service.dart';
import 'view_state.dart';

class JournalProvider extends ChangeNotifier {
  /// FirestoreService bisa diganti versi palsu saat unit test (pola Materi P09).
  JournalProvider({FirestoreService? service})
      : _service = service ?? FirestoreService();

  final FirestoreService _service;
  StreamSubscription<List<JournalModel>>? _subscription;

  ViewState _state = ViewState.initial;
  List<JournalModel> _journals = [];
  String _errorMessage = '';

  // Filter & pengelompokan sesi pertemuan di sisi client (tanpa index Firestore)
  String _searchQuery = '';
  String _statusFilter = 'Semua';
  String _selectedSession = JournalModel.defaultSession;
  final List<String> _customSessions = [];

  ViewState get state => _state;
  List<JournalModel> get journals => _journals;
  String get errorMessage => _errorMessage;
  String get searchQuery => _searchQuery;
  String get statusFilter => _statusFilter;
  String get selectedSession => _selectedSession;

  /// Daftar unik sesi pertemuan dari data Firestore + sesi baru yang dibuat user.
  List<String> get sessions {
    final result = <String>[];
    for (final item in _journals) {
      if (!result.contains(item.session)) {
        result.add(item.session);
      }
    }
    for (final custom in _customSessions) {
      if (!result.contains(custom)) {
        result.add(custom);
      }
    }
    if (result.isEmpty) {
      result.add(JournalModel.defaultSession);
    }
    return result;
  }

  /// Catatan absensi pada sesi pertemuan yang sedang dipilih.
  List<JournalModel> get sessionJournals {
    return _journals.where((item) => item.session == _selectedSession).toList();
  }

  /// Filter data di memori klien berdasarkan sesi aktif, status, dan pencarian.
  List<JournalModel> get filteredJournals {
    final q = _searchQuery.toLowerCase();
    return sessionJournals.where((item) {
      final matchesQuery = q.isEmpty ||
          item.nim.toLowerCase().contains(q) ||
          item.note.toLowerCase().contains(q);
      final matchesStatus = _statusFilter == 'Semua' ||
          item.status.toUpperCase() == _statusFilter.toUpperCase();
      return matchesQuery && matchesStatus;
    }).toList();
  }

  // Statistik kehadiran pada sesi aktif
  int get totalCount => sessionJournals.length;
  int get hadirCount =>
      sessionJournals.where((j) => j.status.toUpperCase() == 'HADIR').length;
  int get izinCount =>
      sessionJournals.where((j) => j.status.toUpperCase() == 'IZIN').length;
  int get sakitCount =>
      sessionJournals.where((j) => j.status.toUpperCase() == 'SAKIT').length;
  int get alpaCount => sessionJournals
      .where((j) =>
          j.status.toUpperCase() == 'ALPA' ||
          j.status.toUpperCase() == 'ALPHA')
      .length;

  void setSearchQuery(String query) {
    _searchQuery = query;
    notifyListeners();
  }

  void setStatusFilter(String filter) {
    _statusFilter = filter;
    notifyListeners();
  }

  void setSelectedSession(String session) {
    _selectedSession = session;
    notifyListeners();
  }

  /// Menambahkan sesi pertemuan baru di sisi client dan langsung memilihnya.
  void addSession(String name) {
    final trimmed = name.trim();
    if (trimmed.isEmpty) return;
    if (!_customSessions.contains(trimmed) &&
        !_journals.any((j) => j.session == trimmed)) {
      _customSessions.add(trimmed);
    }
    _selectedSession = trimmed;
    notifyListeners();
  }

  /// Menghapus sesi pertemuan beserta catatan di dalamnya (jika ada).
  Future<void> deleteSession(String session) async {
    _customSessions.remove(session);
    final targets = _journals.where((j) => j.session == session).toList();
    for (final item in targets) {
      await _service.deleteJournal(item.id);
    }
    _journals.removeWhere((j) => j.session == session);
    if (_journals.isEmpty && _state == ViewState.loaded) {
      _state = ViewState.empty;
    }
    _syncSelectedSession();
    notifyListeners();
  }

  void _syncSelectedSession() {
    final available = sessions;
    if (!available.contains(_selectedSession)) {
      _selectedSession = available.first;
    }
  }

  /// Memulai langganan Stream Firestore Realtime (Spesifikasi Async P01 & P05).
  void startListening() {
    if (_subscription != null && _state != ViewState.error) return;
    _state = ViewState.loading;
    _errorMessage = '';
    notifyListeners();

    _subscription?.cancel();
    _subscription = _service.streamJournals().listen(
      (data) {
        final sortedData = List<JournalModel>.from(data)
          ..sort((a, b) => b.createdAt.compareTo(a.createdAt));

        _journals = sortedData;
        _syncSelectedSession();
        _state = sortedData.isEmpty ? ViewState.empty : ViewState.loaded;
        notifyListeners();
      },
      onError: (e) {
        _errorMessage = e.toString();
        _state = ViewState.error;
        notifyListeners();
      },
    );
  }

  /// Menghentikan Stream dan mengosongkan data saat logout.
  void stopListening() {
    _subscription?.cancel();
    _subscription = null;
    _journals = [];
    _customSessions.clear();
    _selectedSession = JournalModel.defaultSession;
    _searchQuery = '';
    _statusFilter = 'Semua';
    _errorMessage = '';
    _state = ViewState.initial;
    notifyListeners();
  }

  /// Single fetch menggunakan Future get() (Spesifikasi Async P01 & P05).
  Future<void> refreshOnce() async {
    try {
      final data = await _service.getJournalsOnce();
      final sortedData = List<JournalModel>.from(data)
        ..sort((a, b) => b.createdAt.compareTo(a.createdAt));

      _journals = sortedData;
      _syncSelectedSession();
      _state = sortedData.isEmpty ? ViewState.empty : ViewState.loaded;
    } catch (e) {
      _errorMessage = e.toString();
      _state = ViewState.error;
    }
    notifyListeners();
  }

  /// Cek apakah mahasiswa sudah tercatat pada sesi tertentu (aturan anti-duplikat per sesi).
  bool isAlreadyRecorded(String nim, {String? session, String? excludeId}) {
    final targetSession = session ?? _selectedSession;
    final target = nim.trim().toLowerCase();
    if (target.isEmpty) return false;
    return _journals.any((item) {
      if (excludeId != null && item.id == excludeId) return false;
      if (item.session != targetSession) return false;
      return item.nim.trim().toLowerCase() == target;
    });
  }

  /// Tambah data absensi baru ke sesi aktif (Create)
  Future<void> addJournal({
    required String nim,
    required String status,
    required String note,
    String? session,
  }) async {
    final targetSession = session ?? _selectedSession;
    if (isAlreadyRecorded(nim, session: targetSession)) {
      throw StateError(
        'Mahasiswa "${nim.trim()}" sudah tercatat absen pada $targetSession.',
      );
    }
    await _service.addJournal(
      nim: nim,
      status: status,
      note: note,
      session: targetSession,
    );
  }

  /// Ubah data absensi (Update)
  Future<void> updateJournal({
    required String id,
    required String nim,
    required String status,
    required String note,
    String? session,
  }) async {
    final current = _journals.where((j) => j.id == id).firstOrNull;
    final targetSession = session ?? current?.session ?? _selectedSession;
    if (isAlreadyRecorded(nim, session: targetSession, excludeId: id)) {
      throw StateError(
        'Mahasiswa "${nim.trim()}" sudah tercatat absen pada $targetSession.',
      );
    }
    await _service.updateJournal(
      id: id,
      nim: nim,
      status: status,
      note: note,
      session: session,
    );
  }

  /// Hapus data absensi (Delete)
  Future<void> deleteJournal(String id) async {
    await _service.deleteJournal(id);
  }

  @override
  void dispose() {
    _subscription?.cancel();
    super.dispose();
  }
}
