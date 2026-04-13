/// ログイン中のセッション情報。
class FamilySession {
  const FamilySession({
    required this.familyId,
    required this.familyCode,
    this.memberId,
    this.memberName,
    this.isAdmin = false,
  });

  final String familyId;
  final String familyCode;
  final int? memberId;
  final String? memberName;
  final bool isAdmin;

  bool get isLoggedIn => memberId != null || isAdmin;
}
