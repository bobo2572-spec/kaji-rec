import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/database/database_helper.dart';
import '../../data/datasources/settings_datasource.dart';
import '../../data/datasources/summary_datasource.dart';
import '../../domain/usecases/monthly_process_use_case.dart';
import '../../services/notification_service.dart';

final _settingsDataSourceProvider = Provider<SettingsDataSource>(
  (ref) => SettingsDataSource(DatabaseHelper.instance),
);

final monthlyProcessUseCaseProvider = Provider<MonthlyProcessUseCase>(
  (ref) => MonthlyProcessUseCase(
    settingsDataSource: ref.watch(_settingsDataSourceProvider),
    summaryDataSource: SummaryDataSource(DatabaseHelper.instance),
    dbHelper: DatabaseHelper.instance,
    notificationService: NotificationService.instance,
  ),
);
