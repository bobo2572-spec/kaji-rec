import 'package:supabase_flutter/supabase_flutter.dart';

import '../../constants/supabase_constants.dart';
import '../../domain/models/record.dart';
import '../../domain/repositories/i_record_repository.dart';

class SupabaseRecordRepository implements IRecordRepository {
  SupabaseRecordRepository(this._familyId);

  final String _familyId;
  SupabaseClient get _client => Supabase.instance.client;

  @override
  Future<void> addRecord(Record record) async {
    await _client.from(SupabaseConstants.tableRecords).insert({
      'family_id': _familyId,
      'member_id': record.memberId,
      'chore_item_id': record.choreItemId,
      'record_date': record.recordDate,
      'recorded_at': record.recordedAt,
      'idempotency_key': record.idempotencyKey,
    });
  }

  @override
  Future<void> deleteLastRecord(
      int memberId, int choreItemId, String date) async {
    final rows = await _client
        .from(SupabaseConstants.tableRecords)
        .select('id')
        .eq('member_id', memberId)
        .eq('chore_item_id', choreItemId)
        .eq('record_date', date)
        .order('recorded_at', ascending: false)
        .limit(1);
    if (rows.isNotEmpty) {
      await _client
          .from(SupabaseConstants.tableRecords)
          .delete()
          .eq('id', rows.first['id'] as int);
    }
  }

  @override
  Future<Map<int, int>> getCountsByMemberAndDate(
      int memberId, String date) async {
    final rows = await _client
        .from(SupabaseConstants.tableRecords)
        .select('chore_item_id')
        .eq('member_id', memberId)
        .eq('record_date', date);

    final counts = <int, int>{};
    for (final row in rows) {
      final id = row['chore_item_id'] as int;
      counts[id] = (counts[id] ?? 0) + 1;
    }
    return counts;
  }

  @override
  Future<int> getMonthlyTotal(int memberId, String yearMonth) async {
    // 1. 当月の記録を取得
    final parts = yearMonth.split('-');
    final year = int.parse(parts[0]);
    final month = int.parse(parts[1]);
    final nextMonth = month == 12
        ? '${year + 1}-01-01'
        : '$year-${(month + 1).toString().padLeft(2, '0')}-01';

    final records = await _client
        .from(SupabaseConstants.tableRecords)
        .select('chore_item_id')
        .eq('member_id', memberId)
        .gte('record_date', '$yearMonth-01')
        .lt('record_date', nextMonth);

    if (records.isEmpty) return 0;

    // 2. chore_item_id ごとに集計
    final counts = <int, int>{};
    for (final r in records) {
      final id = r['chore_item_id'] as int;
      counts[id] = (counts[id] ?? 0) + 1;
    }

    // 3. 対象の家事項目のポイントを取得
    final items = await _client
        .from(SupabaseConstants.tableChoreItems)
        .select('id, points')
        .inFilter('id', counts.keys.toList());

    // 4. 合計ポイント計算
    int total = 0;
    for (final item in items) {
      final id = item['id'] as int;
      final points = item['points'] as int;
      total += (counts[id] ?? 0) * points;
    }
    return total;
  }
}
