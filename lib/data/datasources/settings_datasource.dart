import 'package:sqflite/sqflite.dart';

import '../../constants/app_constants.dart';
import '../database/database_helper.dart';

/// app_settings テーブルへのキー・バリューアクセス。
class SettingsDataSource {
  SettingsDataSource(this._dbHelper);

  final DatabaseHelper _dbHelper;

  Future<String?> getValue(String key) async {
    final db = await _dbHelper.database;
    final rows = await db.query(
      AppConstants.tableAppSettings,
      where: '${AppConstants.colKey} = ?',
      whereArgs: [key],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    return rows.first[AppConstants.colValue] as String?;
  }

  Future<void> setValue(String key, String value) async {
    final db = await _dbHelper.database;
    await db.insert(
      AppConstants.tableAppSettings,
      {
        AppConstants.colKey: key,
        AppConstants.colValue: value,
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }
}
