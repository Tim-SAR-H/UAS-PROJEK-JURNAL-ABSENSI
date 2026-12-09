import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/journal_model.dart';
import '../models/user_model.dart';
import '../providers/journal_provider.dart';
import '../theme/app_theme.dart';
import '../widgets/journal_form_dialog.dart';
import '../widgets/save_feedback.dart';

class UserDetailScreen extends StatelessWidget {
  final UserModel user;

  const UserDetailScreen({super.key, required this.user});

  Future<void> _showAddJournalDialog(BuildContext context) async {
    final provider = context.read<JournalProvider>();
    final messenger = ScaffoldMessenger.of(context);

    final result = await showModalBottomSheet<JournalFormResult>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => JournalFormDialog(
        fixedNim: '${user.simulatedNim} - ${user.fullName}',
        studentName: user.firstName,
        sessionName: provider.selectedSession,
      ),
    );
    if (result == null || !context.mounted) return;

    try {
      await provider.addJournal(
        nim: result.nim,
        status: result.status,
        note: result.note,
        session: provider.selectedSession,
      );
      if (!context.mounted) return;
      await showSavedFeedback(
        context,
        'Absensi ${user.fullName} tercatat: ${result.status}',
      );
    } catch (e) {
      final msg = e.toString().replaceFirst('Bad state: ', '');
      messenger.showSnackBar(SnackBar(content: Text(msg)));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.scaffoldBackground,
      appBar: AppBar(
        title: const Text('Detail Mahasiswa'),
        bottom: const PreferredSize(
          preferredSize: Size.fromHeight(1),
          child: Divider(height: 1, color: AppTheme.borderColor),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            // Kartu Profil Utama Mahasiswa
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(22),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: AppTheme.borderColor),
                boxShadow: AppTheme.cardShadow,
              ),
              child: Column(
                children: [
                  Hero(
                    tag: 'avatar_${user.id}',
                    child: Container(
                      padding: const EdgeInsets.all(3),
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: AppTheme.primaryColor,
                          width: 2.5,
                        ),
                        boxShadow: const [
                          BoxShadow(
                            color: Color(0x263B5BDB),
                            blurRadius: 14,
                            offset: Offset(0, 5),
                          ),
                        ],
                      ),
                      child: CircleAvatar(
                        radius: 46,
                        backgroundColor: AppTheme.surfaceMuted,
                        backgroundImage: user.avatar.isEmpty
                            ? null
                            : NetworkImage(user.avatar),
                        onBackgroundImageError:
                            user.avatar.isEmpty ? null : (_, _) {},
                        child: user.avatar.isEmpty
                            ? const Icon(
                                Icons.person_rounded,
                                size: 46,
                                color: AppTheme.inkSecondary,
                              )
                            : null,
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),

                  Text(
                    user.fullName,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 21,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -0.3,
                      color: AppTheme.inkPrimary,
                    ),
                  ),
                  const SizedBox(height: 6),

                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: AppTheme.primaryLight,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      'NIM ${user.simulatedNim}',
                      style: const TextStyle(
                        fontSize: 13,
                        fontFeatures: [FontFeature.tabularFigures()],
                        fontWeight: FontWeight.w700,
                        color: AppTheme.primaryColor,
                      ),
                    ),
                  ),
                  const SizedBox(height: 18),

                  // Blok Metadata Info
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: AppTheme.scaffoldBackground,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: AppTheme.borderColor),
                    ),
                    child: Column(
                      children: [
                        _infoRow(Icons.mail_outline_rounded, 'Email', user.email),
                        const Padding(
                          padding: EdgeInsets.symmetric(vertical: 8),
                          child: Divider(height: 1, color: AppTheme.borderColor),
                        ),
                        _infoRow(
                          Icons.tag_rounded,
                          'ID ReqRes',
                          '#${user.id}',
                        ),
                        const Padding(
                          padding: EdgeInsets.symmetric(vertical: 8),
                          child: Divider(height: 1, color: AppTheme.borderColor),
                        ),
                        _infoRow(
                          Icons.school_outlined,
                          'Institusi',
                          'ISB Atma Luhur Pangkalpinang',
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 20),

                  SizedBox(
                    width: double.infinity,
                    height: 50,
                    child: ElevatedButton.icon(
                      onPressed: () => _showAddJournalDialog(context),
                      icon: const Icon(Icons.add_task_rounded, size: 20),
                      label: const Text('Catat Absensi'),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 18),

            // Riwayat Absensi Mahasiswa di Firestore
            Consumer<JournalProvider>(
              builder: (context, journalProvider, _) {
                final studentRecords = journalProvider.journals
                    .where((j) => j.nim.contains(user.simulatedNim))
                    .toList();

                return Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: AppTheme.borderColor),
                    boxShadow: AppTheme.cardShadow,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          const Expanded(
                            child: Text(
                              'Riwayat Kehadiran',
                              style: TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w800,
                                color: AppTheme.inkPrimary,
                              ),
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: AppTheme.surfaceMuted,
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Text(
                              '${studentRecords.length} catatan',
                              style: const TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                fontFeatures: [FontFeature.tabularFigures()],
                                color: AppTheme.inkSecondary,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),

                      if (studentRecords.isEmpty)
                        const Padding(
                          padding: EdgeInsets.symmetric(vertical: 16),
                          child: Center(
                            child: Text(
                              'Belum ada riwayat absensi untuk mahasiswa ini.',
                              style: TextStyle(
                                fontSize: 13,
                                color: AppTheme.inkMuted,
                              ),
                            ),
                          ),
                        )
                      else
                        ListView.separated(
                          shrinkWrap: true,
                          physics: const NeverScrollableScrollPhysics(),
                          itemCount: studentRecords.length,
                          separatorBuilder: (_, _) => const Divider(
                            height: 20,
                            color: AppTheme.borderColor,
                          ),
                          itemBuilder: (_, index) =>
                              _buildRecordItem(studentRecords[index]),
                        ),
                    ],
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _infoRow(IconData icon, String label, String value) {
    return Row(
      children: [
        Icon(icon, size: 17, color: AppTheme.inkSecondary),
        const SizedBox(width: 10),
        Text(
          label,
          style: const TextStyle(fontSize: 13, color: AppTheme.inkSecondary),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            value,
            textAlign: TextAlign.right,
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w700,
              color: AppTheme.inkPrimary,
            ),
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ],
    );
  }

  Widget _buildRecordItem(JournalModel record) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
              decoration: BoxDecoration(
                color: record.badgeBgColor,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                record.status,
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  color: record.badgeTextColor,
                ),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                record.session,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: AppTheme.primaryColor,
                ),
              ),
            ),
            Text(
              record.formattedTimeWib,
              style: const TextStyle(
                fontSize: 11,
                fontFeatures: [FontFeature.tabularFigures()],
                color: AppTheme.inkMuted,
              ),
            ),
          ],
        ),
        if (record.note.isNotEmpty) ...[
          const SizedBox(height: 6),
          Text(
            record.note,
            style: const TextStyle(
              fontSize: 13,
              height: 1.4,
              color: AppTheme.inkPrimary,
            ),
          ),
        ],
        const SizedBox(height: 3),
        Text(
          record.formattedDate,
          style: const TextStyle(fontSize: 11, color: AppTheme.inkMuted),
        ),
      ],
    );
  }
}
