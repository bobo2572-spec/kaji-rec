import '../models/daily_history.dart';
import '../models/monthly_matrix.dart';
import '../models/monthly_summary.dart';

abstract interface class ISummaryRepository {
  /// 月次サマリー（家事項目別の件数・ポイント内訳）
  Future<MonthlySummary> getMonthlySummary(int memberId, String yearMonth);

  /// 日別履歴（日付でグループ化済み、降順）
  Future<List<DailyHistoryEntry>> getDailyHistory(
      int memberId, String yearMonth);

  /// マトリクス表示用（家事項目×日付の実施有無）
  Future<MonthlyMatrix> getMonthlyMatrix(int memberId, String yearMonth);
}
