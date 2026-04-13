import '../models/record.dart';

abstract interface class IRecordRepository {
  /// 記録を追加。idempotency_key のUNIQUE制約で重複を防ぐ。
  Future<void> addRecord(Record record);

  /// 指定メンバー・家事・日付の最新レコードを1件削除（取り消し）。
  Future<void> deleteLastRecord(int memberId, int choreItemId, String date);

  /// 指定メンバー・日付の家事項目別記録件数を返す。
  /// Map<choreItemId, count>
  Future<Map<int, int>> getCountsByMemberAndDate(int memberId, String date);

  /// 指定メンバーの月合計ポイントを返す。yearMonth = "YYYY-MM"
  Future<int> getMonthlyTotal(int memberId, String yearMonth);
}
