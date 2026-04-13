import '../../constants/app_constants.dart';

class ChoreItem {
  final int? id;
  final String name;
  final int points;
  final int displayOrder;
  final bool isActive;

  const ChoreItem({
    this.id,
    required this.name,
    required this.points,
    this.displayOrder = 0,
    this.isActive = true,
  });

  ChoreItem copyWith({
    int? id,
    String? name,
    int? points,
    int? displayOrder,
    bool? isActive,
  }) {
    return ChoreItem(
      id: id ?? this.id,
      name: name ?? this.name,
      points: points ?? this.points,
      displayOrder: displayOrder ?? this.displayOrder,
      isActive: isActive ?? this.isActive,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      if (id != null) AppConstants.colId: id,
      AppConstants.colName: name,
      AppConstants.colPoints: points,
      AppConstants.colDisplayOrder: displayOrder,
      AppConstants.colIsActive: isActive ? 1 : 0,
    };
  }

  factory ChoreItem.fromMap(Map<String, dynamic> map) {
    return ChoreItem(
      id: map[AppConstants.colId] as int,
      name: map[AppConstants.colName] as String,
      points: map[AppConstants.colPoints] as int,
      displayOrder: map[AppConstants.colDisplayOrder] as int,
      isActive: (map[AppConstants.colIsActive] as int) == 1,
    );
  }
}
