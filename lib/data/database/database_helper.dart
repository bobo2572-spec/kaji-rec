import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';
import '../../constants/app_constants.dart';

/// SQLiteデータベースの初期化・シングルトン管理。
/// Phase 1〜4 の全テーブルをここで一括作成する。
class DatabaseHelper {
  DatabaseHelper._();
  static final DatabaseHelper instance = DatabaseHelper._();

  Database? _db;

  Future<Database> get database async {
    _db ??= await _initDatabase();
    return _db!;
  }

  Future<Database> _initDatabase() async {
    final dbPath = await getDatabasesPath();
    final path = join(dbPath, AppConstants.dbName);
    return openDatabase(
      path,
      version: AppConstants.dbVersion,
      onCreate: _onCreate,
    );
  }

  Future<void> _onCreate(Database db, int version) async {
    await db.execute('''
      CREATE TABLE ${AppConstants.tableMember} (
        ${AppConstants.colId}           INTEGER PRIMARY KEY AUTOINCREMENT NOT NULL,
        ${AppConstants.colName}         TEXT    UNIQUE NOT NULL,
        ${AppConstants.colIsAdmin}      INTEGER NOT NULL DEFAULT 0,
        ${AppConstants.colDisplayOrder} INTEGER NOT NULL DEFAULT 0
      )
    ''');

    await db.execute('''
      CREATE TABLE ${AppConstants.tableChoreItem} (
        ${AppConstants.colId}           INTEGER PRIMARY KEY AUTOINCREMENT NOT NULL,
        ${AppConstants.colName}         TEXT    UNIQUE NOT NULL,
        ${AppConstants.colPoints}       INTEGER NOT NULL CHECK(${AppConstants.colPoints} > 0),
        ${AppConstants.colDisplayOrder} INTEGER NOT NULL DEFAULT 0,
        ${AppConstants.colIsActive}     INTEGER NOT NULL DEFAULT 1
      )
    ''');

    // Phase 2 で使用。CASCADE なし（論理削除運用のため）
    await db.execute('''
      CREATE TABLE ${AppConstants.tableRecord} (
        ${AppConstants.colId}             INTEGER PRIMARY KEY AUTOINCREMENT NOT NULL,
        ${AppConstants.colMemberId}       INTEGER NOT NULL
          REFERENCES ${AppConstants.tableMember}(${AppConstants.colId}),
        ${AppConstants.colChoreItemId}    INTEGER NOT NULL
          REFERENCES ${AppConstants.tableChoreItem}(${AppConstants.colId}),
        ${AppConstants.colRecordDate}     TEXT    NOT NULL,
        ${AppConstants.colRecordedAt}     TEXT    NOT NULL,
        ${AppConstants.colIdempotencyKey} TEXT    UNIQUE NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE ${AppConstants.tableAppSettings} (
        ${AppConstants.colKey}   TEXT PRIMARY KEY NOT NULL,
        ${AppConstants.colValue} TEXT NOT NULL
      )
    ''');
  }
}
