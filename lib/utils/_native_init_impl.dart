import 'dart:ffi';
import 'dart:io';

import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import '../data/database/database_helper.dart';
import '../data/datasources/settings_datasource.dart';
import '../data/datasources/summary_datasource.dart';
import '../domain/usecases/monthly_process_use_case.dart';
import '../services/notification_service.dart';

/// ネイティブ（Windows / Android / iOS / Linux）向けの初期化処理。
Future<void> initializeNativeDependencies() async {
  bool sqliteAvailable = false;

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
      sqliteAvailable = true;
    } catch (_) {
      // sqlite3.dll がブロックされている場合はスキップ
    }
  } else {
    sqliteAvailable = true;
  }

  await NotificationService.instance.initialize();

  if (sqliteAvailable) {
    await MonthlyProcessUseCase(
      settingsDataSource: SettingsDataSource(DatabaseHelper.instance),
      summaryDataSource: SummaryDataSource(DatabaseHelper.instance),
      dbHelper: DatabaseHelper.instance,
      notificationService: NotificationService.instance,
    ).runFailsafe();
  }
}
