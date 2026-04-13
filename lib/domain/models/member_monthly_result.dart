/// 通知・管理者画面で使う「メンバー × 月次ポイント」の値オブジェクト。
class MemberMonthlyResult {
  const MemberMonthlyResult({
    required this.memberName,
    required this.totalPoints,
  });

  final String memberName;
  final int totalPoints;
}
