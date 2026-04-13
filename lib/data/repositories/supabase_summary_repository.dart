import 'package:supabase_flutter/supabase_flutter.dart';

import '../../constants/supabase_constants.dart';
import '../../domain/models/daily_history.dart';
import '../../domain/models/monthly_matrix.dart';
import '../../domain/models/monthly_summary.dart';
import '../../domain/repositories/i_summary_repository.dart';

class SupabaseSummaryRepository implements ISummaryRepository {
  SupabaseSummaryRepository(this._familyId);

  final String _familyId;
  SupabaseClient get _client => Supabase.instance.client;

  /// 指定月の records + chore_items を取得して返すヘルパー。
  /// records: [{chore_item_id, record_date}, ...]
  /// choreItemMap: {id -> {name, points, display_order}}
  Future<
      ({
        List<Map<String, dynamic>> records,
        Map<int, Map<String, dynamic>> choreItemMap
      })> _fetchMonthData(int memberId, String yearMonth) async {
    final parts = yearMonth.split('-');
    final year = int.parse(parts[0]);
    final month = int.parse(parts[1]);
    final nextMonth = month == 12
        ? '${year + 1}-01-01'
        : '$year-${(month + 1).toString().padLeft(2, '0')}-01';

    final rawRecords = await _client
        .from(SupabaseConstants.tableRecords)
        .select('chore_item_id, record_date')
        .eq('family_id', _familyId)
        .eq('member_id', memberId)
        .gte('record_date', '$yearMonth-01')
        .lt('record_date', nextMonth);

    final records = rawRecords.cast<Map<String, dynamic>>();

    if (records.isEmpty) {
      return (
        records: <Map<String, dynamic>>[],
        choreItemMap: <int, Map<String, dynamic>>{}
      );
    }

    final choreItemIds =
        records.map((r) => r['chore_item_id'] as int).toSet().toList();

    final rawItems = await _client
        .from(SupabaseConstants.tableChoreItems)
        .select('id, name, points, display_order')
        .inFilter('id', choreItemIds);

    final choreItemMap = <int, Map<String, dynamic>>{
      for (final item in rawItems.cast<Map<String, dynamic>>())
        item['id'] as int: item
    };

    return (records: records, choreItemMap: choreItemMap);
  }

  @override
  Future<MonthlySummary> getMonthlySummary(
      int memberId, String yearMonth) async {
    final data = await _fetchMonthData(memberId, yearMonth);

    // 家事項目ごとの件数を集計
    final counts = <int, int>{};
    for (final r in data.records) {
      final id = r['chore_item_id'] as int;
      counts[id] = (counts[id] ?? 0) + 1;
    }

    // display_order で並び替えて ChoreItemSummary を生成
    final items = counts.entries.map((e) {
      final item = data.choreItemMap[e.key]!;
      return ChoreItemSummary(
        choreItemId: e.key,
        choreItemName: item['name'] as String,
        points: item['points'] as int,
        count: e.value,
      );
    }).toList()
      ..sort((a, b) {
        final da = data.choreItemMap[a.choreItemId]?['display_order'] as int? ?? 0;
        final db = data.choreItemMap[b.choreItemId]?['display_order'] as int? ?? 0;
        return da.compareTo(db);
      });

    return MonthlySummary(
        memberId: memberId, yearMonth: yearMonth, items: items);
  }

  @override
  Future<List<DailyHistoryEntry>> getDailyHistory(
      int memberId, String yearMonth) async {
    final data = await _fetchMonthData(memberId, yearMonth);

    // (date, choreItemId) ごとに件数を集計
    final countMap = <String, Map<int, int>>{};
    for (final r in data.records) {
      final date = r['record_date'] as String;
      final id = r['chore_item_id'] as int;
      countMap.putIfAbsent(date, () => {})[id] =
          (countMap[date]![id] ?? 0) + 1;
    }

    // 日付降順、家事項目は display_order 順
    final sortedDates = countMap.keys.toList()
      ..sort((a, b) => b.compareTo(a));

    return sortedDates.map((date) {
      final itemCounts = countMap[date]!;
      final choreRecords = itemCounts.entries.map((e) {
        final item = data.choreItemMap[e.key]!;
        return (
          record: DailyChoreRecord(
            choreItemName: item['name'] as String,
            points: item['points'] as int,
            count: e.value,
          ),
          order: item['display_order'] as int? ?? 0,
        );
      }).toList()
        ..sort((a, b) => a.order.compareTo(b.order));

      return DailyHistoryEntry(
        date: date,
        records: choreRecords.map((x) => x.record).toList(),
      );
    }).toList();
  }

  @override
  Future<MonthlyMatrix> getMonthlyMatrix(
      int memberId, String yearMonth) async {
    final data = await _fetchMonthData(memberId, yearMonth);

    final itemMap = <int, String>{};
    final recordedKeys = <String>{};

    for (final r in data.records) {
      final id = r['chore_item_id'] as int;
      final date = r['record_date'] as String;
      itemMap[id] = data.choreItemMap[id]?['name'] as String? ?? '';
      recordedKeys.add('${id}_$date');
    }

    // display_order で並び替え
    final sortedItems = itemMap.entries.toList()
      ..sort((a, b) {
        final da = data.choreItemMap[a.key]?['display_order'] as int? ?? 0;
        final db = data.choreItemMap[b.key]?['display_order'] as int? ?? 0;
        return da.compareTo(db);
      });

    final parts = yearMonth.split('-');
    final daysInMonth = DateTime(
      int.parse(parts[0]),
      int.parse(parts[1]) + 1,
      0,
    ).day;

    return MonthlyMatrix(
      items: sortedItems
          .map((e) => ChoreItemInfo(id: e.key, name: e.value))
          .toList(),
      recordedKeys: recordedKeys,
      yearMonth: yearMonth,
      daysInMonth: daysInMonth,
    );
  }
}
