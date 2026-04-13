/// 1日の中の家事項目1件分の記録。
class DailyChoreRecord {
  const DailyChoreRecord({
    required this.choreItemName,
    required this.points,
    required this.count,
  });

  final String choreItemName;
  final int points;
  final int count;

  int get subtotal => count * points;
}

/// 日別履歴の1日エントリー。
class DailyHistoryEntry {
  const DailyHistoryEntry({
    required this.date,
    required this.records,
  });

  final String date; // YYYY-MM-DD
  final List<DailyChoreRecord> records;

  int get dayTotal => records.fold(0, (sum, r) => sum + r.subtotal);
}
