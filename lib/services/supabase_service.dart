import 'package:supabase_flutter/supabase_flutter.dart';

import '../constants/supabase_constants.dart';
import '../domain/models/family_session.dart';
import '../utils/date_utils.dart';

class SupabaseService {
  SupabaseService._();
  static final SupabaseService instance = SupabaseService._();

  SupabaseClient get client => Supabase.instance.client;

  // ── 家族コード検索 ────────────────────────────────────────────────────────

  Future<Map<String, dynamic>?> findFamily(String familyCode) async {
    final rows = await client
        .from(SupabaseConstants.tableFamilies)
        .select('id, family_code, name, admin_pin')
        .eq('family_code', familyCode)
        .limit(1);
    if (rows.isEmpty) return null;
    return rows.first;
  }

  // ── 家族作成 ──────────────────────────────────────────────────────────────

  /// 家族名・家族コード（3桁）・管理者PINで家族を作成。
  Future<Map<String, dynamic>> createFamily({
    required String familyName,
    required String familyCode,
    required String adminPin,
  }) async {
    // 重複確認
    final existing = await client
        .from(SupabaseConstants.tableFamilies)
        .select('id')
        .eq('family_code', familyCode)
        .limit(1);
    if (existing.isNotEmpty) {
      throw Exception('その家族コードは既に使われています');
    }

    final rows = await client
        .from(SupabaseConstants.tableFamilies)
        .insert({
          'family_code': familyCode,
          'name': familyName,
          'admin_pin': adminPin,
        })
        .select('id, family_code, name, admin_pin');
    return rows.first;
  }

  // ── メンバー一覧取得 ──────────────────────────────────────────────────────

  Future<List<Map<String, dynamic>>> getMembers(String familyId) async {
    return await client
        .from(SupabaseConstants.tableMembers)
        .select('id, name, display_order')
        .eq('family_id', familyId)
        .order('display_order');
  }

  // ── ログイン検証 ──────────────────────────────────────────────────────────

  Future<FamilySession?> loginAsMember({
    required String familyCode,
    required int memberId,
    required String memberName,
  }) async {
    final family = await findFamily(familyCode);
    if (family == null) return null;
    return FamilySession(
      familyId: family['id'] as String,
      familyCode: familyCode,
      memberId: memberId,
      memberName: memberName,
    );
  }

  // ── 古いデータのクリーンアップ ────────────────────────────────────────────

  /// fp_records・fp_cashout_requests の4ヶ月以上前のデータを削除する。
  /// アプリ起動時にセッション確立後に呼ぶ。
  Future<void> cleanupOldData(String familyId) async {
    final today = AppDateUtils.today();
    // 当月1日の3ヶ月前 = 4ヶ月以上前が削除対象
    final cutoffDate = AppDateUtils.addMonths(
        DateTime(today.year, today.month, 1), -3);
    final cutoffDateStr = AppDateUtils.toDateString(cutoffDate);
    final cutoffYearMonth = AppDateUtils.toYearMonthString(cutoffDate);

    // fp_records クリーンアップ（record_date 基準）
    await client
        .from(SupabaseConstants.tableRecords)
        .delete()
        .eq('family_id', familyId)
        .lt('record_date', cutoffDateStr);

    // fp_cashout_requests クリーンアップ（year_month 基準）
    await client
        .from(SupabaseConstants.tableCashoutRequests)
        .delete()
        .eq('family_id', familyId)
        .lt('year_month', cutoffYearMonth);
  }

  Future<FamilySession?> loginAsAdmin({
    required String familyCode,
    required String pin,
  }) async {
    final family = await findFamily(familyCode);
    if (family == null) return null;
    if (family['admin_pin'] != pin) return null;
    return FamilySession(
      familyId: family['id'] as String,
      familyCode: familyCode,
      isAdmin: true,
    );
  }
}
