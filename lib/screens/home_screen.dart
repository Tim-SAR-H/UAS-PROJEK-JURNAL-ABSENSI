import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/journal_model.dart';
import '../providers/auth_provider.dart';
import '../providers/journal_provider.dart';
import '../providers/view_state.dart';
import '../services/native_service.dart';
import '../theme/app_theme.dart';
import '../widgets/journal_form_dialog.dart';
import '../widgets/journal_mark.dart';
import '../widgets/save_feedback.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final TextEditingController _searchController = TextEditingController();
  int? _batteryLevel;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      context.read<JournalProvider>().startListening();
      _loadBatteryLevel();
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  /// Membaca level baterai perangkat lewat Platform Channel (Materi P10)
  Future<void> _loadBatteryLevel({bool showNotice = false}) async {
    final native = context.read<NativeService?>();
    if (native == null) return;
    final level = await native.getBatteryLevel();
    if (!mounted) return;
    setState(() => _batteryLevel = level);

    if (!showNotice) return;
    final messenger = ScaffoldMessenger.of(context);
    if (level == null) {
      messenger.showSnackBar(
        const SnackBar(
          content: Text('Info baterai native hanya tersedia di perangkat Android.'),
        ),
      );
      return;
    }
    final pesan = level <= 20
        ? 'Baterai $level% — disarankan mengisi daya sebelum mencatat absensi.'
        : 'Level baterai perangkat: $level%';
    final shown = await native.showToast(pesan);
    if (!shown && mounted) {
      messenger.showSnackBar(SnackBar(content: Text(pesan)));
    }
  }

  /// Dialog Buat Sesi Pertemuan (client-side grouping, tanpa composite index Firestore)
  Future<void> _showCreateSessionDialog() async {
    final provider = context.read<JournalProvider>();
    final now = DateTime.now();
    const months = [
      'Jan', 'Feb', 'Mar', 'Apr', 'Mei', 'Jun',
      'Jul', 'Agu', 'Sep', 'Okt', 'Nov', 'Des',
    ];
    final nextNum = provider.sessions.length + 1;
    final defaultName =
        'Pertemuan $nextNum • ${now.day.toString().padLeft(2, '0')} ${months[now.month - 1]}';

    final created = await showDialog<String>(
      context: context,
      builder: (_) => _CreateSessionDialog(initialName: defaultName),
    );

    if (created != null && mounted) {
      provider.addSession(created);
    }
  }

  /// Tekan lama pada pill sesi: hapus langsung jika kosong, konfirmasi jika ada catatan
  Future<void> _handleLongPressSession(String session) async {
    final provider = context.read<JournalProvider>();
    final messenger = ScaffoldMessenger.of(context);
    final count = provider.journals.where((j) => j.session == session).length;

    if (count == 0) {
      if (provider.sessions.length <= 1) {
        messenger.showSnackBar(
          const SnackBar(content: Text('Minimal harus ada 1 sesi pertemuan.')),
        );
        return;
      }
      await provider.deleteSession(session);
      if (mounted) {
        messenger.showSnackBar(
          SnackBar(content: Text('Sesi "$session" dihapus')),
        );
      }
      return;
    }

    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text(
          'Hapus Sesi?',
          style: TextStyle(fontWeight: FontWeight.w800),
        ),
        content: Text(
          'Sesi "$session" memiliki $count catatan absensi. Semua catatan pada sesi ini akan dihapus permanen.',
          style: const TextStyle(height: 1.4, color: AppTheme.inkSecondary),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Batal'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: AppTheme.alpaText),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Hapus Sesi'),
          ),
        ],
      ),
    );
    if (ok != true || !mounted) return;

    try {
      await provider.deleteSession(session);
      if (mounted) {
        messenger.showSnackBar(
          SnackBar(content: Text('Sesi "$session" dan $count catatan dihapus')),
        );
      }
    } catch (e) {
      if (mounted) {
        messenger.showSnackBar(
          SnackBar(content: Text('Gagal menghapus sesi: $e')),
        );
      }
    }
  }

  /// BottomSheet Tambah / Edit Absensi
  Future<void> _showJournalSheet({JournalModel? journal}) async {
    final provider = context.read<JournalProvider>();
    final messenger = ScaffoldMessenger.of(context);
    final isEditing = journal != null;

    final result = await showModalBottomSheet<JournalFormResult>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => JournalFormDialog(
        initial: journal,
        sessionName: journal?.session ?? provider.selectedSession,
      ),
    );
    if (result == null || !mounted) return;

    try {
      if (isEditing) {
        await provider.updateJournal(
          id: journal.id,
          nim: result.nim,
          status: result.status,
          note: result.note,
          session: journal.session,
        );
        if (!mounted) return;
        await showSavedFeedback(
          context,
          'Absensi ${result.nim} diperbarui: ${result.status}',
        );
      } else {
        await provider.addJournal(
          nim: result.nim,
          status: result.status,
          note: result.note,
          session: provider.selectedSession,
        );
        if (!mounted) return;
        await showSavedFeedback(
          context,
          'Absensi ${result.nim} tercatat: ${result.status}',
        );
      }
    } catch (e) {
      final msg = e.toString().replaceFirst('Bad state: ', '');
      messenger.showSnackBar(SnackBar(content: Text(msg)));
    }
  }

  /// Konfirmasi Hapus Data
  Future<void> _confirmDelete(JournalModel journal) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text(
          'Hapus Catatan Absensi?',
          style: TextStyle(fontWeight: FontWeight.w800),
        ),
        content: Text(
          'Hapus catatan kehadiran untuk ${journal.nim}?',
          style: const TextStyle(height: 1.4, color: AppTheme.inkSecondary),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Batal'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: AppTheme.alpaText),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );
    if (ok != true || !mounted) return;

    final messenger = ScaffoldMessenger.of(context);
    try {
      await context.read<JournalProvider>().deleteJournal(journal.id);
      if (mounted) {
        messenger.showSnackBar(
          const SnackBar(content: Text('Data absensi berhasil dihapus')),
        );
      }
    } catch (e) {
      if (mounted) {
        messenger.showSnackBar(SnackBar(content: Text('Gagal menghapus: $e')));
      }
    }
  }

  /// Konfirmasi Logout & hentikan stream Firestore
  Future<void> _confirmLogout() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text(
          'Keluar dari Akun?',
          style: TextStyle(fontWeight: FontWeight.w800),
        ),
        content: const Text(
          'Anda perlu login kembali untuk mengakses absensi.',
          style: TextStyle(height: 1.4, color: AppTheme.inkSecondary),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Batal'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Keluar'),
          ),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    context.read<JournalProvider>().stopListening();
    await context.read<AuthProvider>().logout();
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<JournalProvider>();

    return Scaffold(
      backgroundColor: AppTheme.scaffoldBackground,
      body: SafeArea(
        child: Column(
          children: [
            _buildHeader(),
            _buildSessionBar(provider),
            _buildStatCards(provider),
            _buildSearchBar(provider),
            _buildListHeader(provider),
            Expanded(child: _buildBodyContent(provider)),
          ],
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _showJournalSheet(),
        icon: const Icon(Icons.add_rounded, size: 22),
        label: const Text(
          'Catat Absensi',
          style: TextStyle(fontWeight: FontWeight.w700, letterSpacing: 0.1),
        ),
      ),
    );
  }

  /// Header: Ikon Aplikasi + Judul Absensi Kelas + Subjudul + Pill Baterai + Logout
  Widget _buildHeader() {
    final isLowBattery = _batteryLevel != null && _batteryLevel! <= 20;
    final batteryColor = isLowBattery ? AppTheme.alpaText : AppTheme.hadirText;
    final batteryBg = isLowBattery ? AppTheme.alpaBg : AppTheme.hadirBg;

    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 14, 20, 10),
      child: Row(
        children: [
          Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(12),
              boxShadow: const [
                BoxShadow(
                  color: Color(0x1E3B5BDB),
                  blurRadius: 10,
                  offset: Offset(0, 4),
                ),
              ],
            ),
            child: const JournalMark(size: 40),
          ),
          const SizedBox(width: 12),
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Absensi Kelas',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.3,
                    color: AppTheme.inkPrimary,
                  ),
                ),
                SizedBox(height: 2),
                Text(
                  'TI-5J • Pemrograman Multi Platform',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                    color: AppTheme.inkSecondary,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          // Pill Baterai Native (Platform Channel P10)
          Tooltip(
            message: 'Cek level baterai native',
            child: InkWell(
              key: const Key('batteryPill'),
              borderRadius: BorderRadius.circular(20),
              onTap: () => _loadBatteryLevel(showNotice: true),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 7),
                decoration: BoxDecoration(
                  color: batteryBg,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: batteryColor.withValues(alpha: 0.22)),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.battery_charging_full_rounded,
                      size: 16,
                      color: batteryColor,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      _batteryLevel != null ? '$_batteryLevel%' : 'Baterai',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        fontFeatures: const [FontFeature.tabularFigures()],
                        color: batteryColor,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(width: 8),
          // Tombol Logout
          Tooltip(
            message: 'Keluar akun',
            child: InkWell(
              key: const Key('logoutButton'),
              borderRadius: BorderRadius.circular(12),
              onTap: _confirmLogout,
              child: Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AppTheme.borderColor),
                ),
                child: const Icon(
                  Icons.logout_rounded,
                  size: 18,
                  color: AppTheme.inkPrimary,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// Bar Pilih Sesi Pertemuan + tombol + Sesi Baru
  Widget _buildSessionBar(JournalProvider provider) {
    final sessions = provider.sessions;

    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 4, 20, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Expanded(
                child: Text(
                  'Pilih Sesi Pertemuan',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: AppTheme.inkPrimary,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              InkWell(
                key: const Key('addSessionButton'),
                borderRadius: BorderRadius.circular(10),
                onTap: _showCreateSessionDialog,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                  decoration: BoxDecoration(
                    color: AppTheme.primaryLight,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Text(
                    '+ Sesi Baru',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: AppTheme.primaryColor,
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          SizedBox(
            height: 38,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: sessions.length,
              separatorBuilder: (_, _) => const SizedBox(width: 8),
              itemBuilder: (_, index) {
                final session = sessions[index];
                final isSelected = provider.selectedSession == session;
                return Tooltip(
                  message: 'Tekan lama untuk hapus sesi',
                  child: InkWell(
                    borderRadius: BorderRadius.circular(20),
                    onTap: () => provider.setSelectedSession(session),
                    onLongPress: () => _handleLongPressSession(session),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: isSelected ? AppTheme.primaryColor : Colors.white,
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                          color: isSelected
                              ? AppTheme.primaryColor
                              : AppTheme.borderColor,
                        ),
                        boxShadow: isSelected
                            ? const [
                                BoxShadow(
                                  color: Color(0x263B5BDB),
                                  blurRadius: 8,
                                  offset: Offset(0, 3),
                                ),
                              ]
                            : null,
                      ),
                      child: Text(
                        session,
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: isSelected ? Colors.white : AppTheme.inkPrimary,
                        ),
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  /// 4 Kartu Statistik Pastel (Hadir, Izin, Sakit, Alpa) sekaligus tombol filter
  Widget _buildStatCards(JournalProvider provider) {
    final items = [
      ('Hadir', provider.hadirCount, AppTheme.hadirBg, AppTheme.hadirText),
      ('Izin', provider.izinCount, AppTheme.izinBg, AppTheme.izinText),
      ('Sakit', provider.sakitCount, AppTheme.sakitBg, AppTheme.sakitText),
      ('Alpa', provider.alpaCount, AppTheme.alpaBg, AppTheme.alpaText),
    ];

    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
      child: Row(
        children: [
          for (var i = 0; i < items.length; i++) ...[
            if (i > 0) const SizedBox(width: 10),
            Expanded(
              child: _buildStatTile(
                label: items[i].$1,
                count: items[i].$2,
                bg: items[i].$3,
                color: items[i].$4,
                isSelected: provider.statusFilter.toUpperCase() ==
                    items[i].$1.toUpperCase(),
                onTap: () {
                  final next = provider.statusFilter.toUpperCase() ==
                          items[i].$1.toUpperCase()
                      ? 'Semua'
                      : items[i].$1;
                  provider.setStatusFilter(next);
                },
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildStatTile({
    required String label,
    required int count,
    required Color bg,
    required Color color,
    required bool isSelected,
    required VoidCallback onTap,
  }) {
    return InkWell(
      key: ValueKey('stat_$label'),
      borderRadius: BorderRadius.circular(16),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 13),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: isSelected ? color : color.withValues(alpha: 0.14),
            width: isSelected ? 1.8 : 1,
          ),
        ),
        child: Column(
          children: [
            Text(
              '$count',
              style: TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.w800,
                fontFeatures: const [FontFeature.tabularFigures()],
                color: color,
              ),
            ),
            const SizedBox(height: 3),
            Text(
              label,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: color,
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Search Bar
  Widget _buildSearchBar(JournalProvider provider) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14),
          boxShadow: AppTheme.cardShadow,
        ),
        child: TextField(
          controller: _searchController,
          onChanged: provider.setSearchQuery,
          decoration: InputDecoration(
            isDense: true,
            fillColor: Colors.white,
            hintText: 'Cari NIM, nama, atau catatan...',
            prefixIcon: const Icon(
              Icons.search_rounded,
              size: 20,
              color: AppTheme.inkMuted,
            ),
            suffixIcon: provider.searchQuery.isNotEmpty
                ? IconButton(
                    icon: const Icon(
                      Icons.clear_rounded,
                      size: 18,
                      color: AppTheme.inkSecondary,
                    ),
                    onPressed: () {
                      _searchController.clear();
                      provider.setSearchQuery('');
                    },
                  )
                : null,
          ),
        ),
      ),
    );
  }

  /// Header Daftar Kehadiran + jumlah catatan
  Widget _buildListHeader(JournalProvider provider) {
    final count = provider.filteredJournals.length;
    final hasFilter =
        provider.statusFilter != 'Semua' || provider.searchQuery.isNotEmpty;

    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 10),
      child: Row(
        children: [
          const Expanded(
            child: Text(
              'Daftar Kehadiran',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w800,
                letterSpacing: -0.2,
                color: AppTheme.inkPrimary,
              ),
            ),
          ),
          const SizedBox(width: 8),
          if (hasFilter) ...[
            InkWell(
              borderRadius: BorderRadius.circular(8),
              onTap: () {
                _searchController.clear();
                provider.setSearchQuery('');
                provider.setStatusFilter('Semua');
              },
              child: const Padding(
                padding: EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                child: Text(
                  'Reset',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: AppTheme.primaryColor,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 8),
          ],
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
            decoration: BoxDecoration(
              color: AppTheme.surfaceMuted,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Text(
              '$count catatan',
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
    );
  }

  Widget _buildBodyContent(JournalProvider provider) {
    switch (provider.state) {
      case ViewState.loading:
      case ViewState.initial:
        return const Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              CircularProgressIndicator(color: AppTheme.primaryColor),
              SizedBox(height: 14),
              Text(
                'Memuat jurnal absensi realtime...',
                style: TextStyle(color: AppTheme.inkSecondary, fontSize: 13),
              ),
            ],
          ),
        );

      case ViewState.error:
        return Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(
                  Icons.cloud_off_rounded,
                  size: 52,
                  color: AppTheme.alpaText,
                ),
                const SizedBox(height: 12),
                const Text(
                  'Terjadi kendala data',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                    color: AppTheme.inkPrimary,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  provider.errorMessage,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: AppTheme.inkSecondary,
                    fontSize: 13,
                    height: 1.4,
                  ),
                ),
                const SizedBox(height: 18),
                ElevatedButton.icon(
                  onPressed: () => provider.startListening(),
                  icon: const Icon(Icons.refresh_rounded, size: 18),
                  label: const Text('Coba Lagi'),
                ),
              ],
            ),
          ),
        );

      case ViewState.empty:
        return Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const JournalMark(size: 68, stampOpacity: 0),
                const SizedBox(height: 14),
                const Text(
                  'Halaman jurnal masih kosong',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                    color: AppTheme.inkPrimary,
                  ),
                ),
                const SizedBox(height: 6),
                const Text(
                  'Tekan Catat Absensi untuk menambahkan data.',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 13, color: AppTheme.inkSecondary),
                ),
              ],
            ),
          ),
        );

      case ViewState.loaded:
        final list = provider.filteredJournals;
        if (list.isEmpty) {
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    Icons.event_note_rounded,
                    size: 44,
                    color: AppTheme.inkMuted,
                  ),
                  const SizedBox(height: 10),
                  Text(
                    provider.sessionJournals.isEmpty
                        ? 'Belum ada catatan pada sesi ini.'
                        : 'Tidak ada jurnal yang cocok.',
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: AppTheme.inkSecondary,
                    ),
                  ),
                  if (provider.statusFilter != 'Semua' ||
                      provider.searchQuery.isNotEmpty) ...[
                    const SizedBox(height: 10),
                    TextButton(
                      onPressed: () {
                        _searchController.clear();
                        provider.setSearchQuery('');
                        provider.setStatusFilter('Semua');
                      },
                      child: const Text(
                        'Tampilkan semua',
                        style: TextStyle(fontWeight: FontWeight.w700),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          );
        }

        return RefreshIndicator(
          color: AppTheme.primaryColor,
          onRefresh: provider.refreshOnce,
          child: ListView.builder(
            padding: const EdgeInsets.fromLTRB(20, 2, 20, 92),
            itemCount: list.length,
            itemBuilder: (_, index) => _buildJournalCard(list[index]),
          ),
        );
    }
  }

  /// Kartu Daftar Kehadiran
  Widget _buildJournalCard(JournalModel journal) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppTheme.borderColor),
        boxShadow: AppTheme.cardShadow,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: journal.badgeBgColor,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            AppTheme.statusIcon(journal.status),
                            size: 13,
                            color: journal.badgeTextColor,
                          ),
                          const SizedBox(width: 5),
                          Text(
                            journal.status,
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: journal.badgeTextColor,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    Flexible(
                      child: Text(
                        journal.formattedTimeWib,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 12,
                          fontFeatures: [FontFeature.tabularFigures()],
                          color: AppTheme.inkMuted,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Text(
                  journal.nim,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: AppTheme.inkPrimary,
                  ),
                ),
                if (journal.note.isNotEmpty) ...[
                  const SizedBox(height: 4),
                  Text(
                    journal.note,
                    style: const TextStyle(
                      fontSize: 13,
                      height: 1.4,
                      color: AppTheme.inkSecondary,
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(width: 10),
          _circleActionButton(
            icon: Icons.edit_rounded,
            tooltip: 'Edit Jurnal',
            iconColor: AppTheme.inkSecondary,
            bgColor: AppTheme.surfaceMuted,
            onTap: () => _showJournalSheet(journal: journal),
          ),
          const SizedBox(width: 8),
          _circleActionButton(
            icon: Icons.delete_outline_rounded,
            tooltip: 'Hapus Jurnal',
            iconColor: AppTheme.alpaText,
            bgColor: AppTheme.alpaBg,
            onTap: () => _confirmDelete(journal),
          ),
        ],
      ),
    );
  }

  Widget _circleActionButton({
    required IconData icon,
    required String tooltip,
    required Color iconColor,
    required Color bgColor,
    required VoidCallback onTap,
  }) {
    return Tooltip(
      message: tooltip,
      child: InkWell(
        borderRadius: BorderRadius.circular(19),
        onTap: onTap,
        child: Container(
          width: 38,
          height: 38,
          decoration: BoxDecoration(
            color: bgColor,
            shape: BoxShape.circle,
          ),
          child: Icon(icon, size: 18, color: iconColor),
        ),
      ),
    );
  }
}

