import '../../utils/date_utils.dart';

/// ロック判定ロジック。UIにもDBにも依存しない純粋Dart関数。
/// テスト容易性のため static メソッドで実装。
abstract final class LockUseCase {
  /// 判定式：(今日 - 記録日) > 3日 なら編集不可（ロック）。
  /// 今日＝0日前、昨日＝1日前、3日前まで編集可。4日前以上はロック。
  static bool isLocked(String recordDate) {
    final todayMidnight = AppDateUtils.today();
    final record = DateTime.parse(recordDate);
    final recordMidnight = DateTime(record.year, record.month, record.day);
    return todayMidnight.difference(recordMidnight).inDays > 3;
  }

  /// 未来日付かどうか（記録不可）
  static bool isFuture(String recordDate) {
    final todayMidnight = AppDateUtils.today();
    final record = DateTime.parse(recordDate);
    final recordMidnight = DateTime(record.year, record.month, record.day);
    return recordMidnight.isAfter(todayMidnight);
  }
}
