import 'package:flutter/material.dart';
import '../../../utils/app_colors.dart';

class StatusPill extends StatelessWidget {
  final String status;

  const StatusPill({
    super.key,
    required this.status,
  });

  @override
  Widget build(BuildContext context) {
    final normalized = status.trim().toLowerCase();

    Color bgColor;
    Color textColor;
    String displayLabel;

    switch (normalized) {
      case 'aman':
      case 'selesai':
      case 'diterima':
      case 'disetujui':
        bgColor = AppColors.statusSuccessBg;
        textColor = AppColors.statusSuccess;
        displayLabel = _capitalize(status);
        break;

      case 'habis':
      case 'ditolak':
      case 'dibatalkan':
        bgColor = AppColors.statusErrorBg;
        textColor = AppColors.statusError;
        displayLabel = _capitalize(status);
        break;

      case 'menipis':
      case 'menunggu':
      case 'diproses':
      case 'dikirim':
      default:
        bgColor = AppColors.statusWarningBg;
        textColor = AppColors.statusWarningText;
        displayLabel = _capitalize(status);
        break;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(100),
      ),
      child: Text(
        displayLabel,
        style: TextStyle(
          color: textColor,
          fontSize: 11,
          fontWeight: FontWeight.w600,
          height: 1.2,
        ),
      ),
    );
  }

  String _capitalize(String input) {
    if (input.isEmpty) return input;
    return input[0].toUpperCase() + input.substring(1);
  }
}

