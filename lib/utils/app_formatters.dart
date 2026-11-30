// Format tanggal, angka, dan jumlah stok dalam bahasa Indonesia.
class AppFormatters {
  AppFormatters._();

  static const List<String> _months = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'Mei',
    'Jun',
    'Jul',
    'Agu',
    'Sep',
    'Okt',
    'Nov',
    'Des',
  ];

  static String _two(int value) => value.toString().padLeft(2, '0');

  // Contoh: 7 Mei 2026
  static String date(DateTime value) {
    return '${value.day} ${_months[value.month - 1]} ${value.year}';
  }

  // Contoh: 09:20
  static String time(DateTime value) {
    return '${_two(value.hour)}:${_two(value.minute)}';
  }

  // Contoh: 7 Mei 2026, 09:20
  static String dateTime(DateTime? value) {
    if (value == null) return '-';
    return '${date(value)}, ${time(value)}';
  }

  // Contoh: "Hari ini, 09:20" atau "3 Nov 2026"
  static String requestDate(DateTime? value) {
    if (value == null) return '-';

    final now = DateTime.now();
    final isToday = value.year == now.year &&
        value.month == now.month &&
        value.day == now.day;

    return isToday ? 'Hari ini, ${time(value)}' : date(value);
  }

  static String greeting([DateTime? now]) {
    final hour = (now ?? DateTime.now()).hour;

    if (hour < 11) return 'Selamat pagi';
    if (hour < 15) return 'Selamat siang';
    if (hour < 18) return 'Selamat sore';
    return 'Selamat malam';
  }

  // Angka gaya Indonesia: 1.250,5
  static String number(double value) {
    if (!value.isFinite) return '0';

    final rounded = (value * 100).round() / 100;
    final isWhole = rounded == rounded.roundToDouble();
    final fixed =
        isWhole ? rounded.toStringAsFixed(0) : rounded.toStringAsFixed(2);

    final parts = fixed.split('.');
    final isNegative = parts[0].startsWith('-');
    final digits = isNegative ? parts[0].substring(1) : parts[0];

    final buffer = StringBuffer();
    for (var i = 0; i < digits.length; i++) {
      if (i > 0 && (digits.length - i) % 3 == 0) {
        buffer.write('.');
      }
      buffer.write(digits[i]);
    }

    var result = buffer.toString();

    if (parts.length > 1) {
      var decimals = parts[1];
      while (decimals.endsWith('0')) {
        decimals = decimals.substring(0, decimals.length - 1);
      }
      if (decimals.isNotEmpty) {
        result = '$result,$decimals';
      }
    }

    return isNegative ? '-$result' : result;
  }

  // Contoh: 8.000 gram
  static String quantity(double value, String unit) {
    final trimmedUnit = unit.trim();
    if (trimmedUnit.isEmpty) return number(value);
    return '${number(value)} $trimmedUnit';
  }
}