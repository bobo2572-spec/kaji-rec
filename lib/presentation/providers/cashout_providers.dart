import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/repositories/supabase_cashout_repository.dart';
import '../../domain/models/cashout_request.dart';
import '../../services/supabase_service.dart';
import 'session_provider.dart';

// ── Repository ────────────────────────────────────────────────────────────────

final cashoutRepositoryProvider = Provider<SupabaseCashoutRepository>((ref) {
  final session = ref.watch(sessionProvider);
  return SupabaseCashoutRepository(session?.familyId ?? '');
});

// ── 起動時クリーンアップ（4ヶ月以上前を自動削除） ─────────────────────────────

/// HomeScreen で watch するだけで自動実行される。
/// セッションが変わるたびに再実行する。
final dataCleanupProvider = FutureProvider.autoDispose<void>((ref) async {
  final session = ref.watch(sessionProvider);
  if (session == null || session.familyId.isEmpty) return;
  await SupabaseService.instance.cleanupOldData(session.familyId);
});

// ── 管理者用：保留中の換金申請一覧 ───────────────────────────────────────────

final pendingCashoutRequestsProvider =
    FutureProvider.autoDispose<List<CashoutRequest>>((ref) {
  return ref.watch(cashoutRepositoryProvider).getPendingRequests();
});

// ── 指定月の承認済み換金合計（サマリー画面表示用） ─────────────────────────────

typedef _CashoutKey = ({int memberId, String yearMonth});

final approvedCashoutTotalProvider =
    FutureProvider.autoDispose.family<int, _CashoutKey>(
  (ref, key) => ref
      .watch(cashoutRepositoryProvider)
      .getApprovedTotal(key.memberId, key.yearMonth),
);
