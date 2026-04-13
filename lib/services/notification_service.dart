import 'package:flutter/foundation.dart'
    show debugPrint, kIsWeb, defaultTargetPlatform, TargetPlatform;
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

import '../domain/models/member_monthly_result.dart';

/// ローカル通知の初期化と表示を担うサービス。
/// Android / iOS のみ実際の通知を送る。Web / Windows はログのみ。
class NotificationService {
  NotificationService._();
  static final NotificationService instance = NotificationService._();

  final _plugin = FlutterLocalNotificationsPlugin();
  bool _initialized = false;

  /// Web では通知API未対応のためスキップ。Android / iOS のみ対象。
  bool get _supported =>
      !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.android ||
          defaultTargetPlatform == TargetPlatform.iOS);

  // ── 初期化 ────────────────────────────────────────────────────────────────

  Future<void> initialize() async {
    if (_initialized || !_supported) return;
    try {
      const androidSettings =
          AndroidInitializationSettings('@mipmap/ic_launcher');
      const iosSettings = DarwinInitializationSettings();
      const settings = InitializationSettings(
        android: androidSettings,
        iOS: iosSettings,
      );
      await _plugin.initialize(settings);
      _initialized = true;
      debugPrint('[NotificationService] initialized');
    } catch (e) {
      debugPrint('[NotificationService] initialize failed: $e');
    }
  }

  // ── 月次確定通知 ──────────────────────────────────────────────────────────

  Future<void> showMonthlyResult({
    required String yearMonth,
    required List<MemberMonthlyResult> results,
  }) async {
    final parts = yearMonth.split('-');
    final label = '${parts[0]}年${int.parse(parts[1])}月';
    final body = results.isEmpty
        ? '記録なし'
        : results.map((r) => '${r.memberName}: ${r.totalPoints} pt').join('\n');

    debugPrint('[NotificationService] monthly result [$label] $body');

    if (!_supported) return; // Web / Windows はログのみ

    if (!_initialized) await initialize();
    try {
      const androidDetails = AndroidNotificationDetails(
        'monthly_result_channel',
        '月次確定通知',
        channelDescription: '毎月4日に前月の確定スコアを通知します',
        importance: Importance.high,
        priority: Priority.high,
      );
      const iosDetails = DarwinNotificationDetails();
      const details = NotificationDetails(
        android: androidDetails,
        iOS: iosDetails,
      );
      await _plugin.show(1001, '$labelの家事記録が確定しました', body, details);
    } catch (e) {
      debugPrint('[NotificationService] show failed: $e');
    }
  }
}
