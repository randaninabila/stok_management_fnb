import 'package:flutter/material.dart';

class KasirColors {
  static const green = Color(0xFF245A44);
  static const border = Color(0xFFE5E7EB);
  static const textDark = Color(0xFF1F2937);
  static const textMuted = Color(0xFF6B7280);
  static const chipBg = Color(0xFFF3F4F6);
}

// 25000 -> "25.000"
String formatRupiah(num value) {
  final text = value.round().toString();
  final buffer = StringBuffer();
  for (var i = 0; i < text.length; i++) {
    if (i > 0 && (text.length - i) % 3 == 0) buffer.write('.');
    buffer.write(text[i]);
  }
  return buffer.toString();
}

// Tema terang khusus halaman kasir, supaya tidak tergantung tema global.
ThemeData kasirTheme() {
  return ThemeData(
    useMaterial3: true,
    fontFamily: 'Inter',
    colorScheme: ColorScheme.fromSeed(
      seedColor: KasirColors.green,
      primary: KasirColors.green,
      brightness: Brightness.light,
    ),
    scaffoldBackgroundColor: Colors.white,
    appBarTheme: const AppBarTheme(
      backgroundColor: Colors.white,
      foregroundColor: KasirColors.textDark,
      elevation: 0,
      scrolledUnderElevation: 0,
    ),
    elevatedButtonTheme: ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(
        backgroundColor: KasirColors.green,
        foregroundColor: Colors.white,
        disabledBackgroundColor: KasirColors.border,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(8),
        ),
        textStyle: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
      ),
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: Colors.white,
      indicatorColor: Colors.transparent,
      labelTextStyle: WidgetStateProperty.resolveWith((states) {
        final selected = states.contains(WidgetState.selected);
        return TextStyle(
          fontSize: 12,
          fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
          color: selected ? KasirColors.green : KasirColors.textMuted,
        );
      }),
    ),
  );
}

// "ORD-003" -> "#ORD-003"
String formatOrderLabel(String orderNumber) {
  return orderNumber.startsWith('#') ? orderNumber : '#$orderNumber';
}

// 2 Nov 2026 · 09.10
String formatOrderDateTime(DateTime? date) {
  if (date == null) return '-';
  const months = [
    'Jan', 'Feb', 'Mar', 'Apr', 'Mei', 'Jun',
    'Jul', 'Agu', 'Sep', 'Okt', 'Nov', 'Des',
  ];
  final d = date.toLocal();
  String two(int n) => n.toString().padLeft(2, '0');
  return '${d.day} ${months[d.month - 1]} ${d.year} · ${two(d.hour)}.${two(d.minute)}';
}
