import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../constants/app_constants.dart';
import '../../../domain/models/member.dart';
import '../../../utils/date_utils.dart';
import '../../providers/cashout_providers.dart';
import '../../providers/providers.dart';
import '../../providers/record_providers.dart';
import '../../providers/session_provider.dart';
import '../../widgets/coin_bag_painter.dart';
import '../../widgets/error_fallback.dart';
import '../../../services/supabase_service.dart';
import '../admin/admin_screen.dart';
import '../login/login_screen.dart';
import '../login/member_select_screen.dart';
import '../record/record_screen.dart';

class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final membersAsync = ref.watch(membersNotifierProvider);
    final session = ref.watch(sessionProvider);
    // 古いデータを自動クリーンアップ（fp_records・fp_cashout_requests 4ヶ月以上前）
    ref.watch(dataCleanupProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('家事記録'),
        actions: [
          // 管理者のみ設定アイコンを表示
          if (session?.isAdmin == true) const _AdminEntryButton(),
          // メンバー切替ボタン
          IconButton(
            icon: const Icon(Icons.people),
            tooltip: 'メンバー切替',
            onPressed: () async {
              final familyCode = session?.familyCode;
              if (familyCode == null) return;
              final family =
                  await SupabaseService.instance.findFamily(familyCode);
              if (family == null || !context.mounted) return;
              Navigator.of(context).pushAndRemoveUntil(
                MaterialPageRoute(
                  builder: (_) => MemberSelectScreen(
                    familyId: family['id'] as String,
                    familyCode: familyCode,
                    adminPin: family['admin_pin'] as String,
                  ),
                ),
                (route) => route.isFirst,
              );
            },
          ),
          // ログアウトボタン
          IconButton(
            icon: const Icon(Icons.logout),
            tooltip: 'ログアウト',
            onPressed: () {
              ref.read(sessionProvider.notifier).state = null;
              Navigator.of(context).pushAndRemoveUntil(
                MaterialPageRoute(builder: (_) => const LoginScreen()),
                (route) => false,
              );
            },
          ),
        ],
      ),
      body: membersAsync.when(
        data: (members) {
          // メンバーログインは自分のカードのみ表示
          final visibleMembers = (session?.isAdmin == true)
              ? members
              : members
                  .where((m) => m.id == session?.memberId)
                  .toList();

          if (visibleMembers.isEmpty) {
            return const Center(
              child: Text('メンバーが登録されていません\n（管理者画面から追加してください）',
                  textAlign: TextAlign.center),
            );
          }
          return GridView.builder(
            padding: const EdgeInsets.all(16),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              crossAxisSpacing: 12,
              mainAxisSpacing: 12,
            ),
            itemCount: visibleMembers.length,
            itemBuilder: (context, index) =>
                _MemberCard(member: visibleMembers[index]),
          );
        },
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, st) => ErrorFallback(error: e, stackTrace: st),
      ),
    );
  }
}

// ── 管理者画面への秘密の入り口（3秒長押し） ──────────────────────────────────

class _AdminEntryButton extends StatefulWidget {
  const _AdminEntryButton();

  @override
  State<_AdminEntryButton> createState() => _AdminEntryButtonState();
}

class _AdminEntryButtonState extends State<_AdminEntryButton> {
  Timer? _timer;

  void _onTapDown(TapDownDetails _) {
    _timer = Timer(AppConstants.longPressDuration, () {
      if (mounted) {
        Navigator.of(context).push(
          MaterialPageRoute(builder: (_) => const AdminScreen()),
        );
      }
    });
  }

  void _onTapUp(TapUpDetails _) => _timer?.cancel();
  void _onTapCancel() => _timer?.cancel();

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTapDown: _onTapDown,
      onTapUp: _onTapUp,
      onTapCancel: _onTapCancel,
      child: const Padding(
        padding: EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        child: Icon(Icons.settings),
      ),
    );
  }
}

// ── メンバーカード ─────────────────────────────────────────────────────────────

/// コイン袋のアニメーションのため ConsumerStatefulWidget で実装。
class _MemberCard extends ConsumerStatefulWidget {
  const _MemberCard({required this.member});

  final Member member;

  @override
  ConsumerState<_MemberCard> createState() => _MemberCardState();
}

class _MemberCardState extends ConsumerState<_MemberCard>
    with TickerProviderStateMixin {
  late final AnimationController _bounceCtrl;
  late final AnimationController _animCtrl; // 連続ループ（オーラ・光線・スパークル用）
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
        tween: Tween(begin: 1.0, end: 1.28)
            .chain(CurveTween(curve: Curves.easeOut)),
        weight: 35,
      ),
      TweenSequenceItem(
        tween: Tween(begin: 1.28, end: 1.0)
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

  @override
  Widget build(BuildContext context) {
    final yearMonth = AppDateUtils.toYearMonthString(AppDateUtils.today());
    final providerKey = (memberId: widget.member.id!, yearMonth: yearMonth);

    // ポイントが増えたらバウンス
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

    return Card(
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () {
          Navigator.of(context).push(
            MaterialPageRoute(
              builder: (_) => RecordScreen(member: widget.member),
            ),
          );
        },
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              // ── アニメーション付きコイン袋 ──────────────────────────────────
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
                      width: 68,
                      height: 76,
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
              const SizedBox(height: 8),
              Text(
                widget.member.name,
                style: Theme.of(context).textTheme.titleMedium,
                textAlign: TextAlign.center,
                overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(height: 4),
              Text(
                '当月 $total pt',
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: Theme.of(context).colorScheme.primary,
                      fontWeight: FontWeight.bold,
                    ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
