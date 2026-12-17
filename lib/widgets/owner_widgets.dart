import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../models/notification_model.dart';
import '../models/purchase_request_model.dart';
import '../screens/notifications/notifications_page.dart';
import '../services/notification_service.dart';
import '../utils/app_colors.dart';
import '../utils/app_formatters.dart';
import '../utils/stock_status.dart';

// ======================================================
// Warna dan ikon berdasarkan status/kategori
// ======================================================

Color stockStatusColor(StockStatus status) {
  switch (status) {
    case StockStatus.aman:
      return AppColors.ownerSuccess;
    case StockStatus.menipis:
      return AppColors.ownerWarning;
    case StockStatus.habis:
      return AppColors.ownerDanger;
  }
}

Color stockStatusBackground(StockStatus status) {
  switch (status) {
    case StockStatus.aman:
      return AppColors.ownerSuccessBg;
    case StockStatus.menipis:
      return AppColors.ownerWarningBg;
    case StockStatus.habis:
      return AppColors.ownerDangerBg;
  }
}

IconData iconForCategory(String category, String itemType) {
  switch (category.toLowerCase()) {
    case 'coffee':
      return Icons.coffee_outlined;
    case 'dairy':
      return Icons.local_cafe_outlined;
    case 'syrup':
    case 'sweetener':
      return Icons.water_drop_outlined;
    case 'powder':
    case 'tea':
    case 'seasoning':
      return Icons.spa_outlined;
    case 'water':
      return Icons.ac_unit;
    case 'fruit':
      return Icons.eco_outlined;
    case 'food & pastry':
      return Icons.bakery_dining_outlined;
  }

  return itemType == 'finished_good'
      ? Icons.bakery_dining_outlined
      : Icons.inventory_2_outlined;
}

// ======================================================
// Theme lokal Owner (Inter, latar putih).
// Theme global aplikasi tidak diubah.
// ======================================================

class OwnerTheme extends StatelessWidget {
  const OwnerTheme({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Theme(
      data: ThemeData(
        useMaterial3: true,
        fontFamily: 'Inter',
        scaffoldBackgroundColor: Colors.white,
        colorScheme: ColorScheme.fromSeed(
          seedColor: AppColors.ownerPrimary,
          brightness: Brightness.light,
        ),
      ),
      child: child,
    );
  }
}

// ======================================================
// Header, judul, dan chip tanggal
// ======================================================

class OwnerHeader extends StatelessWidget {
  const OwnerHeader({
    super.key,
    this.onOpenReference,
  });

  final void Function(NotificationModel notification)? onOpenReference;

  @override
  Widget build(BuildContext context) {
    final uid = FirebaseAuth.instance.currentUser?.uid ?? '';
    final notificationService = NotificationService();

    return Container(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 12),
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(
          bottom: BorderSide(color: AppColors.ownerBorder),
        ),
      ),
      child: Row(
        children: [
          Image.asset(
            'assets/images/nutrack_logo.png',
            height: 28,
            errorBuilder: (context, error, stackTrace) {
              return const Text(
                'Nutrack',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w700,
                  color: AppColors.ownerText,
                ),
              );
            },
          ),
          const Spacer(),
          StreamBuilder<int>(
            stream: notificationService.getUnreadCount(uid),
            builder: (context, snapshot) {
              final unreadCount = snapshot.data ?? 0;
              return InkWell(
                borderRadius: BorderRadius.circular(20),
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => NotificationsPage(
                        userRole: 'owner',
                        onOpenReference: onOpenReference,
                      ),
                    ),
                  );
                },
                child: Padding(
                  padding: const EdgeInsets.all(4),
                  child: Stack(
                    clipBehavior: Clip.none,
                    children: [
                      const Icon(
                        Icons.notifications_none_rounded,
                        size: 26,
                        color: AppColors.ownerText,
                      ),
                      if (unreadCount > 0)
                        Positioned(
                          top: -4,
                          right: -4,
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 4,
                              vertical: 1,
                            ),
                            constraints: const BoxConstraints(
                              minWidth: 16,
                              minHeight: 16,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.statusError,
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(
                                color: Colors.white,
                                width: 1.5,
                              ),
                            ),
                            child: Center(
                              child: Text(
                                unreadCount > 99 ? '99+' : '$unreadCount',
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 9,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}

class OwnerSubHeader extends StatelessWidget {
  const OwnerSubHeader({
    super.key,
    required this.title,
    this.centerTitle = true,
    this.trailing,
  });

  final String title;
  final bool centerTitle;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final titleText = Text(
      title,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: const TextStyle(
        fontSize: 17,
        fontWeight: FontWeight.w700,
        color: AppColors.ownerText,
      ),
    );

    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 8, 16, 8),
      child: Row(
        children: [
          IconButton(
            onPressed: () => Navigator.maybePop(context),
            icon: const Icon(
              Icons.arrow_back_ios_new_rounded,
              size: 20,
              color: AppColors.ownerText,
            ),
          ),
          Expanded(
            child: centerTitle ? Center(child: titleText) : titleText,
          ),
          trailing ?? const SizedBox(width: 40),
        ],
      ),
    );
  }
}

class OwnerPageTitle extends StatelessWidget {
  const OwnerPageTitle({super.key, required this.title});

  final String title;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Text(
            title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.w700,
              color: AppColors.ownerText,
            ),
          ),
        ),
        const SizedBox(width: 8),
        const OwnerDateChip(),
      ],
    );
  }
}

