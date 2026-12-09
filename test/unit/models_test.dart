// Unit test model (Materi P09).
import 'package:absensi/models/journal_model.dart';
import 'package:absensi/models/user_model.dart';
import 'package:absensi/theme/app_theme.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('UserModel', () {
    test('fromJson membaca field Reqres dan membentuk nama lengkap', () {
      final user = UserModel.fromJson({
        'id': 7,
        'email': 'michael.lawson@reqres.in',
        'first_name': 'Michael',
        'last_name': 'Lawson',
        'avatar': 'https://reqres.in/img/faces/7-image.jpg',
      });

      expect(user.id, 7);
      expect(user.fullName, 'Michael Lawson');
      expect(user.simulatedNim, '20115007');
    });

    test('fromJson tahan terhadap id berupa teks dan field kosong', () {
      final user = UserModel.fromJson({'id': '12'});

      expect(user.id, 12);
      expect(user.email, isEmpty);
      expect(user.simulatedNim, '20115012');
    });
  });

  group('JournalModel', () {
    test('fromMap membaca Timestamp Firestore', () {
      final waktu = DateTime(2026, 12, 9, 8, 5);
      final journal = JournalModel.fromMap('doc-1', {
        'nim': '2411500014',
        'status': 'Izin',
        'note': 'Lomba',
        'createdAt': Timestamp.fromDate(waktu),
      });

      expect(journal.id, 'doc-1');
      expect(journal.createdAt, waktu);
      expect(journal.formattedDate, '9 Des 2026, 08:05');
    });

    test('fromMap memakai nilai cadangan untuk data lama yang tidak lengkap', () {
      final sebelum = DateTime.now();
      final journal = JournalModel.fromMap('doc-2', {});

      expect(journal.nim, isEmpty);
      expect(journal.status, 'Hadir');
      expect(journal.createdAt.isBefore(sebelum), isFalse);
    });

    test('warna badge mengikuti status tanpa peduli huruf besar/kecil', () {
      final journal = JournalModel.fromMap('doc-3', {'status': 'sakit'});

      expect(journal.badgeTextColor, AppTheme.sakitText);
      expect(journal.badgeBgColor, AppTheme.sakitBg);
    });
  });
}
