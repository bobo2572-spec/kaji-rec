import '../../constants/app_constants.dart';
import '../../domain/models/daily_history.dart';
import '../../domain/models/member_monthly_result.dart';
import '../../domain/models/monthly_matrix.dart';
import '../../domain/models/monthly_summary.dart';
import '../database/database_helper.dart';

/// 集計クエリ専用DataSource。UIには公開しない。
class SummaryDataSource {
  SummaryDataSource(this._dbHelper);

  final DatabaseHelper _dbHelper;

  /// 月次サマリー：家事項目ごとに件数とポイントを集計。
  Future<MonthlySummary> getMonthlySummary(
      int memberId, String yearMonth) async {
    final db = await _dbHelper.database;
    final rows = await db.rawQuery('''
      SELECT
        ci.${AppConstants.colId}           AS item_id,
        ci.${AppConstants.colName}         AS item_name,
        ci.${AppConstants.colPoints}       AS item_points,
        ci.${AppConstants.colDisplayOrder} AS item_order,
        COUNT(*)                           AS cnt
      FROM ${AppConstants.tableRecord} r
      INNER JOIN ${AppConstants.tableChoreItem} ci
        ON r.${AppConstants.colChoreItemId} = ci.${AppConstants.colId}
      WHERE r.${AppConstants.colMemberId}   = ?
        AND r.${AppConstants.colRecordDate} LIKE ?
      GROUP BY ci.${AppConstants.colId}
      ORDER BY ci.${AppConstants.colDisplayOrder} ASC
    ''', [memberId, '$yearMonth-%']);

    final items = rows.map((row) {
      return ChoreItemSummary(
        choreItemId: row['item_id'] as int,
        choreItemName: row['item_name'] as String,
        points: row['item_points'] as int,
        count: row['cnt'] as int,
      );
    }).toList();

    return MonthlySummary(
        memberId: memberId, yearMonth: yearMonth, items: items);
  }

  /// 日別履歴：日付でグループ化して降順に返す。
  Future<List<DailyHistoryEntry>> getDailyHistory(
      int memberId, String yearMonth) async {
    final db = await _dbHelper.database;
    final rows = await db.rawQuery('''
      SELECT
        r.${AppConstants.colRecordDate}    AS rec_date,
        ci.${AppConstants.colName}         AS item_name,
        ci.${AppConstants.colPoints}       AS item_points,
        ci.${AppConstants.colDisplayOrder} AS item_order,
        COUNT(*)                           AS cnt
      FROM ${AppConstants.tableRecord} r
      INNER JOIN ${AppConstants.tableChoreItem} ci
        ON r.${AppConstants.colChoreItemId} = ci.${AppConstants.colId}
      WHERE r.${AppConstants.colMemberId}   = ?
        AND r.${AppConstants.colRecordDate} LIKE ?
      GROUP BY r.${AppConstants.colRecordDate}, ci.${AppConstants.colId}
      ORDER BY r.${AppConstants.colRecordDate} DESC,
               ci.${AppConstants.colDisplayOrder} ASC
    ''', [memberId, '$yearMonth-%']);

    // 日付でグループ化
    final grouped = <String, List<DailyChoreRecord>>{};
    for (final row in rows) {
      final date = row['rec_date'] as String;
      grouped.putIfAbsent(date, () => []).add(DailyChoreRecord(
            choreItemName: row['item_name'] as String,
            points: row['item_points'] as int,
            count: row['cnt'] as int,
          ));
    }

    return grouped.entries
        .map((e) => DailyHistoryEntry(date: e.key, records: e.value))
        .toList();
  }

  /// 全メンバーの月次合計（通知用）。display_order 順で返す。
  Future<List<MemberMonthlyResult>> getAllMembersMonthlyTotal(
      String yearMonth) async {
    final db = await _dbHelper.database;
    final rows = await db.rawQuery('''
      SELECT
        m.${AppConstants.colName}         AS member_name,
        m.${AppConstants.colDisplayOrder} AS member_order,
        COALESCE(SUM(ci.${AppConstants.colPoints}), 0) AS total_points
      FROM ${AppConstants.tableMember} m
      LEFT JOIN ${AppConstants.tableRecord} r
        ON r.${AppConstants.colMemberId} = m.${AppConstants.colId}
        AND r.${AppConstants.colRecordDate} LIKE ?
      LEFT JOIN ${AppConstants.tableChoreItem} ci
        ON r.${AppConstants.colChoreItemId} = ci.${AppConstants.colId}
      GROUP BY m.${AppConstants.colId}
      ORDER BY m.${AppConstants.colDisplayOrder} ASC
    ''', ['$yearMonth-%']);

    return rows
        .map((row) => MemberMonthlyResult(
              memberName: row['member_name'] as String,
              totalPoints: row['total_points'] as int,
            ))
        .toList();
  }

  /// マトリクス用：(家事項目, 実施日) の組み合わせを取得。
  Future<MonthlyMatrix> getMonthlyMatrix(
      int memberId, String yearMonth) async {
    final db = await _dbHelper.database;
    final rows = await db.rawQuery('''
      SELECT DISTINCT
        ci.${AppConstants.colId}           AS item_id,
        ci.${AppConstants.colName}         AS item_name,
        ci.${AppConstants.colDisplayOrder} AS item_order,
        r.${AppConstants.colRecordDate}    AS rec_date
      FROM ${AppConstants.tableRecord} r
      INNER JOIN ${AppConstants.tableChoreItem} ci
        ON r.${AppConstants.colChoreItemId} = ci.${AppConstants.colId}
      WHERE r.${AppConstants.colMemberId}   = ?
        AND r.${AppConstants.colRecordDate} LIKE ?
      ORDER BY ci.${AppConstants.colDisplayOrder} ASC
    ''', [memberId, '$yearMonth-%']);

    final itemMap = <int, String>{};
    final recordedKeys = <String>{};

    for (final row in rows) {
      final id = row['item_id'] as int;
      itemMap[id] = row['item_name'] as String;
      recordedKeys.add('${id}_${row['rec_date']}');
    }

    final parts = yearMonth.split('-');
    final daysInMonth = DateTime(
      int.parse(parts[0]),
      int.parse(parts[1]) + 1,
      0,
    ).day;

    return MonthlyMatrix(
      items: itemMap.entries
          .map((e) => ChoreItemInfo(id: e.key, name: e.value))
          .toList(),
      recordedKeys: recordedKeys,
      yearMonth: yearMonth,
      daysInMonth: daysInMonth,
    );
  }
}
