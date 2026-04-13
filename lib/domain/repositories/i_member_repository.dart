import '../models/member.dart';

abstract interface class IMemberRepository {
  Future<List<Member>> getAllMembers();
  Future<int> addMember(Member member);
  Future<void> updateMember(Member member);
  Future<void> updateMemberOrder(List<Member> members);
}
