/// 家事項目ごとの月次集計。
class ChoreItemSummary {
  const ChoreItemSummary({
    required this.choreItemId,
    required this.choreItemName,
    required this.points,
    required this.count,
  });

  final int choreItemId;
  final String choreItemName;
  final int points;
  final int count;

  int get subtotal => count * points;
}

/// メンバー・年月単位の月次サマリー。
class MonthlySummary {
  const MonthlySummary({
    required this.memberId,
    required this.yearMonth,
    required this.items,
  });

  final int memberId;
  final String yearMonth; // YYYY-MM
  final List<ChoreItemSummary> items;

  int get totalPoints => items.fold(0, (sum, i) => sum + i.subtotal);
}
