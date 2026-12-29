/// How values are written across the app.
class Fmt {
  static const _months = [
    'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', //
    'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
  ];

  /// 1 Dec 2026
  static String date(DateTime? d) {
    if (d == null) return '';
    final l = d.toLocal();
    return '${l.day} ${_months[l.month - 1]} ${l.year}';
  }

  /// 1 Dec 2026, 3:30 pm
  static String dateTime(DateTime? d) {
    if (d == null) return '';
    final l = d.toLocal();
    final hour = l.hour % 12 == 0 ? 12 : l.hour % 12;
    return '${date(d)}, $hour:${l.minute.toString().padLeft(2, '0')} '
        '${l.hour < 12 ? 'am' : 'pm'}';
  }

  /// Today / Yesterday / 1 Dec 2026
  static String day(DateTime? d) {
    if (d == null) return '';
    final l = d.toLocal(), n = DateTime.now();
    final days = DateTime.utc(n.year, n.month, n.day)
        .difference(DateTime.utc(l.year, l.month, l.day))
        .inDays;
    if (days == 0) return 'Today';
    if (days == 1) return 'Yesterday';
    return date(d);
  }

  /// 5 min ago / 3 hr ago / Yesterday / 1 Dec 2026
  static String ago(DateTime? d) {
    if (d == null) return '';
    final gap = DateTime.now().difference(d);
    if (gap.isNegative) return day(d);
    if (gap.inMinutes < 1) return 'Just now';
    if (gap.inMinutes < 60) return '${gap.inMinutes} min ago';
    if (gap.inHours < 24) return '${gap.inHours} hr ago';
    return day(d);
  }

  /// Indian grouping: 123456 → 1,23,456. Keeps paise only when present.
  static String number(num v) {
    final negative = v < 0;
    final fixed = v.abs().toStringAsFixed(2);
    final paise = fixed.substring(fixed.length - 2);
    var s = fixed.substring(0, fixed.length - 3);
    if (s.length > 3) {
      final tail = s.substring(s.length - 3);
      final head = s
          .substring(0, s.length - 3)
          .replaceAllMapped(RegExp(r'(\d)(?=(\d\d)+$)'), (m) => '${m[1]},');
      s = '$head,$tail';
    }
    return '${negative ? '-' : ''}$s${paise == '00' ? '' : '.$paise'}';
  }

  /// ₹1,500. Text the server sends that isn't a number is kept as it is.
  static String rupees(Object? v) {
    final n = num.tryParse('${v ?? ''}'.trim());
    return n == null ? '₹${v ?? 0}' : '₹${number(n)}';
  }

  /// "Lucknow, Lucknow, UP" + "UP" → "Lucknow, UP"
  static String place(String location, [String state = '']) {
    final parts = <String>[];
    for (final seg in '$location,$state'.split(',')) {
      final s = seg.trim();
      if (s.isNotEmpty &&
          s != 'null' &&
          // Skips repeats, including "Uttar Pradesh" after "Uttar Pradesh 226010".
          !parts.any(
              (p) => '${p.toLowerCase()} '.startsWith('${s.toLowerCase()} '))) {
        parts.add(s);
      }
    }
    return parts.join(', ');
  }

  /// Non-empty parts joined with a dot.
  static String join(Iterable<String?> parts) => parts
      .map((p) => (p ?? '').trim())
      .where((p) => p.isNotEmpty && p != 'null' && p != '—')
      .join(' · ');

  /// Each word capitalised.
  static String title(String s) => s
      .trim()
      .split(RegExp(r'\s+'))
      .where((w) => w.isNotEmpty)
      .map((w) => w[0].toUpperCase() + w.substring(1))
      .join(' ');
}

/// The first real name in [names]. Skips blanks and the placeholders the
/// server gives accounts without a name.
String pickName(Iterable<String?> names, {required String fallback}) {
  const generic = {'', 'user', 'student', 'tutor', 'urban user', 'null'};
  for (final n in names) {
    final t = (n ?? '').trim();
    if (!generic.contains(t.toLowerCase())) return t;
  }
  return fallback;
}
