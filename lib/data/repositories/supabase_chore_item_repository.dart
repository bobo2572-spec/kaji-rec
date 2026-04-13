import 'package:supabase_flutter/supabase_flutter.dart';

import '../../constants/supabase_constants.dart';
import '../../domain/models/chore_item.dart';
import '../../domain/repositories/i_chore_item_repository.dart';

class SupabaseChoreItemRepository implements IChoreItemRepository {
  SupabaseChoreItemRepository(this._familyId);

  final String _familyId;
  SupabaseClient get _client => Supabase.instance.client;

  @override
  Future<List<ChoreItem>> getAllActiveChoreItems() async {
    final rows = await _client
        .from(SupabaseConstants.tableChoreItems)
        .select('id, name, points, display_order, is_active')
        .eq('family_id', _familyId)
        .eq('is_active', true)
        .order('display_order');
    return rows
        .map((r) => ChoreItem(
              id: r['id'] as int,
              name: r['name'] as String,
              points: r['points'] as int,
              displayOrder: r['display_order'] as int,
              isActive: r['is_active'] as bool,
            ))
        .toList();
  }

  @override
  Future<int> addChoreItem(ChoreItem item) async {
    final rows = await _client
        .from(SupabaseConstants.tableChoreItems)
        .insert({
          'family_id': _familyId,
          'name': item.name,
          'points': item.points,
          'display_order': item.displayOrder,
          'is_active': true,
        })
        .select('id');
    return rows.first['id'] as int;
  }

  @override
  Future<void> updateChoreItem(ChoreItem item) async {
    await _client
        .from(SupabaseConstants.tableChoreItems)
        .update({'name': item.name, 'points': item.points})
        .eq('id', item.id!);
  }

  @override
  Future<void> deleteChoreItem(int id) async {
    // 論理削除
    await _client
        .from(SupabaseConstants.tableChoreItems)
        .update({'is_active': false})
        .eq('id', id);
  }

  @override
  Future<void> updateChoreItemOrder(List<ChoreItem> items) async {
    for (final item in items) {
      await _client
          .from(SupabaseConstants.tableChoreItems)
          .update({'display_order': item.displayOrder})
          .eq('id', item.id!);
    }
  }
}
