import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/repositories/supabase_record_repository.dart';
import '../../domain/repositories/i_record_repository.dart';
import 'cashout_providers.dart';
import 'session_provider.dart';

// ── Repository ────────────────────────────────────────────────────────────────

final recordRepositoryProvider = Provider<IRecordRepository>((ref) {
  final session = ref.watch(sessionProvider);
  return SupabaseRecordRepository(session?.familyId ?? '');
});

// ── 日次記録件数プロバイダー（メンバーID・日付でキャッシュ）─────────────────

typedef _RecordKey = ({int memberId, String date});
typedef _MonthKey = ({int memberId, String yearMonth});

/// Map<choreItemId, count> を返す。
final dailyRecordCountsProvider = FutureProvider.autoDispose
    .family<Map<int, int>, _RecordKey>(
  (ref, key) => ref
      .watch(recordRepositoryProvider)
      .getCountsByMemberAndDate(key.memberId, key.date),
);

/// 月の純合計ポイント（記録合計 − 承認済み換金合計）を返す。
/// yearMonth = "YYYY-MM"
final monthlyTotalProvider = FutureProvider.autoDispose
    .family<int, _MonthKey>(
  (ref, key) async {
    final recordTotal = await ref
        .watch(recordRepositoryProvider)
        .getMonthlyTotal(key.memberId, key.yearMonth);
    final cashoutTotal = await ref
        .watch(cashoutRepositoryProvider)
        .getApprovedTotal(key.memberId, key.yearMonth);
    final net = recordTotal - cashoutTotal;
    return net < 0 ? 0 : net;
  },
);
