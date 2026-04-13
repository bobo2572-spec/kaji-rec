/// マトリクス表示用の家事項目情報。
class ChoreItemInfo {
  const ChoreItemInfo({required this.id, required this.name});
  final int id;
  final String name;
}

/// 月ごとの実施マトリクスデータ。
/// recordedKeys = '${choreItemId}_${YYYY-MM-DD}' の Set。
class MonthlyMatrix {
  const MonthlyMatrix({
    required this.items,
    required this.recordedKeys,
    required this.yearMonth,
    required this.daysInMonth,
  });

  final List<ChoreItemInfo> items; // display_order 順
  final Set<String> recordedKeys;
  final String yearMonth; // YYYY-MM
  final int daysInMonth;

  bool isDone(int choreItemId, String dateStr) =>
      recordedKeys.contains('${choreItemId}_$dateStr');
}
