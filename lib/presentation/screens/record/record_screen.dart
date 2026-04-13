import 'package:flutter/foundation.dart' show debugPrint;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../constants/app_constants.dart';
import '../../../domain/models/chore_item.dart';
import '../../../domain/models/member.dart';
import '../../../domain/models/record.dart';
import '../../../domain/usecases/lock_use_case.dart';
import '../../../utils/date_utils.dart';
import '../../providers/cashout_providers.dart';
import '../../providers/providers.dart';
import '../../providers/record_providers.dart';
import '../../widgets/cheer_popup.dart';
import '../../widgets/coin_bag_painter.dart';
import '../../widgets/error_fallback.dart';
import '../summary/summary_screen.dart';

class RecordScreen extends ConsumerStatefulWidget {
  const RecordScreen({super.key, required this.member});

  final Member member;

  @override
  ConsumerState<RecordScreen> createState() => _RecordScreenState();
}

class _RecordScreenState extends ConsumerState<RecordScreen> {
  DateTime _selectedDate = AppDateUtils.today();
  bool _isProcessing = false;

  /// 前回の当月合計（50pt マイルストーン検出に使用）
  int _prevMonthlyTotal = -1;

  String get _dateString => AppDateUtils.toDateString(_selectedDate);
  bool get _isLocked => LockUseCase.isLocked(_dateString);
  bool get _isFuture => LockUseCase.isFuture(_dateString);
  bool get _canEdit => !_isLocked && !_isFuture;

  void _changeDate(int days) {
    final next = _selectedDate.add(Duration(days: days));
    if (next.isAfter(AppDateUtils.today())) return; // 未来は不可
    // 月が変わったら前回合計をリセット（別月のマイルストーンを誤検知しないため）
    if (AppDateUtils.toYearMonthString(next) !=
        AppDateUtils.toYearMonthString(_selectedDate)) {
      _prevMonthlyTotal = -1;
    }
    setState(() => _selectedDate = next);
  }

