import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/repositories/supabase_summary_repository.dart';
import '../../domain/models/daily_history.dart';
import '../../domain/models/monthly_matrix.dart';
import '../../domain/models/monthly_summary.dart';
import '../../domain/repositories/i_summary_repository.dart';
import 'session_provider.dart';

// ── Repository ────────────────────────────────────────────────────────────────

final summaryRepositoryProvider = Provider<ISummaryRepository>((ref) {
  final session = ref.watch(sessionProvider);
  return SupabaseSummaryRepository(session?.familyId ?? '');
});

// ── 集計プロバイダー ──────────────────────────────────────────────────────────

typedef _SummaryKey = ({int memberId, String yearMonth});

/// 月次サマリー（家事項目別件数・ポイント内訳）
final monthlySummaryProvider = FutureProvider.autoDispose
    .family<MonthlySummary, _SummaryKey>(
  (ref, key) => ref
      .watch(summaryRepositoryProvider)
      .getMonthlySummary(key.memberId, key.yearMonth),
);

/// 日別履歴（日付グループ化済み）
final dailyHistoryProvider = FutureProvider.autoDispose
    .family<List<DailyHistoryEntry>, _SummaryKey>(
  (ref, key) => ref
      .watch(summaryRepositoryProvider)
      .getDailyHistory(key.memberId, key.yearMonth),
);

/// マトリクス表示用（家事項目×日付の実施有無）
final monthlyMatrixProvider = FutureProvider.autoDispose
    .family<MonthlyMatrix, _SummaryKey>(
  (ref, key) => ref
      .watch(summaryRepositoryProvider)
      .getMonthlyMatrix(key.memberId, key.yearMonth),
);