class OwnerDateChip extends StatelessWidget {
  const OwnerDateChip({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: AppColors.ownerSurface,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(
            Icons.calendar_today_outlined,
            size: 18,
            color: AppColors.ownerText,
          ),
          const SizedBox(width: 6),
          Text(
            AppFormatters.date(DateTime.now()),
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w500,
              color: AppColors.ownerText,
            ),
          ),
        ],
      ),
    );
  }
}

// ======================================================
// Kartu, badge, ikon
// ======================================================

class OwnerCard extends StatelessWidget {
  const OwnerCard({
    super.key,
    required this.child,
    this.padding = EdgeInsets.zero,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: padding,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.ownerBorder),
      ),
      child: child,
    );
  }
}

class OwnerTextBadge extends StatelessWidget {
  const OwnerTextBadge({
    super.key,
    required this.label,
    required this.foreground,
    required this.background,
    this.fontSize = 10,
  });

  final String label;
  final Color foreground;
  final Color background;
  final double fontSize;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(4),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: fontSize,
          fontWeight: FontWeight.w600,
          color: foreground,
        ),
      ),
    );
  }
}

class OwnerStatusBadge extends StatelessWidget {
  const OwnerStatusBadge({super.key, required this.status});

  final StockStatus status;

  @override
  Widget build(BuildContext context) {
    return OwnerTextBadge(
      label: status.label,
      foreground: stockStatusColor(status),
      background: stockStatusBackground(status),
    );
  }
}

class OwnerRequestStatusBadge extends StatelessWidget {
  const OwnerRequestStatusBadge({super.key, required this.request});

  final PurchaseRequestModel request;

  @override
  Widget build(BuildContext context) {
    if (request.isApproved) {
      return const OwnerTextBadge(
        label: 'Disetujui',
        foreground: AppColors.ownerSuccess,
        background: AppColors.ownerSuccessBg,
      );
    }

    if (request.isReceived) {
      return const OwnerTextBadge(
        label: 'Diterima',
        foreground: AppColors.ownerSuccess,
        background: AppColors.ownerSuccessBg,
      );
    }

    if (request.isRejected) {
      return const OwnerTextBadge(
        label: 'Ditolak',
        foreground: AppColors.ownerDanger,
        background: AppColors.ownerDangerBg,
      );
    }

    return const OwnerTextBadge(
      label: 'Menunggu',
      foreground: AppColors.ownerNeutralBadgeText,
      background: AppColors.ownerNeutralBadgeBg,
    );
  }
}

class OwnerItemIcon extends StatelessWidget {
  const OwnerItemIcon({
    super.key,
    required this.icon,
    this.status = StockStatus.aman,
    this.size = 36,
    this.foreground,
    this.background,
  });

