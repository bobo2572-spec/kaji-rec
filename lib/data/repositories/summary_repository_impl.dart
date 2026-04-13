import '../../domain/models/daily_history.dart';
import '../../domain/models/monthly_matrix.dart';
import '../../domain/models/monthly_summary.dart';
import '../../domain/repositories/i_summary_repository.dart';
import '../datasources/summary_datasource.dart';

class SummaryRepositoryImpl implements ISummaryRepository {
  SummaryRepositoryImpl(this._dataSource);

  final SummaryDataSource _dataSource;

  @override
  Future<MonthlySummary> getMonthlySummary(
          int memberId, String yearMonth) =>
      _dataSource.getMonthlySummary(memberId, yearMonth);

  @override
  Future<List<DailyHistoryEntry>> getDailyHistory(
          int memberId, String yearMonth) =>
      _dataSource.getDailyHistory(memberId, yearMonth);

  @override
  Future<MonthlyMatrix> getMonthlyMatrix(
          int memberId, String yearMonth) =>
      _dataSource.getMonthlyMatrix(memberId, yearMonth);
}
