import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/user_model.dart';
import '../providers/api_provider.dart';
import '../providers/view_state.dart';
import '../theme/app_theme.dart';
import 'user_detail_screen.dart';

class UserListScreen extends StatefulWidget {
  final bool isPickerMode;

  const UserListScreen({super.key, this.isPickerMode = false});

  @override
  State<UserListScreen> createState() => _UserListScreenState();
}

class _UserListScreenState extends State<UserListScreen> {
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        final provider = Provider.of<ApiProvider>(context, listen: false);
        if (provider.users.isEmpty) {
          provider.loadUsers();
        }
      }
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final apiProvider = context.watch<ApiProvider>();

    return Scaffold(
      backgroundColor: AppTheme.scaffoldBackground,
      appBar: widget.isPickerMode
          ? AppBar(
              title: const Text('Pilih Mahasiswa'),
              bottom: const PreferredSize(
                preferredSize: Size.fromHeight(1),
                child: Divider(height: 1, color: AppTheme.borderColor),
              ),
            )
          : null,
      body: SafeArea(
        top: !widget.isPickerMode,
        child: Column(
          children: [
            if (!widget.isPickerMode) _buildHeader(apiProvider),
            _buildSearchBar(),
            Expanded(child: _buildBody(apiProvider)),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader(ApiProvider provider) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 14, 20, 10),
      child: Row(
        children: [
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Daftar Mahasiswa',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.3,
                    color: AppTheme.inkPrimary,
                  ),
                ),
                SizedBox(height: 2),
                Text(
                  'Data referensi dari ReqRes REST API',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                    color: AppTheme.inkSecondary,
                  ),
                ),
              ],
            ),
          ),
          Tooltip(
            message: 'Muat ulang API',
            child: InkWell(
              borderRadius: BorderRadius.circular(12),
              onTap: provider.refreshUsers,
              child: Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AppTheme.borderColor),
                ),
                child: const Icon(
                  Icons.refresh_rounded,
                  size: 19,
                  color: AppTheme.inkPrimary,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSearchBar() {
    return Padding(
      padding: EdgeInsets.fromLTRB(
        20,
        widget.isPickerMode ? 14 : 2,
        20,
        12,
      ),
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14),
          boxShadow: AppTheme.cardShadow,
        ),
        child: TextField(
          controller: _searchController,
          onChanged: (v) => setState(() => _searchQuery = v.trim()),
          decoration: InputDecoration(
            isDense: true,
            fillColor: Colors.white,
            hintText: 'Cari nama, NIM, atau email mahasiswa...',
            prefixIcon: const Icon(
              Icons.search_rounded,
              size: 20,
              color: AppTheme.inkMuted,
            ),
            suffixIcon: _searchQuery.isNotEmpty
                ? IconButton(
                    icon: const Icon(
                      Icons.clear_rounded,
                      size: 18,
                      color: AppTheme.inkSecondary,
                    ),
                    onPressed: () {
                      _searchController.clear();
                      setState(() => _searchQuery = '');
                    },
                  )
                : null,
          ),
        ),
      ),
    );
  }

  Widget _buildBody(ApiProvider provider) {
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
                'Mengambil data mahasiswa via Dio...',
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
                  Icons.wifi_off_rounded,
                  size: 52,
                  color: AppTheme.alpaText,
                ),
                const SizedBox(height: 12),
                const Text(
                  'Gagal Mengambil Data API',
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
                  onPressed: () => provider.loadUsers(),
                  icon: const Icon(Icons.refresh_rounded, size: 18),
                  label: const Text('Coba Lagi'),
                ),
              ],
            ),
          ),
        );

      case ViewState.empty:
        return const Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.group_off_outlined,
                size: 48,
                color: AppTheme.inkMuted,
              ),
              SizedBox(height: 12),
              Text(
                'Belum ada data mahasiswa dari API.',
                style: TextStyle(
                  color: AppTheme.inkSecondary,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        );

      case ViewState.loaded:
        final query = _searchQuery.toLowerCase();
        final filteredUsers = provider.users.where((u) {
          if (query.isEmpty) return true;
          return u.fullName.toLowerCase().contains(query) ||
              u.simulatedNim.toLowerCase().contains(query) ||
              u.email.toLowerCase().contains(query);
        }).toList();

        if (filteredUsers.isEmpty) {
          return const Center(
            child: Text(
              'Tidak ada mahasiswa yang cocok.',
              style: TextStyle(color: AppTheme.inkSecondary),
            ),
          );
        }

        return RefreshIndicator(
          color: AppTheme.primaryColor,
          onRefresh: () => provider.refreshUsers(),
          child: ListView.builder(
            padding: const EdgeInsets.fromLTRB(20, 2, 20, 24),
            itemCount: filteredUsers.length,
            itemBuilder: (context, index) => _buildUserCard(filteredUsers[index]),
          ),
        );
    }
  }

  /// Animasi HERO (Materi P12): tag sama antara daftar dan detail.
  Widget _buildAvatar(UserModel user) {
    final avatar = Container(
      padding: const EdgeInsets.all(2),
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(
          color: AppTheme.primaryColor.withValues(alpha: 0.25),
          width: 1.5,
        ),
      ),
      child: CircleAvatar(
        radius: 23,
        backgroundColor: AppTheme.surfaceMuted,
        backgroundImage: user.avatar.isEmpty ? null : NetworkImage(user.avatar),
        onBackgroundImageError: user.avatar.isEmpty ? null : (_, _) {},
        child: user.avatar.isEmpty
            ? const Icon(Icons.person_rounded, color: AppTheme.inkSecondary)
            : null,
      ),
    );
    if (widget.isPickerMode) return avatar;
    return Hero(tag: 'avatar_${user.id}', child: avatar);
  }

  Widget _buildUserCard(UserModel user) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppTheme.borderColor),
        boxShadow: AppTheme.cardShadow,
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: () {
          if (widget.isPickerMode) {
            Navigator.pop(context, '${user.simulatedNim} - ${user.fullName}');
          } else {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => UserDetailScreen(user: user),
              ),
            );
          }
        },
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          child: Row(
            children: [
              _buildAvatar(user),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      user.fullName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 15,
                        color: AppTheme.inkPrimary,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 7,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: AppTheme.primaryLight,
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            user.simulatedNim,
                            style: const TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              fontFeatures: [FontFeature.tabularFigures()],
                              color: AppTheme.primaryColor,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 3),
                    Text(
                      user.email,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppTheme.inkSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              if (widget.isPickerMode)
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 8,
                    ),
                    minimumSize: const Size(64, 36),
                  ),
                  onPressed: () {
                    Navigator.pop(
                      context,
                      '${user.simulatedNim} - ${user.fullName}',
                    );
                  },
                  child: const Text('Pilih', style: TextStyle(fontSize: 13)),
                )
              else
                Container(
                  width: 32,
                  height: 32,
                  decoration: const BoxDecoration(
                    color: AppTheme.surfaceMuted,
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.chevron_right_rounded,
                    size: 18,
                    color: AppTheme.inkSecondary,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
