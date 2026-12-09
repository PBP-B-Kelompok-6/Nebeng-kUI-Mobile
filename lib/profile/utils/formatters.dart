/// Formatter kecil yang dipakai halaman Profil & Reward.
///
/// Tidak memakai package tambahan supaya hasilnya sama di Android, iOS,
/// Windows, dan web tanpa konfigurasi locale.
library;

const List<String> _shortMonths = <String>[
  'Jan',
  'Feb',
  'Mar',
  'Apr',
  'May',
  'Jun',
  'Jul',
  'Aug',
  'Sep',
  'Oct',
  'Nov',
  'Dec',
];

/// `5000` -> `Rp 5.000`.
String formatRupiah(num value) {
  final rounded = value.round();
  final digits = rounded.abs().toString();
  final buffer = StringBuffer();

  for (var index = 0; index < digits.length; index++) {
    if (index > 0 && (digits.length - index) % 3 == 0) {
      buffer.write('.');
    }
    buffer.write(digits[index]);
  }

  return '${rounded < 0 ? '-' : ''}Rp $buffer';
}

/// `0` -> `0 kg`, `1.5` -> `1.5 kg`.
String formatKilograms(num value) {
  if (value == value.roundToDouble()) {
    return '${value.toInt()} kg';
  }
  return '${value.toStringAsFixed(1)} kg';
}

/// `2026-12-07` -> `07 Dec 2026` (format yang dipakai desain).
String formatJoinedDate(DateTime? date) {
  if (date == null) return '-';
  final local = date.toLocal();
  final day = local.day.toString().padLeft(2, '0');
  final month = _shortMonths[local.month - 1];
  return '$day $month ${local.year}';
}

/// Inisial avatar: `Andrew Chandra` -> `AC`, `aduh` -> `AD`.
String initialsFromName(String name) {
  final words = name
      .trim()
      .split(RegExp(r'\s+'))
      .where((word) => word.isNotEmpty)
      .toList();

  if (words.isEmpty) return '?';
  if (words.length == 1) {
    final word = words.first.replaceAll(RegExp(r'[^A-Za-z0-9]'), '');
    if (word.isEmpty) return '?';
    return word.substring(0, word.length >= 2 ? 2 : 1).toUpperCase();
  }

  final first = words.first.substring(0, 1);
  final last = words.last.substring(0, 1);
  return '$first$last'.toUpperCase();
}
