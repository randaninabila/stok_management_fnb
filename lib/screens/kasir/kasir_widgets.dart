import 'package:flutter/material.dart';

import '../../utils/app_colors.dart';
import '../../widgets/nutrack_logo.dart';
import 'kasir_theme.dart';

class KasirAddButton extends StatelessWidget {
  final VoidCallback onPressed;

  const KasirAddButton({super.key, required this.onPressed});

  @override
  Widget build(BuildContext context) {
    return ElevatedButton(
      onPressed: onPressed,
      style: ElevatedButton.styleFrom(
        minimumSize: const Size(92, 40),
        elevation: 0,
      ),
      child: const Text('Tambah'),
    );
  }
}

class KasirQtyStepper extends StatelessWidget {
  final int quantity;
  final VoidCallback onAdd;
  final VoidCallback onRemove;
  final double size;

  const KasirQtyStepper({
    super.key,
    this.size = 40,
    required this.quantity,
    required this.onAdd,
    required this.onRemove,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        _StepButton(icon: Icons.remove, size: size, onTap: onRemove),
        SizedBox(
          width: 36,
          child: Text(
            '$quantity',
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: KasirColors.textDark,
            ),
          ),
        ),
        _StepButton(icon: Icons.add, size: size, onTap: onAdd),
      ],
    );
  }
}

class _StepButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;
  final double size;

  const _StepButton({
    required this.icon,
    required this.onTap,
    this.size = 40,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: KasirColors.chipBg,
      borderRadius: BorderRadius.circular(8),
      child: InkWell(
        borderRadius: BorderRadius.circular(8),
        onTap: onTap,
        child: SizedBox(
          width: size,
          height: size,
          child: Icon(icon, size: 20, color: KasirColors.textDark),
        ),
      ),
    );
  }
}

// Header kasir: logo + "Nutrack", lonceng notifikasi (opsional), garis bawah tipis.
class KasirHeader extends StatelessWidget {
  final bool showNotifications;
  final VoidCallback? onNotificationsPressed;

  const KasirHeader({
    super.key,
    this.showNotifications = false,
    this.onNotificationsPressed,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 56,
      padding: const EdgeInsets.symmetric(horizontal: 20),
      decoration: const BoxDecoration(
        color: AppColors.white,
        border: Border(
          bottom: BorderSide(color: AppColors.borderLight, width: 1),
        ),
      ),
      child: Row(
        children: [
          const NuTrackLogoMark(width: 30),
          const SizedBox(width: 8),
          const Text(
            'Nutrack',
            style: TextStyle(
              color: AppColors.charcoal,
              fontSize: 18,
              fontWeight: FontWeight.bold,
              letterSpacing: -0.3,
            ),
          ),
          const Spacer(),
          if (showNotifications)
            IconButton(
              tooltip: 'Notifikasi',
              onPressed: onNotificationsPressed,
              icon: const Icon(
                Icons.notifications_none,
                color: AppColors.charcoal,
              ),
            ),
        ],
      ),
    );
  }
}

// Label status pesanan (Menunggu / Diproses / Selesai / Dibatalkan).
class KasirStatusPill extends StatelessWidget {
  final String status;

  const KasirStatusPill({super.key, required this.status});

  (Color, Color) _colors() {
    switch (status) {
      case 'selesai':
        return (AppColors.statusSuccessBg, AppColors.statusSuccess);
      case 'diproses':
        return (AppColors.statusWarningBg, AppColors.statusWarningText);
      case 'dibatalkan':
        return (
          AppColors.ownerNeutralBadgeBg,
          AppColors.ownerNeutralBadgeText,
        );
      default: // menunggu
        return (AppColors.statusErrorBg, AppColors.statusError);
    }
  }

  @override
  Widget build(BuildContext context) {
    final (bg, fg) = _colors();
    final label = status.isEmpty
        ? status
        : '${status[0].toUpperCase()}${status.substring(1)}';

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: fg,
          fontSize: 12,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}
