import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../domain/models/member.dart';
import '../../../utils/date_utils.dart';
import '../../providers/cashout_providers.dart';
import '../../providers/summary_providers.dart';
import '../../widgets/error_fallback.dart';
import 'daily_history_screen.dart';

class SummaryScreen extends ConsumerStatefulWidget {
  const SummaryScreen({super.key, required this.member});

  final Member member;

  @override
  ConsumerState<SummaryScreen> createState() => _SummaryScreenState();
}

class _SummaryScreenState extends ConsumerState<SummaryScreen> {
  // 過去3ヶ月分まで遡れる
  static const _maxMonthsBack = 3;
  DateTime _selectedMonth = AppDateUtils.today();

  String get _yearMonth => AppDateUtils.toYearMonthString(_selectedMonth);

  void _changeMonth(int delta) {
    final next = AppDateUtils.addMonths(_selectedMonth, delta);
    final limit = AppDateUtils.addMonths(AppDateUtils.today(), -_maxMonthsBack);
    if (next.isBefore(limit)) return;
    if (next.isAfter(AppDateUtils.today())) return;
    setState(() => _selectedMonth = next);
  }

  @override
  Widget build(BuildContext context) {
    final providerKey = (memberId: widget.member.id!, yearMonth: _yearMonth);
    final summaryAsync = ref.watch(monthlySummaryProvider(providerKey));
    final cashoutAsync = ref.watch(approvedCashoutTotalProvider(providerKey));

    return Scaffold(
      appBar: AppBar(
        title: Text('${widget.member.name}のサマリー'),
        actions: [
          IconButton(
            icon: const Icon(Icons.calendar_month),
            tooltip: '日別履歴',
            onPressed: () => Navigator.of(context).push(MaterialPageRoute(
              builder: (_) => DailyHistoryScreen(
                  member: widget.member, initialMonth: _selectedMonth),
            )),
          ),
        ],
      ),
      body: Column(
        children: [
          _MonthNavBar(
            month: _selectedMonth,
            onPrev: () => _changeMonth(-1),
            onNext: () => _changeMonth(1),
            canGoNext: AppDateUtils.toYearMonthString(_selectedMonth) !=
                AppDateUtils.toYearMonthString(AppDateUtils.today()),
          ),
          Expanded(
            child: summaryAsync.when(
              data: (summary) {
                if (summary.items.isEmpty) {
                  return const Center(child: Text('この月の記録はありません'));
                }
                final cashoutTotal = cashoutAsync.value ?? 0;
                return ListView(
                  padding: const EdgeInsets.all(16),
                  children: [
                    _TotalPointsCard(
                      earnedPoints: summary.totalPoints,
                      cashoutPoints: cashoutTotal,
                    ),
                    const SizedBox(height: 16),
                    const Text('家事項目別内訳',
                        style: TextStyle(fontWeight: FontWeight.bold)),
                    const SizedBox(height: 8),
                    ...summary.items.map((item) => _ItemSummaryTile(
                          name: item.choreItemName,
                          points: item.points,
                          count: item.count,
                          subtotal: item.subtotal,
                        )),
                  ],
                );
              },
              loading: () =>
                  const Center(child: CircularProgressIndicator()),
              error: (e, st) => ErrorFallback(error: e, stackTrace: st),
            ),
          ),
        ],
      ),
    );
  }
}

// ── 月ナビゲーションバー ──────────────────────────────────────────────────────

class _MonthNavBar extends StatelessWidget {
  const _MonthNavBar({
    required this.month,
    required this.onPrev,
    required this.onNext,
    required this.canGoNext,
  });

  final DateTime month;
  final VoidCallback onPrev;
  final VoidCallback onNext;
  final bool canGoNext;

  @override
  Widget build(BuildContext context) {
    return Container(
      color: Theme.of(context).colorScheme.surfaceContainerHighest,
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      child: Row(
        children: [
          IconButton(
              icon: const Icon(Icons.chevron_left), onPressed: onPrev),
          Expanded(
            child: Text(
              AppDateUtils.toMonthDisplayString(month),
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.titleMedium,
            ),
          ),
          IconButton(
            icon: const Icon(Icons.chevron_right),
            onPressed: canGoNext ? onNext : null,
          ),
        ],
      ),
    );
  }
}

// ── 合計ポイントカード ────────────────────────────────────────────────────────

class _TotalPointsCard extends StatelessWidget {
  const _TotalPointsCard({
    required this.earnedPoints,
    required this.cashoutPoints,
  });

  final int earnedPoints;
  final int cashoutPoints;

  @override
  Widget build(BuildContext context) {
    final netPoints = (earnedPoints - cashoutPoints).clamp(0, earnedPoints);
    final colorScheme = Theme.of(context).colorScheme;

    return Card(
      color: colorScheme.primaryContainer,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 16),
        child: Column(
          children: [
            Text('月間獲得', style: Theme.of(context).textTheme.bodyMedium),
            const SizedBox(height: 4),
            Text(
              '$earnedPoints pt',
              style: Theme.of(context).textTheme.displaySmall?.copyWith(
                    fontWeight: FontWeight.bold,
                    color: colorScheme.onPrimaryContainer,
                  ),
            ),
            if (cashoutPoints > 0) ...[
              const SizedBox(height: 8),
              const Divider(),
              const SizedBox(height: 4),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text('換金済み',
                      style: Theme.of(context)
                          .textTheme
                          .bodySmall
                          ?.copyWith(color: colorScheme.onPrimaryContainer)),
                  Text('−$cashoutPoints pt',
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                            color: Colors.orange.shade800,
                            fontWeight: FontWeight.bold,
                          )),
                ],
              ),
              const SizedBox(height: 4),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text('残高',
                      style: Theme.of(context)
                          .textTheme
                          .bodySmall
                          ?.copyWith(color: colorScheme.onPrimaryContainer)),
                  Text('$netPoints pt',
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                            color: colorScheme.onPrimaryContainer,
                            fontWeight: FontWeight.bold,
                          )),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}

// ── 家事項目1行 ───────────────────────────────────────────────────────────────

class _ItemSummaryTile extends StatelessWidget {
  const _ItemSummaryTile({
    required this.name,
    required this.points,
    required this.count,
    required this.subtotal,
  });

  final String name;
  final int points;
  final int count;
  final int subtotal;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Expanded(child: Text(name)),
          Text('${points}pt × $count回',
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: Theme.of(context).colorScheme.outline,
                  )),
          const SizedBox(width: 12),
          SizedBox(
            width: 60,
            child: Text(
              '$subtotal pt',
              textAlign: TextAlign.right,
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
          ),
        ],
      ),
    );
  }
}