  Future<void> _addRecord(int choreItemId) async {
    if (_isProcessing || !_canEdit) return;
    setState(() => _isProcessing = true);

    try {
      final now = DateTime.now();
      final epoch = now.millisecondsSinceEpoch;
      final record = Record(
        memberId: widget.member.id!,
        choreItemId: choreItemId,
        recordDate: _dateString,
        recordedAt: now.toUtc().toIso8601String(),
        idempotencyKey: '${widget.member.id}_${choreItemId}_$epoch',
      );
      await ref.read(recordRepositoryProvider).addRecord(record);
      ref.invalidate(dailyRecordCountsProvider(
          (memberId: widget.member.id!, date: _dateString)));
      ref.invalidate(monthlyTotalProvider((
        memberId: widget.member.id!,
        yearMonth: AppDateUtils.toYearMonthString(_selectedDate),
      )));
    } catch (e, st) {
      debugPrint('[RecordScreen._addRecord] $e\n$st');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('処理に失敗しました。再度お試しください')),
        );
      }
    } finally {
      Future.delayed(AppConstants.debounceDuration, () {
        if (mounted) setState(() => _isProcessing = false);
      });
    }
  }

  Future<void> _deleteLastRecord(int choreItemId, int currentCount) async {
    if (_isProcessing || !_canEdit || currentCount == 0) return;
    setState(() => _isProcessing = true);

    try {
      await ref
          .read(recordRepositoryProvider)
          .deleteLastRecord(widget.member.id!, choreItemId, _dateString);
      ref.invalidate(dailyRecordCountsProvider(
          (memberId: widget.member.id!, date: _dateString)));
      ref.invalidate(monthlyTotalProvider((
        memberId: widget.member.id!,
        yearMonth: AppDateUtils.toYearMonthString(_selectedDate),
      )));
    } catch (e, st) {
      debugPrint('[RecordScreen._deleteLastRecord] $e\n$st');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('処理に失敗しました。再度お試しください')),
        );
      }
    } finally {
      Future.delayed(AppConstants.debounceDuration, () {
        if (mounted) setState(() => _isProcessing = false);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final choreItemsAsync = ref.watch(choreItemsNotifierProvider);
    final countsAsync = ref.watch(dailyRecordCountsProvider(
        (memberId: widget.member.id!, date: _dateString)));

    // 50pt マイルストーン到達でルミちゃんポップアップを表示
    ref.listen(
      monthlyTotalProvider((
        memberId: widget.member.id!,
        yearMonth: AppDateUtils.toYearMonthString(_selectedDate),
      )),
      (_, next) {
        next.whenData((newTotal) {
          if (_prevMonthlyTotal >= 0 &&
              (newTotal ~/ 50) > (_prevMonthlyTotal ~/ 50)) {
            CheerPopup.show(context, newTotal);
          }
          _prevMonthlyTotal = newTotal;
        });
      },
    );

    return Scaffold(
      appBar: AppBar(
        title: Text('${widget.member.name}の記録'),
        actions: [
          IconButton(
            icon: const Icon(Icons.bar_chart),
            tooltip: 'サマリー',
            onPressed: () => Navigator.of(context).push(MaterialPageRoute(
              builder: (_) => SummaryScreen(member: widget.member),
            )),
          ),
        ],
      ),
      body: Column(
        children: [
          // ── コイン袋バナー ────────────────────────────────────────────────
          _CoinBagBanner(
            memberId: widget.member.id!,
            memberName: widget.member.name,
            yearMonth: AppDateUtils.toYearMonthString(_selectedDate),
          ),
          _DateNavBar(
            date: _selectedDate,
            isLocked: _isLocked,
            isFuture: _isFuture,
            onPrev: () => _changeDate(-1),
            onNext: () => _changeDate(1),
          ),
          Expanded(
            child: choreItemsAsync.when(
              data: (items) {
                if (items.isEmpty) {
                  return const Center(child: Text('家事項目が登録されていません'));
                }
                return countsAsync.when(
                  data: (counts) {
                    final rowCount = (items.length / 2).ceil();
                    return ListView.separated(
                      itemCount: rowCount,
                      separatorBuilder: (_, __) =>
                          const Divider(height: 1, thickness: 1),
                      itemBuilder: (context, rowIndex) {
                        final li = rowIndex * 2;
                        final ri = li + 1;
                        return IntrinsicHeight(
                          child: Row(
                            children: [
                              Expanded(
                                child: _ChoreItemRecordTile(
                                  item: items[li],
                                  count: counts[items[li].id] ?? 0,
                                  canEdit: _canEdit,
                                  onAdd: () => _addRecord(items[li].id!),
                                  onDelete: () => _deleteLastRecord(
                                      items[li].id!,
                                      counts[items[li].id] ?? 0),
                                ),
                              ),
                              const VerticalDivider(
                                  width: 1, thickness: 1),
                              Expanded(
                                child: ri < items.length
                                    ? _ChoreItemRecordTile(
                                        item: items[ri],
                                        count: counts[items[ri].id] ?? 0,
                                        canEdit: _canEdit,
                                        onAdd: () =>
                                            _addRecord(items[ri].id!),
                                        onDelete: () => _deleteLastRecord(
                                            items[ri].id!,
                                            counts[items[ri].id] ?? 0),
                                      )
                                    : const SizedBox(),
                              ),
                            ],
                          ),
                        );
                      },
                    );
                  },
                  loading: () =>
                      const Center(child: CircularProgressIndicator()),
                  error: (e, st) =>
                      ErrorFallback(error: e, stackTrace: st),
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

// ── 日付ナビゲーションバー ─────────────────────────────────────────────────────

class _DateNavBar extends StatelessWidget {
  const _DateNavBar({
    required this.date,
    required this.isLocked,
    required this.isFuture,
    required this.onPrev,
    required this.onNext,
  });

  final DateTime date;
  final bool isLocked;
  final bool isFuture;
  final VoidCallback onPrev;
  final VoidCallback onNext;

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
            child: Column(
              children: [
                Text(
                  AppDateUtils.toDisplayString(date),
                  style: Theme.of(context).textTheme.titleMedium,
                  textAlign: TextAlign.center,
                ),
                if (isLocked)
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(Icons.lock, size: 14,
                          color: Colors.orange),
                      const SizedBox(width: 4),
                      Text('閲覧専用',
                          style: Theme.of(context)
                              .textTheme
                              .bodySmall
                              ?.copyWith(color: Colors.orange)),
                    ],
                  ),
              ],
            ),
          ),
          IconButton(
            icon: const Icon(Icons.chevron_right),
            onPressed: isFuture ? null : onNext,
          ),
        ],
      ),
    );
  }
}

// ── 家事項目1行 ───────────────────────────────────────────────────────────────

class _ChoreItemRecordTile extends StatelessWidget {
  const _ChoreItemRecordTile({
    required this.item,
    required this.count,
    required this.canEdit,
    required this.onAdd,
    required this.onDelete,
  });

  final ChoreItem item;
  final int count;
  final bool canEdit;
  final VoidCallback onAdd;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return SizedBox(
      height: 44,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 6),
        child: Row(
          children: [
            // 家事名 ＋ pt（横並び）
            Expanded(
              child: Row(
                children: [
                  Flexible(
                    child: Text(
                      item.name,
                      style: const TextStyle(fontSize: 12),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  const SizedBox(width: 3),
                  Text(
                    '${item.points}pt',
                    style: TextStyle(
                        fontSize: 10, color: colorScheme.outline),
                  ),
                ],
              ),
            ),
            // ロック or ±ボタン＋カウント
            if (!canEdit)
              const Icon(Icons.lock, size: 14, color: Colors.orange)
            else ...[
              _CompactButton(
                icon: Icons.remove,
                color: count > 0 ? Colors.red : Colors.grey,
                onPressed: count > 0 ? onDelete : null,
              ),
              SizedBox(
                width: 28,
                child: Text(
                  '×$count',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                    color: count > 0 ? colorScheme.primary : Colors.grey,
                  ),
                ),
              ),
              _CompactButton(
                icon: Icons.add,
                color: colorScheme.primary,
                onPressed: onAdd,
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _CompactButton extends StatelessWidget {
  const _CompactButton({
    required this.icon,
    required this.color,
    required this.onPressed,
  });

  final IconData icon;
  final Color color;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 26,
      height: 26,
      child: IconButton(
        padding: EdgeInsets.zero,
        iconSize: 18,
        icon: Icon(icon),
        color: color,
        onPressed: onPressed,
      ),
    );
  }
}

// ── コイン袋バナー ─────────────────────────────────────────────────────────────

class _CoinBagBanner extends ConsumerStatefulWidget {
  const _CoinBagBanner({
    required this.memberId,
    required this.memberName,
    required this.yearMonth,
  });

  final int memberId;
  final String memberName;
  final String yearMonth;

  @override
  ConsumerState<_CoinBagBanner> createState() => _CoinBagBannerState();
}

class _CoinBagBannerState extends ConsumerState<_CoinBagBanner>
    with TickerProviderStateMixin {
  late final AnimationController _bounceCtrl;
  late final AnimationController _animCtrl; // 連続ループ
  late final Animation<double> _bounceAnim;

  int _prevTotal = -1;
  double _currentFillRatio = 0.0;

  static const double _fullPoints = 150.0;

  @override
  void initState() {
    super.initState();
    _bounceCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 650),
    );
    _bounceAnim = TweenSequence([
      TweenSequenceItem(
        tween: Tween(begin: 1.0, end: 1.3)
            .chain(CurveTween(curve: Curves.easeOut)),
        weight: 35,
      ),
      TweenSequenceItem(
        tween: Tween(begin: 1.3, end: 1.0)
            .chain(CurveTween(curve: Curves.bounceOut)),
        weight: 65,
      ),
    ]).animate(_bounceCtrl);

    _animCtrl = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 4),
    )..repeat();
  }

  @override
  void dispose() {
    _bounceCtrl.dispose();
    _animCtrl.dispose();
    super.dispose();
  }

  Future<void> _showCashoutDialog(BuildContext context, int currentTotal) async {
    final ctrl = TextEditingController();
    String? errorText;

    await showDialog<void>(
      context: context,
      builder: (dialogCtx) {
        return StatefulBuilder(
          builder: (_, setState) => AlertDialog(
            title: const Text('換金申請'),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('当月ポイント: $currentTotal pt',
                    style: const TextStyle(fontSize: 13)),
                const SizedBox(height: 12),
                TextField(
                  controller: ctrl,
                  keyboardType: TextInputType.number,
                  autofocus: true,
                  decoration: InputDecoration(
                    labelText: '申請ポイント数',
                    suffixText: 'pt',
                    border: const OutlineInputBorder(),
                    errorText: errorText,
                  ),
                ),
              ],
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(dialogCtx),
                child: const Text('キャンセル'),
              ),
              FilledButton(
                onPressed: () async {
                  final pts = int.tryParse(ctrl.text.trim());
                  if (pts == null || pts <= 0) {
                    setState(() => errorText = '正の整数を入力してください');
                    return;
                  }
                  if (pts > currentTotal) {
                    setState(
                        () => errorText = '当月ポイント($currentTotal pt)を超えています');
                    return;
                  }
                  Navigator.pop(dialogCtx);
                  await _submitCashout(pts);
                },
                child: const Text('申請する'),
              ),
            ],
          ),
        );
      },
    );
    ctrl.dispose();
  }

  Future<void> _submitCashout(int points) async {
    try {
      await ref.read(cashoutRepositoryProvider).submitRequest(
            memberId: widget.memberId,
            memberName: widget.memberName,
            points: points,
            yearMonth: widget.yearMonth,
          );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('換金申請を送信しました（$points pt）')),
        );
      }
    } catch (e) {
      debugPrint('[CashoutBanner._submitCashout] $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('申請に失敗しました。再度お試しください')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final providerKey = (memberId: widget.memberId, yearMonth: widget.yearMonth);

    ref.listen(monthlyTotalProvider(providerKey), (_, next) {
      next.whenData((total) {
        if (_prevTotal >= 0 && total > _prevTotal) {
          _bounceCtrl.forward(from: 0.0);
        }
        _prevTotal = total;
      });
    });

    final total = ref.watch(monthlyTotalProvider(providerKey)).value ?? 0;
    final fillRatio = (total / _fullPoints).clamp(0.0, 1.0);
    final colorScheme = Theme.of(context).colorScheme;

    return Container(
      width: double.infinity,
      color: colorScheme.surfaceContainerHighest,
      padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 16),
      child: Row(
        children: [
          // アニメーション付きコイン袋
          AnimatedBuilder(
            animation: Listenable.merge([_bounceCtrl, _animCtrl]),
            builder: (_, __) => Transform.scale(
              scale: _bounceAnim.value,
              child: TweenAnimationBuilder<double>(
                tween: Tween(begin: _currentFillRatio, end: fillRatio),
                duration: const Duration(milliseconds: 700),
                curve: Curves.easeInOut,
                onEnd: () => _currentFillRatio = fillRatio,
                builder: (_, ratio, __) => SizedBox(
                  width: 56,
                  height: 64,
                  child: CustomPaint(
                    painter: CoinBagPainter(
                      fillRatio: ratio,
                      animValue: _animCtrl.value,
                    ),
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  '当月合計',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: colorScheme.outline,
                      ),
                ),
                Text(
                  '$total pt',
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.bold,
                        color: colorScheme.primary,
                      ),
                ),
              ],
            ),
          ),
          // 換金申請ボタン
          if (total > 0)
            OutlinedButton.icon(
              onPressed: () => _showCashoutDialog(context, total),
              icon: const Icon(Icons.currency_yen, size: 16),
              label: const Text('換金申請'),
              style: OutlinedButton.styleFrom(
                visualDensity: VisualDensity.compact,
              ),
            ),
        ],
      ),
    );
  }
}
