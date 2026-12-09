import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/journal_model.dart';

class FirestoreService {
  /// Instance Firestore bisa disuntikkan dari luar (untuk test).
  /// Jika kosong, baru memakai FirebaseFirestore.instance saat pertama dipakai.
  FirestoreService({this._firestore});

  final FirebaseFirestore? _firestore;

  // Collection 'journals' sesuai spesifikasi tugas UTS & UAS PMP (Tema 6: Jurnal Absensi)
  CollectionReference<Map<String, dynamic>> get _journals =>
      (_firestore ?? FirebaseFirestore.instance).collection('journals');

  /// Stream realtime menggunakan snapshots() (Spesifikasi Async P01 & P05).
  /// Dilarang menggunakan orderBy() di sisi Firestore untuk mencegah error Composite Index.
  /// Pengurutan & pengelompokan sesi dilakukan di sisi client (Dart Provider).
  Stream<List<JournalModel>> streamJournals() {
    return _journals.snapshots().map(
      (snapshot) => snapshot.docs
          .map((doc) => JournalModel.fromMap(doc.id, doc.data()))
          .toList(),
    );
  }

  /// Single fetch menggunakan Future get() (Spesifikasi Async P01 & P05)
  Future<List<JournalModel>> getJournalsOnce() async {
    final snapshot = await _journals.get();
    return snapshot.docs
        .map((doc) => JournalModel.fromMap(doc.id, doc.data()))
        .toList();
  }

  /// Operasi Create / Add (1 collection 'journals' + field opsional 'session')
  Future<void> addJournal({
    required String nim,
    required String status,
    required String note,
    String session = JournalModel.defaultSession,
  }) {
    return _journals.add({
      'nim': nim.trim(),
      'status': status.trim(),
      'note': note.trim(),
      'session': session.trim().isEmpty ? JournalModel.defaultSession : session.trim(),
      'createdAt': Timestamp.now(),
    });
  }

  /// Operasi Update
  Future<void> updateJournal({
    required String id,
    required String nim,
    required String status,
    required String note,
    String? session,
  }) {
    return _journals.doc(id).update({
      'nim': nim.trim(),
      'status': status.trim(),
      'note': note.trim(),
      if (session != null && session.trim().isNotEmpty) 'session': session.trim(),
    });
  }

  /// Operasi Delete
  Future<void> deleteJournal(String id) {
    return _journals.doc(id).delete();
  }
}
