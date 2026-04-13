import 'package:supabase_flutter/supabase_flutter.dart';

import '../../constants/supabase_constants.dart';
import '../../domain/models/cashout_request.dart';

class SupabaseCashoutRepository {
  SupabaseCashoutRepository(this._familyId);

  final String _familyId;
  SupabaseClient get _client => Supabase.instance.client;

  // ── 申請 ─────────────────────────────────────────────────────────────────

  Future<void> submitRequest({
    required int memberId,
    required String memberName,
    required int points,
    required String yearMonth,
  }) async {
    await _client.from(SupabaseConstants.tableCashoutRequests).insert({
      'family_id': _familyId,
      'member_id': memberId,
      'member_name': memberName,
      'points': points,
      'year_month': yearMonth,
    });
  }

  // ── 管理者：保留中一覧 ────────────────────────────────────────────────────

  Future<List<CashoutRequest>> getPendingRequests() async {
    final rows = await _client
        .from(SupabaseConstants.tableCashoutRequests)
        .select()
        .eq('family_id', _familyId)
        .eq('status', 'pending')
        .order('requested_at');
    return rows.map((r) => CashoutRequest.fromJson(r)).toList();
  }

  // ── 管理者：承認 ─────────────────────────────────────────────────────────

  Future<void> approveRequest(int id) async {
    await _client
        .from(SupabaseConstants.tableCashoutRequests)
        .update({
          'status': 'approved',
          'approved_at': DateTime.now().toUtc().toIso8601String(),
        })
        .eq('id', id);
  }

  // ── 月の承認済み合計（monthlyTotal の差し引き用） ────────────────────────

  Future<int> getApprovedTotal(int memberId, String yearMonth) async {
    final rows = await _client
        .from(SupabaseConstants.tableCashoutRequests)
        .select('points')
        .eq('family_id', _familyId)
        .eq('member_id', memberId)
        .eq('year_month', yearMonth)
        .eq('status', 'approved');
    return rows.fold<int>(0, (sum, r) => sum + (r['points'] as int));
  }
}
