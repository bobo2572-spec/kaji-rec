import 'package:flutter/foundation.dart' show debugPrint;

import '../../constants/app_constants.dart';
import '../../data/datasources/settings_datasource.dart';
import '../../data/datasources/summary_datasource.dart';
import '../../data/database/database_helper.dart';
import '../models/member_monthly_result.dart';
import '../../services/notification_service.dart';
import '../../utils/date_utils.dart';

// ── 設定キー ──────────────────────────────────────────────────────────────────
abstract final class _SettingKeys {
  /// 通知済みの「前月」（例：'2026-03'）
  static const lastNotifiedMonth = 'last_notified_month';

  /// クリーンアップを実行した月（例：'2026-04'）
  static const lastCleanupMonth = 'last_cleanup_month';
}

// ── 実行結果 ──────────────────────────────────────────────────────────────────

class NotificationResult {
  const NotificationResult({
    required this.targetMonth,
    required this.results,
    required this.alreadyDone,
  });

  /// 通知対象の月 YYYY-MM
  final String targetMonth;

  /// メンバーごとの合計ポイント
  final List<MemberMonthlyResult> results;

  /// すでに当月分通知済みだった場合 true
  final bool alreadyDone;
}

class CleanupResult {
  const CleanupResult({
    required this.cutoffDate,
    required this.deletedCount,
    required this.alreadyDone,
  });

  /// 削除基準日（この日より前のレコードを削除）
  final String cutoffDate;

  /// 削除した件数
  final int deletedCount;

  /// 今月すでに実行済みだった場合 true
  final bool alreadyDone;
}

// ── UseCase 本体 ──────────────────────────────────────────────────────────────

class MonthlyProcessUseCase {
  MonthlyProcessUseCase({
    required this.settingsDataSource,
    required this.summaryDataSource,
    required this.dbHelper,
    required this.notificationService,
  });

  final SettingsDataSource settingsDataSource;
  final SummaryDataSource summaryDataSource;
  final DatabaseHelper dbHelper;
  final NotificationService notificationService;

  // ── フェイルセーフ（起動時チェック）────────────────────────────────────────

  /// アプリ起動時に呼ぶ。
  /// 通知・クリーンアップのどちらかが未実行なら自動で補完する。
  Future<void> runFailsafe() async {
    debugPrint('[MonthlyProcess] failsafe start');
    try {
      await _runNotificationIfNeeded();
      await _runCleanupIfNeeded();
    } catch (e, st) {
      debugPrint('[MonthlyProcess] failsafe error: $e\n$st');
    }
    debugPrint('[MonthlyProcess] failsafe end');
  }

  // ── 通知 ─────────────────────────────────────────────────────────────────

  /// 前月通知が未実施かつ当日が4日以降なら実行する。
  Future<void> _runNotificationIfNeeded() async {
    final today = AppDateUtils.today();
    if (today.day < 4) return;

    final previousMonth = AppDateUtils.toYearMonthString(
        AppDateUtils.addMonths(today, -1));
    final lastDone =
        await settingsDataSource.getValue(_SettingKeys.lastNotifiedMonth);

    if (lastDone == previousMonth) {
      debugPrint('[MonthlyProcess] notification already done for $previousMonth');
      return;
    }

    debugPrint('[MonthlyProcess] running notification for $previousMonth');
    await _doNotification(previousMonth);
  }

  Future<void> _doNotification(String yearMonth) async {
    final results =
        await summaryDataSource.getAllMembersMonthlyTotal(yearMonth);
    await notificationService.showMonthlyResult(
        yearMonth: yearMonth, results: results);
    await settingsDataSource.setValue(
        _SettingKeys.lastNotifiedMonth, yearMonth);
    debugPrint('[MonthlyProcess] notification done for $yearMonth');
  }

  // ── クリーンアップ ────────────────────────────────────────────────────────

  /// 今月クリーンアップ未実施なら実行する。
  Future<void> _runCleanupIfNeeded() async {
    final currentMonth =
        AppDateUtils.toYearMonthString(AppDateUtils.today());
    final lastDone =
        await settingsDataSource.getValue(_SettingKeys.lastCleanupMonth);

    if (lastDone == currentMonth) {
      debugPrint('[MonthlyProcess] cleanup already done for $currentMonth');
      return;
    }

    debugPrint('[MonthlyProcess] running cleanup (current month: $currentMonth)');
    await _doCleanup(currentMonth);
  }

  Future<CleanupResult> _doCleanup(String currentMonth) async {
    // 削除基準日：今月1日の3ヶ月前 = 4ヶ月以上前のデータが対象
    final today = AppDateUtils.today();
    final cutoffMonth = AppDateUtils.addMonths(
        DateTime(today.year, today.month, 1), -3);
    final cutoffDateStr =
        '${cutoffMonth.year}-${cutoffMonth.month.toString().padLeft(2, '0')}-01';

    final db = await dbHelper.database;

    // 削除前に件数を確認
    final countResult = await db.rawQuery(
      'SELECT COUNT(*) AS cnt FROM ${AppConstants.tableRecord} '
      'WHERE ${AppConstants.colRecordDate} < ?',
      [cutoffDateStr],
    );
    final count = countResult.first['cnt'] as int;
    debugPrint(
        '[MonthlyProcess] cleanup target: $count records before $cutoffDateStr');

    if (count > 0) {
      await db.delete(
        AppConstants.tableRecord,
        where: '${AppConstants.colRecordDate} < ?',
        whereArgs: [cutoffDateStr],
      );
      debugPrint('[MonthlyProcess] deleted $count records');
    }

    await settingsDataSource.setValue(
        _SettingKeys.lastCleanupMonth, currentMonth);

    return CleanupResult(
        cutoffDate: cutoffDateStr,
        deletedCount: count,
        alreadyDone: false);
  }

  // ── 管理者画面からの手動実行 ──────────────────────────────────────────────

  /// 手動で通知を実行する（前月を対象）。
  /// 実行済みフラグを無視して必ず通知する。
  Future<NotificationResult> runNotificationManually() async {
    final previousMonth = AppDateUtils.toYearMonthString(
        AppDateUtils.addMonths(AppDateUtils.today(), -1));
    final lastDone =
        await settingsDataSource.getValue(_SettingKeys.lastNotifiedMonth);

    final results =
        await summaryDataSource.getAllMembersMonthlyTotal(previousMonth);
    await notificationService.showMonthlyResult(
        yearMonth: previousMonth, results: results);
    await settingsDataSource.setValue(
        _SettingKeys.lastNotifiedMonth, previousMonth);

    return NotificationResult(
      targetMonth: previousMonth,
      results: results,
      alreadyDone: lastDone == previousMonth,
    );
  }

  /// 手動でクリーンアップを実行する。
  /// 実行済みフラグを無視して必ず削除する。
  Future<CleanupResult> runCleanupManually() async {
    final currentMonth =
        AppDateUtils.toYearMonthString(AppDateUtils.today());
    final lastDone =
        await settingsDataSource.getValue(_SettingKeys.lastCleanupMonth);
    final result = await _doCleanup(currentMonth);
    return CleanupResult(
      cutoffDate: result.cutoffDate,
      deletedCount: result.deletedCount,
      alreadyDone: lastDone == currentMonth,
    );
  }

  // ── 状態確認 ─────────────────────────────────────────────────────────────

  Future<String?> getLastNotifiedMonth() =>
      settingsDataSource.getValue(_SettingKeys.lastNotifiedMonth);

  Future<String?> getLastCleanupMonth() =>
      settingsDataSource.getValue(_SettingKeys.lastCleanupMonth);
}
