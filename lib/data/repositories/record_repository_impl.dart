import '../../domain/models/record.dart';
import '../../domain/repositories/i_record_repository.dart';
import '../datasources/record_datasource.dart';

class RecordRepositoryImpl implements IRecordRepository {
  RecordRepositoryImpl(this._dataSource);

  final RecordDataSource _dataSource;

  @override
  Future<void> addRecord(Record record) => _dataSource.insertRecord(record);

  @override
  Future<void> deleteLastRecord(
          int memberId, int choreItemId, String date) =>
      _dataSource.deleteLastRecord(memberId, choreItemId, date);

  @override
  Future<Map<int, int>> getCountsByMemberAndDate(
          int memberId, String date) =>
      _dataSource.getCountsByMemberAndDate(memberId, date);

  @override
  Future<int> getMonthlyTotal(int memberId, String yearMonth) =>
      _dataSource.getMonthlyTotal(memberId, yearMonth);
}
