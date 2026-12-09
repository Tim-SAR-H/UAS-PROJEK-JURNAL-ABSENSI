import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/journal_model.dart';
import '../models/user_model.dart';
import '../providers/api_provider.dart';
import '../providers/journal_provider.dart';
import '../screens/user_list_screen.dart';
import '../theme/app_theme.dart';
import 'status_stamp_selector.dart';

/// Hasil isian form absensi.
class JournalFormResult {
  const JournalFormResult({
    required this.nim,
    required this.status,
    required this.note,
  });

  final String nim;
  final String status;
  final String note;
}

/// BottomSheet tambah/edit absensi.
class JournalFormDialog extends StatefulWidget {
  const JournalFormDialog({
    super.key,
    this.initial,
    this.fixedNim,
    this.studentName,
    this.sessionName = JournalModel.defaultSession,
  });

  final JournalModel? initial;
  final String? fixedNim;
  final String? studentName;
  final String sessionName;

  @override
  State<JournalFormDialog> createState() => _JournalFormDialogState();
}

class _JournalFormDialogState extends State<JournalFormDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nimController;
  late final TextEditingController _noteController;
  late String _status;

  bool get _isEditing => widget.initial != null;

  @override
  void initState() {
    super.initState();
    _nimController = TextEditingController(
      text: widget.fixedNim ?? widget.initial?.nim ?? '',
    );
    _noteController = TextEditingController(text: widget.initial?.note ?? '');
    _status = widget.initial?.status ?? 'Hadir';

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final api = context.read<ApiProvider?>();
      if (api != null && api.users.isEmpty) {
        api.loadUsers();
      }
    });
  }

  @override
  void dispose() {
    _nimController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  Future<void> _pickStudent() async {
    final selected = await Navigator.of(context).push<String>(
      MaterialPageRoute(
        builder: (_) => const UserListScreen(isPickerMode: true),
      ),
    );
    if (selected != null && mounted) {
      setState(() => _nimController.text = selected);
    }
  }

  void _selectQuickUser(UserModel user) {
    setState(() {
      _nimController.text = '${user.simulatedNim} - ${user.fullName}';
    });
  }

  void _submit() {
    if (!_formKey.currentState!.validate()) return;
    Navigator.of(context).pop(
      JournalFormResult(
        nim: _nimController.text.trim(),
        status: _status,
        note: _noteController.text.trim(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final api = context.watch<ApiProvider?>();
    final journalProvider = context.watch<JournalProvider?>();
    final quickUsers = api?.users.take(6).toList() ?? const <UserModel>[];

    final title = _isEditing
        ? 'Edit Absensi'
        : widget.studentName != null
            ? 'Absensi: ${widget.studentName}'
            : 'Tambah Absensi';

    return Container(
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      padding: EdgeInsets.fromLTRB(
        22,
        12,
        22,
        MediaQuery.of(context).viewInsets.bottom + 24,
      ),
      child: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Handle bar
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: AppTheme.borderColor,
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
              ),
              const SizedBox(height: 16),

              // Header judul + badge sesi aktif + tombol tutup
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          title,
                          style: const TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.w800,
                            letterSpacing: -0.3,
                            color: AppTheme.inkPrimary,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: AppTheme.primaryLight,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            widget.sessionName,
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: AppTheme.primaryColor,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  InkWell(
                    borderRadius: BorderRadius.circular(20),
                    onTap: () => Navigator.of(context).pop(),
                    child: Container(
                      width: 36,
                      height: 36,
                      decoration: const BoxDecoration(
                        color: AppTheme.surfaceMuted,
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.close_rounded,
                        size: 18,
                        color: AppTheme.inkSecondary,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),

              // Input NIM / Nama Mahasiswa + ikon pilih dari API
              const Text(
                'NIM / Nama Mahasiswa',
                style: TextStyle(
                  fontWeight: FontWeight.w700,
                  fontSize: 13,
                  color: AppTheme.inkPrimary,
                ),
              ),
              const SizedBox(height: 8),
              TextFormField(
                key: const Key('nimField'),
                controller: _nimController,
                readOnly: widget.fixedNim != null,
                decoration: InputDecoration(
                  hintText: 'Contoh: 2411500011 - Budi Santoso',
                  prefixIcon: const Icon(
                    Icons.badge_outlined,
                    size: 20,
                    color: AppTheme.inkSecondary,
                  ),
                  suffixIcon: widget.fixedNim != null
                      ? null
                      : IconButton(
                          icon: const Icon(
                            Icons.people_alt_outlined,
                            color: AppTheme.primaryColor,
                          ),
                          tooltip: 'Pilih dari API Mahasiswa',
                          onPressed: _pickStudent,
                        ),
                ),
                validator: (val) {
                  final text = val?.trim() ?? '';
                  if (text.isEmpty) return 'NIM / Nama mahasiswa wajib diisi';
                  final duplicate = journalProvider?.isAlreadyRecorded(
                        text,
                        session: widget.sessionName,
                        excludeId: widget.initial?.id,
                      ) ??
                      false;
                  if (duplicate) {
                    return 'Mahasiswa ini sudah tercatat pada ${widget.sessionName}';
                  }
                  return null;
                },
              ),

              // Pilih cepat dari daftar API
              if (widget.fixedNim == null && quickUsers.isNotEmpty) ...[
                const SizedBox(height: 12),
                const Text(
                  'Pilih cepat dari daftar API:',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: AppTheme.inkSecondary,
                  ),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: quickUsers.map((u) {
                    final formatted = '${u.simulatedNim} - ${u.fullName}';
                    final alreadyRecorded = journalProvider?.isAlreadyRecorded(
                          formatted,
                          session: widget.sessionName,
                          excludeId: widget.initial?.id,
                        ) ??
                        false;
                    return ActionChip(
                      avatar: alreadyRecorded
                          ? const Icon(
                              Icons.check_rounded,
                              size: 15,
                              color: AppTheme.inkMuted,
                            )
                          : null,
                      label: Text(
                        u.firstName,
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: alreadyRecorded
                              ? AppTheme.inkMuted
                              : AppTheme.inkPrimary,
                        ),
                      ),
                      backgroundColor: AppTheme.surfaceMuted,
                      side: BorderSide(
                        color: alreadyRecorded
                            ? Colors.transparent
                            : AppTheme.borderColor,
                      ),
                      onPressed: alreadyRecorded ? null : () => _selectQuickUser(u),
                    );
                  }).toList(),
                ),
              ],
              const SizedBox(height: 20),

              // Status Kehadiran (Grid 2x2)
              const Text(
                'Status Kehadiran',
                style: TextStyle(
                  fontWeight: FontWeight.w700,
                  fontSize: 13,
                  color: AppTheme.inkPrimary,
                ),
              ),
              const SizedBox(height: 10),
              StatusStampSelector(
                selected: _status,
                onChanged: (status) => setState(() => _status = status),
              ),
              const SizedBox(height: 20),

              // Catatan (Opsional)
              const Text(
                'Catatan (Opsional)',
                style: TextStyle(
                  fontWeight: FontWeight.w700,
                  fontSize: 13,
                  color: AppTheme.inkPrimary,
                ),
              ),
              const SizedBox(height: 8),
              TextFormField(
                key: const Key('noteField'),
                controller: _noteController,
                maxLines: 2,
                decoration: const InputDecoration(
                  hintText: 'Misal: Hadir tepat waktu / Surat izin',
                ),
              ),
              const SizedBox(height: 22),

              // Tombol Simpan lebar penuh
              SizedBox(
                width: double.infinity,
                height: 52,
                child: ElevatedButton(
                  key: const Key('saveJournalButton'),
                  onPressed: _submit,
                  child: Text(
                    _isEditing ? 'Perbarui Absensi' : 'Simpan Absensi',
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
