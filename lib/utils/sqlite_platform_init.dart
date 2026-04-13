/// Web スタブ: SQLite の初期化は不要。
/// `dart:io` が利用可能な環境では sqlite_platform_init_io.dart が使われる。
Future<bool> initSqlitePlatform() async => false;
