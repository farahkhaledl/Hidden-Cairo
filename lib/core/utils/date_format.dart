/// Tiny date helpers (avoids adding `intl` for two strings).
abstract final class HcDateFormat {
  static const _months = [
    'January',
    'February',
    'March',
    'April',
    'May',
    'June',
    'July',
    'August',
    'September',
    'October',
    'November',
    'December',
  ];

  /// "March 2026"
  static String monthYear(DateTime d) => '${_months[d.month - 1]} ${d.year}';

  /// "14 March 2026"
  static String long(DateTime d) =>
      '${d.day} ${_months[d.month - 1]} ${d.year}';
}