  final IconData icon;
  final StockStatus status;
  final double size;
  final Color? foreground;
  final Color? background;

  @override
  Widget build(BuildContext context) {
    Color defaultForeground;
    Color defaultBackground;

    switch (status) {
      case StockStatus.aman:
        defaultForeground = AppColors.ownerPrimary;
        defaultBackground = AppColors.ownerIconBg;
        break;
      case StockStatus.menipis:
        defaultForeground = AppColors.ownerWarning;
        defaultBackground = AppColors.ownerWarningBg;
        break;
      case StockStatus.habis:
        defaultForeground = AppColors.ownerDanger;
        defaultBackground = AppColors.ownerDangerBg;
        break;
    }

    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: background ?? defaultBackground,
        borderRadius: BorderRadius.circular(size >= 52 ? 14 : 10),
      ),
      child: Icon(
        icon,
        size: size * 0.5,
        color: foreground ?? defaultForeground,
      ),
    );
  }
}

// ======================================================
// Section header, tombol, state
// ======================================================

class OwnerSectionHeader extends StatelessWidget {
  const OwnerSectionHeader({
    super.key,
    required this.title,
    this.countLabel,
    this.showDot = false,
    this.actionLabel,
    this.onAction,
  });

  final String title;
  final String? countLabel;
  final bool showDot;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Text(
          title,
          style: const TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w600,
            color: AppColors.ownerText,
          ),
        ),
        if (countLabel != null) ...[
          const SizedBox(width: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
            decoration: BoxDecoration(
              color: AppColors.ownerSurface,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Text(
              countLabel!,
              style: const TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w500,
                color: AppColors.ownerMuted,
              ),
            ),
          ),
        ],
        if (showDot) ...[
          const SizedBox(width: 8),
          Container(
            width: 7,
            height: 7,
            decoration: const BoxDecoration(
              color: AppColors.ownerDanger,
              shape: BoxShape.circle,
            ),
          ),
        ],
        const Spacer(),
        if (actionLabel != null)
          InkWell(
            onTap: onAction,
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: Text(
                actionLabel!,
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                  color: AppColors.ownerPrimary,
                ),
              ),
            ),
          ),
      ],
    );
  }
}

class OwnerPrimaryButton extends StatelessWidget {
  const OwnerPrimaryButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.isLoading = false,
    this.trailingIcon,
    this.height = 48,
  });

  final String label;
  final VoidCallback? onPressed;
  final bool isLoading;
  final IconData? trailingIcon;
  final double height;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      height: height,
      child: ElevatedButton(
        onPressed: isLoading ? null : onPressed,
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.ownerPrimary,
          foregroundColor: Colors.white,
          disabledBackgroundColor: AppColors.ownerPrimaryDisabled,
          disabledForegroundColor: Colors.white,
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
        child: isLoading
            ? const SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: Colors.white,
                ),
              )
            : Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    label,
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  if (trailingIcon != null) ...[
                    const SizedBox(width: 8),
                    Icon(trailingIcon, size: 18),
                  ],
                ],
              ),
      ),
    );
  }
}

class OwnerStateMessage extends StatelessWidget {
  const OwnerStateMessage({
    super.key,
    required this.icon,
    required this.message,
    this.actionLabel,
    this.onAction,
  });

