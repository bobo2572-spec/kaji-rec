import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../domain/models/monthly_matrix.dart';
import '../../../domain/models/member.dart';
import '../../../utils/date_utils.dart';
import '../../providers/summary_providers.dart';
import '../../widgets/error_fallback.dart';

class DailyHistoryScreen extends ConsumerStatefulWidget {
  const DailyHistoryScreen({
    super.key,
    required this.member,
    required this.initialMonth,
  });

  final Member member;
  final DateTime initialMonth;

  @override
  ConsumerState<DailyHistoryScreen> createState() =>
      _DailyHistoryScreenState();
}

class _DailyHistoryScreenState extends ConsumerState<DailyHistoryScreen> {
  static const _maxMonthsBack = 3;
  late DateTime _selectedMonth;

  @override
  void initState() {
    super.initState();
    _selectedMonth = widget.initialMonth;
  }

  String get _yearMonth => AppDateUtils.toYearMonthString(_selectedMonth);

  void _changeMonth(int delta) {
    final next = AppDateUtils.addMonths(_selectedMonth, delta);
    final limit =
        AppDateUtils.addMonths(AppDateUtils.today(), -_maxMonthsBack);
    if (next.isBefore(limit)) return;
    if (next.isAfter(AppDateUtils.today())) return;
    setState(() => _selectedMonth = next);
  }

  @override
  Widget build(BuildContext context) {
    final matrixAsync = ref.watch(monthlyMatrixProvider(
        (memberId: widget.member.id!, yearMonth: _yearMonth)));
    final canGoNext =
        _yearMonth != AppDateUtils.toYearMonthString(AppDateUtils.today());

    return Scaffold(
      appBar: AppBar(title: Text('${widget.member.name}の実施一覧')),
      body: Column(
        children: [
          _MonthNavBar(
            month: _selectedMonth,
            onPrev: () => _changeMonth(-1),
            onNext: () => _changeMonth(1),
            canGoNext: canGoNext,
          ),
          Expanded(
            child: matrixAsync.when(
              data: (matrix) {
                if (matrix.items.isEmpty) {
                  return const Center(child: Text('この月の記録はありません'));
                }
                return _MatrixView(
                    matrix: matrix, yearMonth: _yearMonth);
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

// ── マトリクス本体 ────────────────────────────────────────────────────────────

class _MatrixView extends StatelessWidget {
  const _MatrixView({required this.matrix, required this.yearMonth});

  final MonthlyMatrix matrix;
  final String yearMonth;

  static const _nameWidth = 72.0;
  static const _cellSize = 28.0;

  // 曜日番号 → 曜日文字
  String _weekLabel(int day) {
    final dt = DateTime.parse('$yearMonth-${day.toString().padLeft(2, '0')}');
    const labels = ['月', '火', '水', '木', '金', '土', '日'];
    return labels[dt.weekday - 1];
  }

  Color _headerColor(int day, BuildContext context) {
    final dt = DateTime.parse('$yearMonth-${day.toString().padLeft(2, '0')}');
    if (dt.weekday == 7) return Colors.red.shade100;
    if (dt.weekday == 6) return Colors.blue.shade100;
    return Theme.of(context).colorScheme.surfaceContainerHighest;
  }

  @override
  Widget build(BuildContext context) {
    final days = List.generate(matrix.daysInMonth, (i) => i + 1);
    final primary = Theme.of(context).colorScheme.primary;
    final dividerColor = Theme.of(context).dividerColor;

    return SingleChildScrollView(
      scrollDirection: Axis.vertical,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // ── 固定左列（家事名）────────────────────────────────────────
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // コーナーセル
              Container(
                width: _nameWidth,
                height: _cellSize,
                color:
                    Theme.of(context).colorScheme.surfaceContainerHighest,
              ),
              const Divider(height: 1, thickness: 1),
              for (final item in matrix.items) ...[
                Container(
                  width: _nameWidth,
                  height: _cellSize,
                  alignment: Alignment.centerLeft,
                  padding: const EdgeInsets.symmetric(horizontal: 6),
                  child: Text(
                    item.name,
                    style: const TextStyle(fontSize: 11),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                Divider(height: 1, thickness: 1, color: dividerColor),
              ],
            ],
          ),
          VerticalDivider(width: 1, thickness: 1, color: dividerColor),
          // ── 横スクロール部（日付×家事）────────────────────────────────
          Expanded(
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // 日付ヘッダー行
                  Row(
                    children: days.map((day) {
                      return Container(
                        width: _cellSize,
                        height: _cellSize,
                        color: _headerColor(day, context),
                        alignment: Alignment.center,
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text('$day',
                                style: const TextStyle(fontSize: 10)),
                            Text(_weekLabel(day),
                                style: const TextStyle(fontSize: 8)),
                          ],
                        ),
                      );
                    }).toList(),
                  ),
                  const Divider(height: 1, thickness: 1),
                  // 家事項目ごとのデータ行
                  for (final item in matrix.items) ...[
                    Row(
                      children: days.map((day) {
                        final dateStr =
                            '$yearMonth-${day.toString().padLeft(2, '0')}';
                        final done = matrix.isDone(item.id, dateStr);
                        return Container(
                          width: _cellSize,
                          height: _cellSize,
                          decoration: BoxDecoration(
                            color: done
                                ? primary.withValues(alpha: 0.75)
                                : Colors.white,
                            border: Border(
                              right: BorderSide(
                                  color: dividerColor, width: 0.5),
                            ),
                          ),
                        );
                      }).toList(),
                    ),
                    Divider(
                        height: 1, thickness: 1, color: dividerColor),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
