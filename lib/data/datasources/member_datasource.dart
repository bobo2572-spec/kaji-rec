import 'package:sqflite/sqflite.dart';
import '../../constants/app_constants.dart';
import '../../domain/models/member.dart';
import '../database/database_helper.dart';

/// members テーブルへの生SQL操作。UIには公開しない。
class MemberDataSource {
  MemberDataSource(this._dbHelper);

  final DatabaseHelper _dbHelper;

  Future<Database> get _db => _dbHelper.database;

  Future<List<Member>> getAllMembers() async {
    final db = await _db;
    final maps = await db.query(
      AppConstants.tableMember,
      orderBy: '${AppConstants.colDisplayOrder} ASC',
    );
    return maps.map(Member.fromMap).toList();
  }

  Future<int> insertMember(Member member) async {
    final db = await _db;
    return db.insert(
      AppConstants.tableMember,
      member.toMap(),
      conflictAlgorithm: ConflictAlgorithm.abort,
    );
  }

  Future<void> updateMember(Member member) async {
    final db = await _db;
    await db.update(
      AppConstants.tableMember,
      member.toMap(),
      where: '${AppConstants.colId} = ?',
      whereArgs: [member.id],
      conflictAlgorithm: ConflictAlgorithm.abort,
    );
  }

  /// 並び替え：全件の display_order をトランザクションで一括更新。
  Future<void> updateMemberOrder(List<Member> members) async {
    final db = await _db;
    await db.transaction((txn) async {
      for (final m in members) {
        await txn.update(
          AppConstants.tableMember,
          {AppConstants.colDisplayOrder: m.displayOrder},
          where: '${AppConstants.colId} = ?',
          whereArgs: [m.id],
        );
      }
    });
  }
}