  final IconData icon;
  final String message;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 40, color: AppColors.ownerMuted),
            const SizedBox(height: 12),
            Text(
              message,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 14,
                color: AppColors.ownerMuted,
              ),
            ),
            if (actionLabel != null) ...[
              const SizedBox(height: 12),
              TextButton(
                onPressed: onAction,
                child: Text(
                  actionLabel!,
                  style: const TextStyle(
                    fontWeight: FontWeight.w600,
                    color: AppColors.ownerPrimary,
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class OwnerLoading extends StatelessWidget {
  const OwnerLoading({super.key});

  @override
  Widget build(BuildContext context) {
    return const Center(
      child: CircularProgressIndicator(color: AppColors.ownerPrimary),
    );
  }
}

// ======================================================
// Kartu pengajuan pembelian (Beranda dan Daftar Pengajuan)
// ======================================================

class OwnerRequestCard extends StatelessWidget {
  const OwnerRequestCard({
    super.key,
    required this.request,
    required this.onOpen,
  });

  final PurchaseRequestModel request;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    return OwnerCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          Row(
            children: [
              const OwnerItemIcon(icon: Icons.shopping_cart_outlined),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            request.itemName,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w700,
                              color: AppColors.ownerText,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        OwnerRequestStatusBadge(request: request),
                      ],
                    ),
                    const SizedBox(height: 3),
                    Text(
                      request.createdAt == null
                          ? '-'
                          : AppFormatters.date(request.createdAt!),
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.ownerMuted,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Text(
                AppFormatters.quantity(request.quantity, request.unit),
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  color: AppColors.ownerText,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          OwnerPrimaryButton(
            label: 'Lihat Pengajuan',
            trailingIcon: Icons.arrow_forward,
            height: 44,
            onPressed: onOpen,
          ),
        ],
      ),
    );
  }
}

// ======================================================
// Navigasi bawah
// ======================================================

class _NavItem {
  final String label;
  final IconData icon;
  final IconData activeIcon;

  const _NavItem(this.label, this.icon, this.activeIcon);
}

class OwnerBottomNav extends StatelessWidget {
  const OwnerBottomNav({
    super.key,
    required this.currentIndex,
    required this.onTap,
  });

  final int currentIndex;
  final ValueChanged<int> onTap;

  static const List<_NavItem> _items = [
    _NavItem('Beranda', Icons.home_outlined, Icons.home_rounded),
    _NavItem('Stok', Icons.inventory_2_outlined, Icons.inventory_2),
    _NavItem('Profil', Icons.person_outline, Icons.person),
  ];

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(
          top: BorderSide(color: AppColors.ownerBorder),
        ),
      ),
      child: SafeArea(
        top: false,
        child: Row(
          children: List.generate(_items.length, (index) {
            final item = _items[index];
            final selected = index == currentIndex;
            final color =
                selected ? AppColors.ownerPrimary : AppColors.ownerMuted;

            return Expanded(
              child: InkWell(
                onTap: () => onTap(index),
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 10),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        selected ? item.activeIcon : item.icon,
                        size: 26,
                        color: color,
                      ),
                      const SizedBox(height: 3),
                      Text(
                        item.label,
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight:
                              selected ? FontWeight.w700 : FontWeight.w500,
                          color: color,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          }),
        ),
      ),
    );
  }
}

// ======================================================
// Dialog konfirmasi (Logout dan lainnya)
// ======================================================

Future<bool> showOwnerConfirmDialog(
  BuildContext context, {
  required String title,
  required String message,
  required String confirmLabel,
  bool destructive = false,
  String cancelLabel = 'Batal',
}) async {
  final result = await showDialog<bool>(
    context: context,
    builder: (dialogContext) {
      return Dialog(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.transparent,
        insetPadding: const EdgeInsets.symmetric(horizontal: 24),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
        ),
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                title,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w700,
                  color: AppColors.ownerText,
                ),
              ),
              const SizedBox(height: 12),
              Text(
                message,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 14,
                  color: AppColors.ownerText,
                ),
              ),
              const SizedBox(height: 20),
              SizedBox(
                width: double.infinity,
                height: 48,
                child: ElevatedButton(
                  onPressed: () => Navigator.pop(dialogContext, true),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: destructive
                        ? AppColors.ownerDanger
                        : AppColors.ownerPrimary,
                    foregroundColor: Colors.white,
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  child: Text(
                    confirmLabel,
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 10),
              SizedBox(
                width: double.infinity,
                height: 48,
                child: TextButton(
                  onPressed: () => Navigator.pop(dialogContext, false),
                  style: TextButton.styleFrom(
                    backgroundColor: AppColors.ownerSurface,
                    foregroundColor: AppColors.ownerPrimary,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  child: Text(
                    cancelLabel,
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      );
    },
  );

  return result == true;
}