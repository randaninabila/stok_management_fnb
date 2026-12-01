import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import '../../models/user_model.dart';
import '../../services/auth_service.dart';
import '../../utils/app_colors.dart';
import 'widgets/status_pill.dart';

class KitchenProfilePage extends StatelessWidget {
  final UserModel user;

  const KitchenProfilePage({
    super.key,
    required this.user,
  });

  String _getInitials(String name) {
    final parts = name.trim().split(' ').where((p) => p.isNotEmpty).toList();
    if (parts.isEmpty) return 'SD';
    if (parts.length == 1) {
      return parts.first.substring(0, parts.first.length >= 2 ? 2 : 1).toUpperCase();
    }
    return '${parts.first[0]}${parts.last[0]}'.toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    final initials = _getInitials(user.name);

    return Scaffold(
      backgroundColor: AppColors.white,
      body: SafeArea(
        top: false,
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // 1. Page Header (Judul)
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
              const SizedBox(height: 20),

              // 2. Profile Avatar & Info (.profile di Figma)
              Center(
                child: Column(
                  children: [
                    Container(
                      width: 72,
                      height: 72,
                      decoration: const BoxDecoration(
                        color: AppColors.sageTint,
                        shape: BoxShape.circle,
                      ),
                      child: Center(
                        child: Text(
                          initials,
                          style: const TextStyle(
                            color: AppColors.primary,
                            fontSize: 22,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      user.name.trim().isNotEmpty ? user.name : 'Staf Dapur',
                      style: const TextStyle(
                        color: AppColors.charcoal,
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      user.email.trim().isNotEmpty ? user.email : '-',
                      style: const TextStyle(
                        color: AppColors.subtleText,
                        fontSize: 13,
                      ),
                    ),
                    const SizedBox(height: 10),
                    const StatusPill(status: 'Staf Dapur'),
                  ],
                ),
              ),
              const SizedBox(height: 28),

              // 3. Detail Card (.detail-card di Figma)
              Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: AppColors.mistGray,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Column(
                  children: [
                    _buildDetailRow('Peran', 'Staf Dapur'),
                    const Divider(color: AppColors.borderSoft, height: 20),
                    _buildDetailRow('Lokasi', 'Dapur Utama'),
                    const Divider(color: AppColors.borderSoft, height: 20),
                    _buildDetailRow('Status Akun', user.isActive ? 'Aktif' : 'Nonaktif'),
                  ],
                ),
              ),
              const SizedBox(height: 18),

              // 4. Menu Actions (Ubah Kata Sandi)
              InkWell(
                onTap: () => _showChangePasswordDialog(context),
                borderRadius: BorderRadius.circular(16),
                child: Container(
                  constraints: const BoxConstraints(minHeight: 74),
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: AppColors.mistGray,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: const Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Ubah Kata Sandi',
                              style: TextStyle(
                                color: AppColors.charcoal,
                                fontSize: 16,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            SizedBox(height: 4),
                            Text(
                              'Perbarui keamanan akun Anda',
                              style: TextStyle(
                                color: AppColors.subtleText,
                                fontSize: 12,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Icon(
                        CupertinoIcons.chevron_right,
                        color: AppColors.mutedGray,
                        size: 18,
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 24),

              // 5. Tombol Keluar (.danger-outline di Figma)
              SizedBox(
                width: double.infinity,
                height: 50,
                child: OutlinedButton(
                  onPressed: () => _handleLogout(context),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.statusError,
                    side: const BorderSide(
                      color: AppColors.statusError,
                      width: 1,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  child: const Text(
                    'Keluar',
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildDetailRow(String label, String value) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: const TextStyle(
            color: AppColors.subtleText,
            fontSize: 14,
          ),
        ),
        Text(
          value,
          style: const TextStyle(
            color: AppColors.charcoal,
            fontSize: 14,
            fontWeight: FontWeight.bold,
          ),
        ),
      ],
    );
  }

  void _showChangePasswordDialog(BuildContext context) {
    final currentPassController = TextEditingController();
    final newPassController = TextEditingController();
    final confirmPassController = TextEditingController();
    String? errorText;
    bool isSubmitting = false;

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
                      decoration: InputDecoration(
                        labelText: 'Kata sandi saat ini',
                        filled: true,
                        fillColor: AppColors.mistGray,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(10),
                          borderSide: BorderSide.none,
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: newPassController,
                      obscureText: true,
                      decoration: InputDecoration(
                        labelText: 'Kata sandi baru (min 8 karakter)',
                        filled: true,
                        fillColor: AppColors.mistGray,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(10),
                          borderSide: BorderSide.none,
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: confirmPassController,
                      obscureText: true,
                      decoration: InputDecoration(
                        labelText: 'Konfirmasi kata sandi baru',
                        filled: true,
                        fillColor: AppColors.mistGray,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(10),
                          borderSide: BorderSide.none,
                        ),
                      ),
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

                          final firebaseUser = FirebaseAuth.instance.currentUser;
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
                                content: Text('Kata sandi berhasil diperbarui.'),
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
                                errorText =
                                    e.message ?? 'Gagal memperbarui kata sandi.';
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
                      ? const CupertinoActivityIndicator(color: AppColors.white)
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

  void _handleLogout(BuildContext context) {
    showDialog(
      context: context,
      builder: (context) {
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
              onPressed: () => Navigator.pop(context),
              child: const Text('Batal'),
            ),
            ElevatedButton(
              onPressed: () async {
                Navigator.pop(context);
                await AuthService().logout();
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.statusError,
                foregroundColor: AppColors.white,
              ),
              child: const Text('Keluar'),
            ),
          ],
        );
      },
    );
  }
}
