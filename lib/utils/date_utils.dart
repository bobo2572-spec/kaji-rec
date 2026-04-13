/// 日付計算ロジックを集約。UIにもDBにも依存しない純粋Dart関数群。
abstract final class AppDateUtils {
  static const _weekdays = ['月', '火', '水', '木', '金', '土', '日'];

  /// DateTime → "YYYY-MM-DD" 文字列
  static String toDateString(DateTime date) {
    final m = date.month.toString().padLeft(2, '0');
    final d = date.day.toString().padLeft(2, '0');
    return '${date.year}-$m-$d';
  }

  /// DateTime → "2026年4月12日（日）" 表示用文字列
  static String toDisplayString(DateTime date) {
    final weekday = _weekdays[date.weekday - 1];
    return '${date.year}年${date.month}月${date.day}日（$weekday）';
  }

  /// 現在時刻を ISO8601 UTC 文字列で返す
  static String nowIso8601() => DateTime.now().toUtc().toIso8601String();

  /// 今日の日付（時刻なし）を返す
  static DateTime today() {
    final now = DateTime.now();
    return DateTime(now.year, now.month, now.day);
  }

  /// DateTime → "YYYY-MM" 文字列（月集計クエリ用）
  static String toYearMonthString(DateTime date) {
    final m = date.month.toString().padLeft(2, '0');
    return '${date.year}-$m';
  }

  /// DateTime → "2026年4月" 表示用文字列
  static String toMonthDisplayString(DateTime date) =>
      '${date.year}年${date.month}月';

  /// 月を加算／減算した DateTime を返す（日は1日固定）
  static DateTime addMonths(DateTime date, int months) {
    final total = date.month + months;
    final yearOffset = (total - 1) ~/ 12;
    final month = ((total - 1) % 12) + 1;
    return DateTime(date.year + yearOffset, month);
  }
}
