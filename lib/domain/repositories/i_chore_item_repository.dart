import '../models/chore_item.dart';

abstract interface class IChoreItemRepository {
  Future<List<ChoreItem>> getAllActiveChoreItems();
  Future<int> addChoreItem(ChoreItem item);
  Future<void> updateChoreItem(ChoreItem item);
  Future<void> deleteChoreItem(int id); // 論理削除（is_active = 0）
  Future<void> updateChoreItemOrder(List<ChoreItem> items);
}
