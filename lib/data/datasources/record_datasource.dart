import 'package:sqflite/sqflite.dart';
import '../../constants/app_constants.dart';
import '../../domain/models/record.dart';
import '../database/database_helper.dart';

/// records テーブルへの生SQL操作。UIには公開しない。
class RecordDataSource {
  RecordDataSource(this._dbHelper);

  final DatabaseHelper _dbHelper;

  Future<Database> get _db => _dbHelper.database;

  /// 記録を追加（トランザクション内でアトミックに実行）。
  /// idempotency_key の UNIQUE制約違反は呼び出し元でハンドリングする。
  Future<void> insertRecord(Record record) async {
    final db = await _db;
    await db.transaction((txn) async {
      await txn.insert(
        AppConstants.tableRecord,
        record.toMap(),
        conflictAlgorithm: ConflictAlgorithm.abort,
      );
    });
  }

  /// 指定条件の最新レコードを1件だけ削除（取り消し操作）。
  Future<void> deleteLastRecord(
      int memberId, int choreItemId, String date) async {
    final db = await _db;
    await db.transaction((txn) async {
      await txn.rawDelete('''
        DELETE FROM ${AppConstants.tableRecord}
        WHERE ${AppConstants.colId} = (
          SELECT ${AppConstants.colId}
          FROM ${AppConstants.tableRecord}
          WHERE ${AppConstants.colMemberId}    = ?
            AND ${AppConstants.colChoreItemId} = ?
            AND ${AppConstants.colRecordDate}  = ?
          ORDER BY ${AppConstants.colRecordedAt} DESC
          LIMIT 1
        )
      ''', [memberId, choreItemId, date]);
    });
  }

  /// 家事項目ごとの記録件数を返す。Map<choreItemId, count>
  Future<Map<int, int>> getCountsByMemberAndDate(
      int memberId, String date) async {
    final db = await _db;
    final rows = await db.rawQuery('''
      SELECT ${AppConstants.colChoreItemId},
             COUNT(*) AS cnt
      FROM ${AppConstants.tableRecord}
      WHERE ${AppConstants.colMemberId}   = ?
        AND ${AppConstants.colRecordDate} = ?
      GROUP BY ${AppConstants.colChoreItemId}
    ''', [memberId, date]);

    return {
      for (final row in rows)
        row[AppConstants.colChoreItemId] as int: row['cnt'] as int,
    };
  }

  /// 月合計ポイント：records と chore_items を JOIN して SUM。
  /// yearMonth = "YYYY-MM"（LIKE 'YYYY-MM-%' で検索）
  Future<int> getMonthlyTotal(int memberId, String yearMonth) async {
    final db = await _db;
    final rows = await db.rawQuery('''
      SELECT COALESCE(SUM(ci.${AppConstants.colPoints}), 0) AS total
      FROM ${AppConstants.tableRecord} r
      INNER JOIN ${AppConstants.tableChoreItem} ci
        ON r.${AppConstants.colChoreItemId} = ci.${AppConstants.colId}
      WHERE r.${AppConstants.colMemberId}   = ?
        AND r.${AppConstants.colRecordDate} LIKE ?
    ''', [memberId, '$yearMonth-%']);

    return (rows.first['total'] as num).toInt();
  }
}
