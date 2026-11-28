/// Business-wide constants for Al-Ruya.
class AppConfig {
  AppConfig._();

  static const String appName = 'الرؤية';

  /// The system starts on 19/11/2026: no operation may be dated earlier.
  static final DateTime openingDate = DateTime(2026, 11, 19);
  static const String openingDateIso = '2026-11-19';

  /// Every stock line lives in the main warehouse for now. Cars and fridges
  /// (and their counts) come later from the client.
  static const int mainWarehouseId = 1;

  /// Custody has no driver accounts yet; the record keeps the person's name.
  static const int custodyHolderUserId = 1;

  /// Today, never before the opening date.
  static DateTime defaultOperationDate() {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    return today.isBefore(openingDate) ? openingDate : today;
  }

  static String isoDate(DateTime d) =>
      '${d.year.toString().padLeft(4, '0')}-'
      '${d.month.toString().padLeft(2, '0')}-'
      '${d.day.toString().padLeft(2, '0')}';

  /// 2026-11-19 -> 19/11/2026
  static String displayDate(String iso) {
    if (iso.length < 10) return iso;
    return '${iso.substring(8, 10)}/${iso.substring(5, 7)}/${iso.substring(0, 4)}';
  }
}