/// Dialog StatefulWidget agar TextEditingController di-dispose tepat saat route
/// dialog selesai ditutup, mencegah error lifecycle '_dependents.isEmpty'.
class _CreateSessionDialog extends StatefulWidget {
  const _CreateSessionDialog({required this.initialName});

  final String initialName;

  @override
  State<_CreateSessionDialog> createState() => _CreateSessionDialogState();
}

class _CreateSessionDialogState extends State<_CreateSessionDialog> {
  late final TextEditingController _controller;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.initialName);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
      titlePadding: const EdgeInsets.fromLTRB(22, 22, 22, 6),
      contentPadding: const EdgeInsets.fromLTRB(22, 4, 22, 18),
      actionsPadding: const EdgeInsets.fromLTRB(22, 0, 22, 20),
      title: const Text(
        'Buat Sesi Pertemuan',
        style: TextStyle(
          fontWeight: FontWeight.w800,
          fontSize: 18,
          letterSpacing: -0.2,
          color: AppTheme.inkPrimary,
        ),
      ),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Data dikelompokkan client-side (tanpa index Firestore).',
            style: TextStyle(
              fontSize: 13,
              height: 1.4,
              color: AppTheme.inkSecondary,
            ),
          ),
          const SizedBox(height: 16),
          TextField(
            key: const Key('sessionNameField'),
            controller: _controller,
            autofocus: true,
            decoration: const InputDecoration(
              hintText: 'Contoh: Pertemuan 4 • 23 Des',
              prefixIcon: Icon(
                Icons.calendar_today_rounded,
                size: 18,
                color: AppTheme.inkSecondary,
              ),
            ),
          ),
        ],
      ),
      actions: [
        Row(
          children: [
            Expanded(
              child: TextButton(
                style: TextButton.styleFrom(
                  backgroundColor: AppTheme.surfaceMuted,
                  foregroundColor: AppTheme.inkPrimary,
                  padding: const EdgeInsets.symmetric(vertical: 13),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                onPressed: () => Navigator.pop(context),
                child: const Text(
                  'Batal',
                  style: TextStyle(fontWeight: FontWeight.w700),
                ),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: ElevatedButton(
                key: const Key('confirmAddSessionButton'),
                style: ElevatedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 13),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                onPressed: () {
                  final text = _controller.text.trim();
                  if (text.isNotEmpty) Navigator.pop(context, text);
                },
                child: const Text('Tambah Sesi'),
              ),
            ),
          ],
        ),
      ],
    );
  }
}
