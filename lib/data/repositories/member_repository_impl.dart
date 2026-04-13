import '../../domain/models/member.dart';
import '../../domain/repositories/i_member_repository.dart';
import '../datasources/member_datasource.dart';

class MemberRepositoryImpl implements IMemberRepository {
  MemberRepositoryImpl(this._dataSource);

  final MemberDataSource _dataSource;

  @override
  Future<List<Member>> getAllMembers() => _dataSource.getAllMembers();

  @override
  Future<int> addMember(Member member) => _dataSource.insertMember(member);

  @override
  Future<void> updateMember(Member member) => _dataSource.updateMember(member);

  @override
  Future<void> updateMemberOrder(List<Member> members) =>
      _dataSource.updateMemberOrder(members);
}
