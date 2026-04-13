abstract final class AppConstants {
  // ── Database ──────────────────────────────────────────
  static const String dbName = 'kaji_rec.db';
  static const int dbVersion = 1;

  // ── Table names ───────────────────────────────────────
  static const String tableMember = 'members';
  static const String tableChoreItem = 'chore_items';
  static const String tableRecord = 'records';
  static const String tableAppSettings = 'app_settings';

  // ── Common columns ────────────────────────────────────
  static const String colId = 'id';
  static const String colName = 'name';
  static const String colDisplayOrder = 'display_order';

  // ── members columns ───────────────────────────────────
  static const String colIsAdmin = 'is_admin';

  // ── chore_items columns ───────────────────────────────
  static const String colPoints = 'points';
  static const String colIsActive = 'is_active';

  // ── records columns ───────────────────────────────────
  static const String colMemberId = 'member_id';
  static const String colChoreItemId = 'chore_item_id';
  static const String colRecordDate = 'record_date';
  static const String colRecordedAt = 'recorded_at';
  static const String colIdempotencyKey = 'idempotency_key';

  // ── app_settings columns ──────────────────────────────
  static const String colKey = 'key';
  static const String colValue = 'value';

  // ── Validation ────────────────────────────────────────
  static const int maxNameLength = 20;
  static const int minPoints = 1;
  static const int maxPoints = 99;

  // ── UI behaviour ─────────────────────────────────────
  static const Duration longPressDuration = Duration(seconds: 3);
  static const Duration debounceDuration = Duration(milliseconds: 500);
}
