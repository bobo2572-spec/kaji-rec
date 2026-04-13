import '../../domain/models/chore_item.dart';
import '../../domain/repositories/i_chore_item_repository.dart';
import '../datasources/chore_item_datasource.dart';

class ChoreItemRepositoryImpl implements IChoreItemRepository {
  ChoreItemRepositoryImpl(this._dataSource);

  final ChoreItemDataSource _dataSource;

  @override
  Future<List<ChoreItem>> getAllActiveChoreItems() =>
      _dataSource.getAllActiveChoreItems();

  @override
  Future<int> addChoreItem(ChoreItem item) =>
      _dataSource.insertChoreItem(item);

  @override
  Future<void> updateChoreItem(ChoreItem item) =>
      _dataSource.updateChoreItem(item);

  @override
  Future<void> deleteChoreItem(int id) =>
      _dataSource.logicalDeleteChoreItem(id);

  @override
  Future<void> updateChoreItemOrder(List<ChoreItem> items) =>
      _dataSource.updateChoreItemOrder(items);
}
