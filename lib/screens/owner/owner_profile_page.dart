import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../../services/auth_service.dart';
import '../../utils/app_colors.dart';
import '../../widgets/owner_widgets.dart';
import 'owner_data.dart';
import 'seed_data_page.dart';

class OwnerProfilePage extends StatelessWidget {
  const OwnerProfilePage({super.key, required this.store});

  final OwnerDataStore store;

  static const Color _avatarBackground = Color(0xFF7DB496);
  static const Color _avatarForeground = Color(0xFFE9F3EE);

  String _roleLabel(String role) {
    if (role.isEmpty) return '-';
    return role[0].toUpperCase() + role.substring(1);
  }

  void _showMessage(BuildContext context, String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(message),
          behavior: SnackBarBehavior.floating,
        ),
      );
  }

  Future<void> _logout(BuildContext context) async {
    final confirmed = await showOwnerConfirmDialog(
      context,
      title: 'Keluar dari akun?',
      message: 'Anda perlu masuk kembali untuk mengakses akun Owner.',
      confirmLabel: 'Logout',
      destructive: true,
    );

    if (!confirmed || !context.mounted) return;

    try {
      await AuthService().logout();
    } catch (_) {
      if (!context.mounted) return;
      _showMessage(context, 'Gagal logout. Silakan coba lagi.');
    }
  }

  // Mengirim tautan reset kata sandi ke email akun.
  Future<void> _changePassword(BuildContext context, String email) async {
    if (email.isEmpty) {
      _showMessage(context, 'Email akun tidak tersedia.');
      return;
    }

    final confirmed = await showOwnerConfirmDialog(
      context,
      title: 'Ubah Kata Sandi?',
      message: 'Tautan untuk mengatur ulang kata sandi akan dikirim ke $email.',
      confirmLabel: 'Kirim Tautan',
    );

    if (!confirmed || !context.mounted) return;

    try {
      await FirebaseAuth.instance.sendPasswordResetEmail(email: email);

      if (!context.mounted) return;
      _showMessage(context, 'Tautan reset kata sandi telah dikirim.');
    } catch (_) {
      if (!context.mounted) return;
      _showMessage(context, 'Gagal mengirim tautan. Silakan coba lagi.');
    }
  }

  void _openSeeder(BuildContext context) {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const SeedDataPage()),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: store,
      builder: (context, _) {
        final profile = store.profile;

        return Column(
          children: [
            const OwnerHeader(),
            Expanded(
              child: profile == null
                  ? const OwnerLoading()
                  : LayoutBuilder(
                      builder: (context, constraints) {
                        return SingleChildScrollView(
                          child: ConstrainedBox(
                            constraints: BoxConstraints(
                              minHeight: constraints.maxHeight,
                            ),
                            child: IntrinsicHeight(
                              child: _buildContent(
                                context,
                                name: profile.name,
                                email: profile.email,
                                role: profile.role,
                              ),
                            ),
                          ),
                        );
                      },
                    ),
            ),
          ],
        );
      },
    );
  }

  Widget _buildContent(
    BuildContext context, {
    required String name,
    required String email,
    required String role,
  }) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 16, 24, 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Profil',
            style: TextStyle(
              fontSize: 28,
              fontWeight: FontWeight.w700,
              color: AppColors.ownerText,
            ),
          ),
          const SizedBox(height: 20),
          Center(
            child: Column(
              children: [
                Container(
                  width: 96,
                  height: 96,
                  decoration: const BoxDecoration(
                    color: _avatarBackground,
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.person,
                    size: 64,
                    color: _avatarForeground,
                  ),
                ),
                const SizedBox(height: 14),
                Text(
                  name.isEmpty ? '-' : name,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                    color: AppColors.ownerText,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  email,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 13,
                    color: AppColors.ownerMuted,
                  ),
                ),
                const SizedBox(height: 8),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.ownerSuccessBg,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Text(
                    _roleLabel(role),
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                      color: AppColors.ownerSuccess,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 28),
          const Text(
            'Informasi akun',
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w700,
              color: AppColors.ownerText,
            ),
          ),
          const SizedBox(height: 12),
          _InfoRow(label: 'Nama', value: name.isEmpty ? '-' : name),
          _InfoRow(label: 'Peran', value: _roleLabel(role)),
          const Spacer(),
          _ActionRow(
            label: 'Inisialisasi Database',
            color: AppColors.ownerText,
            onTap: () => _openSeeder(context),
          ),
          _ActionRow(
            label: 'Ubah Kata Sandi',
            color: AppColors.ownerText,
            onTap: () => _changePassword(context, email),
          ),
          _ActionRow(
            label: 'Logout',
            color: AppColors.ownerDanger,
            onTap: () => _logout(context),
          ),
        ],
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 10),
      decoration: const BoxDecoration(
        border: Border(
          bottom: BorderSide(color: AppColors.ownerBorder),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: const TextStyle(
              fontSize: 13,
              color: AppColors.ownerMuted,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            value,
            style: const TextStyle(
              fontSize: 16,
              color: AppColors.ownerText,
            ),
          ),
        ],
      ),
    );
  }
}

class _ActionRow extends StatelessWidget {
  const _ActionRow({
    required this.label,
    required this.color,
    required this.onTap,
  });

  final String label;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 16),
        decoration: const BoxDecoration(
          border: Border(
            bottom: BorderSide(color: AppColors.ownerBorder),
          ),
        ),
        child: Row(
          children: [
            Expanded(
              child: Text(
                label,
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w500,
                  color: color,
                ),
              ),
            ),
            const Icon(
              Icons.chevron_right,
              size: 22,
              color: AppColors.ownerPrimary,
            ),
          ],
        ),
      ),
    );
  }
}