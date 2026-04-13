import 'package:flutter/foundation.dart' show debugPrint;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../domain/models/cashout_request.dart';
import '../../../domain/usecases/monthly_process_use_case.dart';
import '../../../utils/date_utils.dart';
import '../../providers/cashout_providers.dart';
import '../../providers/monthly_process_providers.dart';
import '../../providers/record_providers.dart';
import 'chore_item_management_screen.dart';
import 'member_management_screen.dart';

class AdminScreen extends ConsumerWidget {
  const AdminScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Scaffold(
      appBar: AppBar(title: const Text('管理者画面')),
      body: ListView(
        children: [
          // ── 換金申請管理 ────────────────────────────────────────────────────
          const Padding(
            padding: EdgeInsets.fromLTRB(16, 12, 16, 4),
            child: Text(
              '換金申請',
              style: TextStyle(fontWeight: FontWeight.bold, color: Colors.grey),
            ),
          ),
          const _CashoutRequestsSection(),
          const Divider(height: 1, thickness: 4),

          // ── メンバー・家事項目管理 ─────────────────────────────────────────
          ListTile(
            leading: const Icon(Icons.people),
            title: const Text('メンバー管理'),
            subtitle: const Text('追加・名前変更・並び替え'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => const MemberManagementScreen()),
            ),
          ),
          const Divider(height: 1),
          ListTile(
            leading: const Icon(Icons.cleaning_services),
            title: const Text('家事項目管理'),
            subtitle: const Text('追加・編集・並び替え・削除'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute(
                  builder: (_) => const ChoreItemManagementScreen()),
            ),
          ),
          const Divider(height: 1, thickness: 4),

          // ── 月次処理（テスト用手動実行） ──────────────────────────────────
          const Padding(
            padding: EdgeInsets.fromLTRB(16, 12, 16, 4),
            child: Text(
              '月次処理（手動実行）',
              style: TextStyle(fontWeight: FontWeight.bold, color: Colors.grey),
            ),
          ),
          _MonthlyProcessTile(ref: ref),
        ],
      ),
    );
  }
}

// ── 換金申請承認セクション ─────────────────────────────────────────────────────

class _CashoutRequestsSection extends ConsumerWidget {
  const _CashoutRequestsSection();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final requestsAsync = ref.watch(pendingCashoutRequestsProvider);

    return requestsAsync.when(
      data: (requests) {
        if (requests.isEmpty) {
          return const ListTile(
            leading: Icon(Icons.check_circle, color: Colors.green),
            title: Text('保留中の換金申請はありません'),
          );
        }
        return Column(
          children: requests
              .map((r) => _CashoutRequestTile(request: r))
              .toList(),
        );
      },
      loading: () => const ListTile(
        leading: SizedBox(
          width: 24,
          height: 24,
          child: CircularProgressIndicator(strokeWidth: 2),
        ),
        title: Text('読み込み中...'),
      ),
      error: (e, _) => ListTile(
        leading: const Icon(Icons.error, color: Colors.red),
        title: Text('エラー: $e'),
      ),
    );
  }
}

class _CashoutRequestTile extends ConsumerStatefulWidget {
  const _CashoutRequestTile({required this.request});
  final CashoutRequest request;

  @override
  ConsumerState<_CashoutRequestTile> createState() =>
      _CashoutRequestTileState();
}

class _CashoutRequestTileState extends ConsumerState<_CashoutRequestTile> {
  bool _approving = false;

