import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import '../../../utils/app_colors.dart';

class BottomNavBar extends StatelessWidget {
  final int activeIndex;
  final ValueChanged<int> onTabSelected;

  const BottomNavBar({
    super.key,
    required this.activeIndex,
    required this.onTabSelected,
  });

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.of(context).padding.bottom;

    return Container(
      decoration: const BoxDecoration(
        color: AppColors.white,
        border: Border(
          top: BorderSide(
            color: AppColors.borderSubtle,
            width: 1.0,
          ),
        ),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 8, bottom: 4),
            child: Row(
              children: [
                _buildNavItem(
                  index: 0,
                  label: 'Beranda',
                  activeIcon: CupertinoIcons.house_fill,
                  inactiveIcon: CupertinoIcons.house,
                ),
                _buildNavItem(
                  index: 1,
                  label: 'Stok',
                  activeIcon: CupertinoIcons.cube_box_fill,
                  inactiveIcon: CupertinoIcons.cube_box,
                ),
                _buildNavItem(
                  index: 2,
                  label: 'Aktivitas',
                  activeIcon: CupertinoIcons.doc_text_fill,
                  inactiveIcon: CupertinoIcons.doc_text,
                ),
                _buildNavItem(
                  index: 3,
                  label: 'Profil',
                  activeIcon: CupertinoIcons.person_fill,
                  inactiveIcon: CupertinoIcons.person,
                ),
              ],
            ),
          ),

          // Apple iOS Home Indicator
          Container(
            width: 134,
            height: 5,
            margin: EdgeInsets.only(
              top: 6,
              bottom: bottomInset > 0 ? bottomInset : 8,
            ),
            decoration: BoxDecoration(
              color: AppColors.charcoal,
              borderRadius: BorderRadius.circular(3),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildNavItem({
    required int index,
    required String label,
    required IconData activeIcon,
    required IconData inactiveIcon,
  }) {
    final isActive = activeIndex == index;

    return Expanded(
      child: InkWell(
        onTap: () => onTabSelected(index),
        splashColor: Colors.transparent,
        highlightColor: Colors.transparent,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 4),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                isActive ? activeIcon : inactiveIcon,
                size: 21,
                color: isActive ? AppColors.evergreen : AppColors.mutedGray,
              ),
              const SizedBox(height: 4),
              Text(
                label,
                style: TextStyle(
                  color: isActive ? AppColors.evergreen : AppColors.mutedGray,
                  fontSize: 11,
                  fontWeight: isActive ? FontWeight.w600 : FontWeight.w400,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

