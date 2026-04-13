import 'package:supabase_flutter/supabase_flutter.dart';

import '../../constants/supabase_constants.dart';
import '../../domain/models/member.dart';
import '../../domain/repositories/i_member_repository.dart';

class SupabaseMemberRepository implements IMemberRepository {
  SupabaseMemberRepository(this._familyId);

  final String _familyId;
  SupabaseClient get _client => Supabase.instance.client;

  @override
  Future<List<Member>> getAllMembers() async {
    final rows = await _client
        .from(SupabaseConstants.tableMembers)
        .select('id, name, display_order')
        .eq('family_id', _familyId)
        .order('display_order');
    return rows
        .map((r) => Member(
              id: r['id'] as int,
              name: r['name'] as String,
              displayOrder: r['display_order'] as int,
            ))
        .toList();
  }

  @override
  Future<int> addMember(Member member) async {
    final rows = await _client
        .from(SupabaseConstants.tableMembers)
        .insert({
          'family_id': _familyId,
          'name': member.name,
          'display_order': member.displayOrder,
        })
        .select('id');
    return rows.first['id'] as int;
  }

  @override
  Future<void> updateMember(Member member) async {
    await _client
        .from(SupabaseConstants.tableMembers)
        .update({'name': member.name})
        .eq('id', member.id!);
  }

  @override
  Future<void> updateMemberOrder(List<Member> members) async {
    for (final m in members) {
      await _client
          .from(SupabaseConstants.tableMembers)
          .update({'display_order': m.displayOrder})
          .eq('id', m.id!);
    }
  }
}