  Future<void> _approve() async {
    setState(() => _approving = true);
    try {
      await ref
          .read(cashoutRepositoryProvider)
          .approveRequest(widget.request.id!);

      // 当該メンバー・月のポイント表示を更新
      ref.invalidate(monthlyTotalProvider((
        memberId: widget.request.memberId,
        yearMonth: widget.request.yearMonth,
      )));
      // 申請一覧を更新
      ref.invalidate(pendingCashoutRequestsProvider);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              '${widget.request.memberName} の '
              '${widget.request.points} pt 換金を承認しました',
            ),
          ),
        );
      }
    } catch (e) {
      debugPrint('[AdminScreen._approve] $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('承認に失敗しました。再度お試しください')),
        );
        setState(() => _approving = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final req = widget.request;
    final parts = req.yearMonth.split('-');
    final monthLabel = '${parts[0]}年${int.parse(parts[1])}月';
    final requestedDate = AppDateUtils.toDisplayString(req.requestedAt.toLocal());

    return ListTile(
      leading: CircleAvatar(
        backgroundColor: Theme.of(context).colorScheme.primaryContainer,
        child: Text(
          req.memberName.isNotEmpty ? req.memberName[0] : '?',
          style: TextStyle(
            color: Theme.of(context).colorScheme.onPrimaryContainer,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
      title: Text('${req.memberName}  ${req.points} pt'),
      subtitle: Text('$monthLabel分 · $requestedDate'),
      trailing: _approving
          ? const SizedBox(
              width: 24,
              height: 24,
              child: CircularProgressIndicator(strokeWidth: 2),
            )
          : FilledButton(
              onPressed: _approve,
              style: FilledButton.styleFrom(
                visualDensity: VisualDensity.compact,
                backgroundColor: Colors.teal,
              ),
              child: const Text('承認'),
            ),
    );
  }
}

// ── 月次処理タイル ─────────────────────────────────────────────────────────────

class _MonthlyProcessTile extends StatefulWidget {
  const _MonthlyProcessTile({required this.ref});
  final WidgetRef ref;

  @override
  State<_MonthlyProcessTile> createState() => _MonthlyProcessTileState();
}

class _MonthlyProcessTileState extends State<_MonthlyProcessTile> {
  bool _running = false;

  MonthlyProcessUseCase get _useCase =>
      widget.ref.read(monthlyProcessUseCaseProvider);

  Future<void> _runNotification() async {
    setState(() => _running = true);
    try {
      final result = await _useCase.runNotificationManually();
      if (!mounted) return;
      _showNotificationResult(result);
    } finally {
      if (mounted) setState(() => _running = false);
    }
  }

  Future<void> _runCleanup() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('クリーンアップ実行'),
        content: Text(
          '${AppDateUtils.toYearMonthString(AppDateUtils.today())} より '
          '3ヶ月以上前のデータを物理削除します。\n\nよろしいですか？',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('キャンセル'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            style: FilledButton.styleFrom(backgroundColor: Colors.red),
            child: const Text('削除する'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;

    setState(() => _running = true);
    try {
      final result = await _useCase.runCleanupManually();
      if (!mounted) return;
      _showCleanupResult(result);
    } finally {
      if (mounted) setState(() => _running = false);
    }
  }

  void _showNotificationResult(NotificationResult result) {
    final parts = result.targetMonth.split('-');
    final label = '${parts[0]}年${int.parse(parts[1])}月';
    final lines = result.results.isEmpty
        ? ['記録なし']
        : result.results
            .map((r) => '${r.memberName}：${r.totalPoints} pt')
            .toList();

    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: Text('$label 通知送信完了'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (result.alreadyDone)
              const Text('※ すでに通知済みでしたが再送しました',
                  style: TextStyle(color: Colors.orange, fontSize: 12)),
            const SizedBox(height: 8),
            ...lines.map((l) => Text(l)),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('閉じる'),
          ),
        ],
      ),
    );
  }

  void _showCleanupResult(CleanupResult result) {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('クリーンアップ完了'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('基準日：${result.cutoffDate} より前'),
            const SizedBox(height: 4),
            Text('削除件数：${result.deletedCount} 件',
                style: const TextStyle(fontWeight: FontWeight.bold)),
            if (result.alreadyDone) ...[
              const SizedBox(height: 8),
              const Text('※ 今月すでに実行済みでしたが再実行しました',
                  style: TextStyle(color: Colors.orange, fontSize: 12)),
            ],
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('閉じる'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final previousMonth = AppDateUtils.toYearMonthString(
        AppDateUtils.addMonths(AppDateUtils.today(), -1));
    final parts = previousMonth.split('-');
    final prevLabel = '${parts[0]}年${int.parse(parts[1])}月';

    return Column(
      children: [
        ListTile(
          leading: const Icon(Icons.notifications_active, color: Colors.teal),
          title: Text('$prevLabel の確定通知を送信'),
          subtitle: const Text('前月の合計ポイントをシステム通知で表示'),
          trailing: _running
              ? const SizedBox(
                  width: 24,
                  height: 24,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Icon(Icons.play_arrow),
          onTap: _running ? null : _runNotification,
        ),
        const Divider(height: 1),
        ListTile(
          leading: const Icon(Icons.delete_sweep, color: Colors.red),
          title: const Text('古いデータのクリーンアップ'),
          subtitle: const Text('4ヶ月以上前のレコードを物理削除'),
          trailing: _running
              ? const SizedBox(
                  width: 24,
                  height: 24,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Icon(Icons.play_arrow),
          onTap: _running ? null : _runCleanup,
        ),
      ],
    );
  }
}
