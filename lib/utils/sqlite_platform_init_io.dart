import 'dart:ffi';
import 'dart:io';

import 'package:sqflite_common_ffi/sqflite_ffi.dart';

/// Windows / Linux では SQLite FFI を初期化する。
/// Android / iOS は sqflite がネイティブで動くため何もしない。
Future<bool> initSqlitePlatform() async {
  if (Platform.isWindows || Platform.isLinux) {
    try {
      if (Platform.isWindows) {
        try {
          final exeDir = File(Platform.resolvedExecutable).parent.path;
          DynamicLibrary.open('$exeDir\\sqlite3.dll');
        } catch (_) {
          DynamicLibrary.open('sqlite3.dll');
        }
      }
      sqfliteFfiInit();
      databaseFactory = databaseFactoryFfi;
      return true;
    } catch (_) {
      // sqlite3.dll がブロックされている場合はスキップ
      return false;
    }
  }
  // Android / iOS は sqflite がネイティブ対応済み
  return true;
}
