import 'package:sqflite/sqflite.dart';
import '../../constants/app_constants.dart';
import '../../domain/models/chore_item.dart';
import '../database/database_helper.dart';

/// chore_items テーブルへの生SQL操作。UIには公開しない。
class ChoreItemDataSource {
  ChoreItemDataSource(this._dbHelper);

  final DatabaseHelper _dbHelper;

  Future<Database> get _db => _dbHelper.database;

  Future<List<ChoreItem>> getAllActiveChoreItems() async {
    final db = await _db;
    final maps = await db.query(
      AppConstants.tableChoreItem,
      where: '${AppConstants.colIsActive} = ?',
      whereArgs: [1],
      orderBy: '${AppConstants.colDisplayOrder} ASC',
    );
    return maps.map(ChoreItem.fromMap).toList();
  }

  Future<int> insertChoreItem(ChoreItem item) async {
    final db = await _db;
    return db.insert(
      AppConstants.tableChoreItem,
      item.toMap(),
      conflictAlgorithm: ConflictAlgorithm.abort,
    );
  }

  Future<void> updateChoreItem(ChoreItem item) async {
    final db = await _db;
    await db.update(
      AppConstants.tableChoreItem,
      item.toMap(),
      where: '${AppConstants.colId} = ?',
      whereArgs: [item.id],
      conflictAlgorithm: ConflictAlgorithm.abort,
    );
  }

  /// 論理削除：is_active を 0 に更新するだけで物理削除しない。
  Future<void> logicalDeleteChoreItem(int id) async {
    final db = await _db;
    await db.update(
      AppConstants.tableChoreItem,
      {AppConstants.colIsActive: 0},
      where: '${AppConstants.colId} = ?',
      whereArgs: [id],
    );
  }

  /// 並び替え：全件の display_order をトランザクションで一括更新。
  Future<void> updateChoreItemOrder(List<ChoreItem> items) async {
    final db = await _db;
    await db.transaction((txn) async {
      for (final item in items) {
        await txn.update(
          AppConstants.tableChoreItem,
          {AppConstants.colDisplayOrder: item.displayOrder},
          where: '${AppConstants.colId} = ?',
          whereArgs: [item.id],
        );
      }
    });
  }
}
