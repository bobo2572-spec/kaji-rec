import '../../constants/app_constants.dart';

class Member {
  final int? id;
  final String name;
  final bool isAdmin;
  final int displayOrder;

  const Member({
    this.id,
    required this.name,
    this.isAdmin = false,
    this.displayOrder = 0,
  });

  Member copyWith({
    int? id,
    String? name,
    bool? isAdmin,
    int? displayOrder,
  }) {
    return Member(
      id: id ?? this.id,
      name: name ?? this.name,
      isAdmin: isAdmin ?? this.isAdmin,
      displayOrder: displayOrder ?? this.displayOrder,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      if (id != null) AppConstants.colId: id,
      AppConstants.colName: name,
      AppConstants.colIsAdmin: isAdmin ? 1 : 0,
      AppConstants.colDisplayOrder: displayOrder,
    };
  }

  factory Member.fromMap(Map<String, dynamic> map) {
    return Member(
      id: map[AppConstants.colId] as int,
      name: map[AppConstants.colName] as String,
      isAdmin: (map[AppConstants.colIsAdmin] as int? ?? 0) == 1,
      displayOrder: map[AppConstants.colDisplayOrder] as int,
    );
  }
}
