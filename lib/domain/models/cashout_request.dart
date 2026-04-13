/// 換金申請レコード。
class CashoutRequest {
  const CashoutRequest({
    this.id,
    required this.familyId,
    required this.memberId,
    required this.memberName,
    required this.points,
    this.status = 'pending',
    required this.requestedAt,
    this.approvedAt,
    required this.yearMonth,
  });

  final int? id;
  final String familyId;
  final int memberId;
  final String memberName;
  final int points;

  /// 'pending' | 'approved'
  final String status;
  final DateTime requestedAt;
  final DateTime? approvedAt;

  /// "YYYY-MM" — 差し引く対象月
  final String yearMonth;

  factory CashoutRequest.fromJson(Map<String, dynamic> json) {
    return CashoutRequest(
      id: json['id'] as int?,
      familyId: json['family_id'] as String,
      memberId: json['member_id'] as int,
      memberName: json['member_name'] as String,
      points: json['points'] as int,
      status: json['status'] as String,
      requestedAt: DateTime.parse(json['requested_at'] as String),
      approvedAt: json['approved_at'] != null
          ? DateTime.parse(json['approved_at'] as String)
          : null,
      yearMonth: json['year_month'] as String,
    );
  }
}
