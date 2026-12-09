import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import '../theme/app_theme.dart';

class JournalModel {
  static const String defaultSession = 'Pertemuan 1';

  final String id;
  final String nim;
  final String status;
  final String note;
  final String session;
  final DateTime createdAt;

  JournalModel({
    required this.id,
    required this.nim,
    required this.status,
    required this.note,
    required this.createdAt,
    this.session = defaultSession,
  });

  /// Parsing dari dokumen Firestore (P05 & P06).
  factory JournalModel.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>? ?? {};
    return JournalModel.fromMap(doc.id, data);
  }

  /// Parsing defensif dari Map biasa, sehingga bisa diuji tanpa Firestore.
  /// `createdAt` boleh berupa Timestamp, DateTime, atau kosong (data lama).
  /// `session` otomatis jatuh ke 'Pertemuan 1' untuk data lama yang belum punya field sesi.
  factory JournalModel.fromMap(String id, Map<String, dynamic> data) {
    final rawTimestamp = data['createdAt'];

    DateTime createdAt;
    if (rawTimestamp is Timestamp) {
      createdAt = rawTimestamp.toDate();
    } else if (rawTimestamp is DateTime) {
      createdAt = rawTimestamp;
    } else {
      createdAt = DateTime.now();
    }

    final rawSession = data['session']?.toString().trim();
    final session =
        (rawSession == null || rawSession.isEmpty) ? defaultSession : rawSession;

    return JournalModel(
      id: id,
      nim: data['nim']?.toString() ?? '',
      status: data['status']?.toString() ?? 'Hadir',
      note: data['note']?.toString() ?? '',
      session: session,
      createdAt: createdAt,
    );
  }

  /// Format tanggal seragam: '2 Nov 2026, 10:30'
  String get formattedDate {
    const months = [
      'Jan', 'Feb', 'Mar', 'Apr', 'Mei', 'Jun',
      'Jul', 'Agu', 'Sep', 'Okt', 'Nov', 'Des',
    ];
    final day = createdAt.day;
    final month = months[createdAt.month - 1];
    final year = createdAt.year;
    final hour = createdAt.hour.toString().padLeft(2, '0');
    final minute = createdAt.minute.toString().padLeft(2, '0');
    return '$day $month $year, $hour:$minute';
  }

  /// Format jam singkat untuk kartu daftar kehadiran: '08:02 WIB'
  String get formattedTimeWib {
    final hour = createdAt.hour.toString().padLeft(2, '0');
    final minute = createdAt.minute.toString().padLeft(2, '0');
    return '$hour:$minute WIB';
  }

  /// Warna badge status sesuai tema
  Color get badgeBgColor => AppTheme.statusBackground(status);
  Color get badgeTextColor => AppTheme.statusColor(status);
}
