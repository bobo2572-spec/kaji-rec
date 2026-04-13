import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'constants/supabase_constants.dart';
// Web では SQLite を使わない。dart.library.io が使えない環境ではスタブを呼ぶ。
import 'utils/sqlite_platform_init.dart'
    if (dart.library.io) 'utils/sqlite_platform_init_io.dart';
import 'domain/usecases/monthly_process_use_case.dart';
import 'data/database/database_helper.dart';
import 'data/datasources/settings_datasource.dart';
import 'data/datasources/summary_datasource.dart';
import 'services/notification_service.dart';
import 'presentation/screens/login/login_screen.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Supabase 初期化
  await Supabase.initialize(
    url: SupabaseConstants.url,
    anonKey: SupabaseConstants.anonKey,
  );

  if (kIsWeb) {
    // ── Web (PWA / iPhone Safari) ────────────────────────────────────────
    // SQLite・ローカル通知は Web 非対応のためスキップ。
    // データはすべて Supabase で管理する。
  } else {
    // ── ネイティブ（Windows / Android / iOS）────────────────────────────
    final sqliteAvailable = await initSqlitePlatform();

    // 通知サービス初期化
    await NotificationService.instance.initialize();

    // 月次処理フェイルセーフ（SQLite が使える場合のみ）
    if (sqliteAvailable) {
      await MonthlyProcessUseCase(
        settingsDataSource: SettingsDataSource(DatabaseHelper.instance),
        summaryDataSource: SummaryDataSource(DatabaseHelper.instance),
        dbHelper: DatabaseHelper.instance,
        notificationService: NotificationService.instance,
      ).runFailsafe();
    }
  }

  runApp(
    const ProviderScope(
      child: KajiRecApp(),
    ),
  );
}

class KajiRecApp extends StatelessWidget {
  const KajiRecApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Family Pay',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.teal),
        useMaterial3: true,
      ),
      home: const LoginScreen(),
    );
  }
}
