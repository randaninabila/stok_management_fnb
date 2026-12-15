import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../../models/user_model.dart';
import '../../services/auth_service.dart';
import '../../utils/app_colors.dart';

class KasirProfileTab extends StatelessWidget {
  final UserModel user;

  const KasirProfileTab({super.key, required this.user});

  String get _roleLabel {
    final role = user.role.trim();
    if (role.isEmpty) return 'Kasir';
    return '${role[0].toUpperCase()}${role.substring(1)}';
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Expanded(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Profil',
                  style: TextStyle(
                    color: AppColors.charcoal,
                    fontSize: 30,
                    fontWeight: FontWeight.bold,
                    letterSpacing: -0.5,
                    height: 1.2,
                  ),
                ),
                const SizedBox(height: 24),

                // Avatar, nama, email, role
                Center(
                  child: Column(
                    children: [
                      _buildAvatar(),
                      const SizedBox(height: 14),
                      Text(
                        user.name.trim().isNotEmpty ? user.name : 'Kasir',
                        style: const TextStyle(
                          color: AppColors.charcoal,
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        user.email.trim().isNotEmpty ? user.email : '-',
                        style: const TextStyle(
                          color: AppColors.subtleText,
                          fontSize: 13,
                        ),
                      ),
                      const SizedBox(height: 10),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.statusSuccessBg,
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          _roleLabel,
                          style: const TextStyle(
                            color: AppColors.evergreen,
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 32),
                const Text(
                  'Informasi akun',
                  style: TextStyle(
                    color: AppColors.charcoal,
                    fontSize: 20,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 14),
                _buildField('Nama', user.name.trim().isEmpty ? '-' : user.name),
                _buildField('Peran', _roleLabel),
              ],
            ),
          ),
        ),

        // Aksi di bagian bawah
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: Column(
            children: [
              _buildActionRow(
                label: 'Ubah Kata Sandi',
                color: AppColors.charcoal,
                onTap: () => _showChangePasswordDialog(context),
              ),
              _buildActionRow(
                label: 'Logout',
                color: AppColors.statusError,
                chevronColor: AppColors.charcoal,
                onTap: () => _confirmLogout(context),
              ),
              const SizedBox(height: 8),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildAvatar() {
    return Container(
      width: 104,
      height: 104,
      decoration: const BoxDecoration(
        color: Color(0xFF86B89B),
        shape: BoxShape.circle,
      ),
      child: ClipOval(
        child: Align(
          alignment: const Alignment(0, 1.1),
          child: Icon(
            Icons.person,
            size: 92,
            color: Colors.white.withOpacity(0.85),
          ),
        ),
      ),
    );
  }

  Widget _buildField(String label, String value) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.only(top: 8, bottom: 6),
      decoration: const BoxDecoration(
        border: Border(
          bottom: BorderSide(color: AppColors.borderLight, width: 1),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: const TextStyle(
              color: AppColors.subtleText,
              fontSize: 12,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            value,
            style: const TextStyle(
              color: AppColors.charcoal,
              fontSize: 15,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildActionRow({
    required String label,
    required Color color,
    required VoidCallback onTap,
    Color chevronColor = AppColors.charcoal,
  }) {
    return InkWell(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 16),
        decoration: const BoxDecoration(
          border: Border(
            bottom: BorderSide(color: AppColors.borderLight, width: 1),
          ),
        ),
        child: Row(
          children: [
            Expanded(
              child: Text(
                label,
                style: TextStyle(
                  color: color,
                  fontSize: 16,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
            Icon(Icons.chevron_right, size: 22, color: chevronColor),
          ],
        ),
      ),
    );
  }

  // ---------------------------------------------------------------
  // Logout
  // ---------------------------------------------------------------
  Future<void> _confirmLogout(BuildContext context) async {
    final shouldLogout = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          backgroundColor: AppColors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
          ),
          title: const Text(
            'Keluar dari akun?',
            style: TextStyle(
              color: AppColors.charcoal,
              fontWeight: FontWeight.bold,
            ),
          ),
          content: const Text(
            'Anda perlu masuk kembali untuk menggunakan NuTrack.',
            style: TextStyle(color: AppColors.subtleText),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('Batal'),
            ),
            ElevatedButton(
              onPressed: () => Navigator.pop(dialogContext, true),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.statusError,
                foregroundColor: AppColors.white,
              ),
              child: const Text('Logout'),
            ),
          ],
        );
      },
    );

    if (shouldLogout != true || !context.mounted) return;

    try {
      await AuthService().logout();
    } catch (e) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Gagal logout. Silakan coba lagi.')),
      );
    }
  }

  // ---------------------------------------------------------------
  // Ubah kata sandi
  // ---------------------------------------------------------------
  void _showChangePasswordDialog(BuildContext context) {
    final currentPassController = TextEditingController();
    final newPassController = TextEditingController();
    final confirmPassController = TextEditingController();
    String? errorText;
    bool isSubmitting = false;

    InputDecoration field(String label) => InputDecoration(
          labelText: label,
          filled: true,
          fillColor: AppColors.mistGray,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(10),
            borderSide: BorderSide.none,
          ),
        );

    showDialog(
      context: context,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (stateContext, setDialogState) {
            return AlertDialog(
              backgroundColor: AppColors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(18),
              ),
              title: const Text(
                'Ubah Kata Sandi',
                style: TextStyle(
                  color: AppColors.charcoal,
                  fontWeight: FontWeight.bold,
                  fontSize: 18,
                ),
              ),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    TextField(
                      controller: currentPassController,
                      obscureText: true,
                      decoration: field('Kata sandi saat ini'),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: newPassController,
                      obscureText: true,
                      decoration: field('Kata sandi baru (min 8 karakter)'),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: confirmPassController,
                      obscureText: true,
                      decoration: field('Konfirmasi kata sandi baru'),
                    ),
                    if (errorText != null) ...[
                      const SizedBox(height: 10),
                      Text(
                        errorText!,
                        style: const TextStyle(
                          color: AppColors.statusError,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: isSubmitting
                      ? null
                      : () => Navigator.pop(dialogContext),
                  child: const Text('Batal'),
                ),
                ElevatedButton(
                  onPressed: isSubmitting
                      ? null
                      : () async {
                          final currentPass = currentPassController.text;
                          final newPass = newPassController.text;
                          final confirmPass = confirmPassController.text;

                          if (currentPass.isEmpty) {
                            setDialogState(() {
                              errorText = 'Kata sandi saat ini wajib diisi.';
                            });
                            return;
                          }
                          if (newPass.length < 8) {
                            setDialogState(() {
                              errorText = 'Kata sandi baru minimal 8 karakter.';
                            });
                            return;
                          }
                          if (newPass != confirmPass) {
                            setDialogState(() {
                              errorText = 'Konfirmasi kata sandi tidak cocok.';
                            });
                            return;
                          }

                          final firebaseUser =
                              FirebaseAuth.instance.currentUser;
                          final userEmail = firebaseUser?.email ?? user.email;
                          if (firebaseUser == null || userEmail.isEmpty) {
                            setDialogState(() {
                              errorText =
                                  'Sesi autentikasi tidak ditemukan. Silakan login ulang.';
                            });
                            return;
                          }

                          setDialogState(() {
                            isSubmitting = true;
                            errorText = null;
                          });

                          try {
                            final credential = EmailAuthProvider.credential(
                              email: userEmail,
                              password: currentPass,
                            );
                            await firebaseUser
                                .reauthenticateWithCredential(credential);
                            await firebaseUser.updatePassword(newPass);

                            if (!dialogContext.mounted) return;
                            Navigator.pop(dialogContext);
                            if (!context.mounted) return;
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content:
                                    Text('Kata sandi berhasil diperbarui.'),
                                backgroundColor: AppColors.primary,
                              ),
                            );
                          } on FirebaseAuthException catch (e) {
                            setDialogState(() {
                              isSubmitting = false;
                              if (e.code == 'wrong-password' ||
                                  e.code == 'invalid-credential') {
                                errorText = 'Kata sandi saat ini salah.';
                              } else if (e.code == 'weak-password') {
                                errorText = 'Kata sandi baru terlalu lemah.';
                              } else {
                                errorText = e.message ??
                                    'Gagal memperbarui kata sandi.';
                              }
                            });
                          } catch (e) {
                            setDialogState(() {
                              isSubmitting = false;
                              errorText = 'Gagal memperbarui kata sandi: $e';
                            });
                          }
                        },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    foregroundColor: AppColors.white,
                  ),
                  child: isSubmitting
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: AppColors.white,
                          ),
                        )
                      : const Text('Simpan'),
                ),
              ],
            );
          },
        );
      },
    ).whenComplete(() {
      currentPassController.dispose();
      newPassController.dispose();
      confirmPassController.dispose();
    });
  }
}
