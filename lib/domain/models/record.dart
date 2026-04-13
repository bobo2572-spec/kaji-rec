import '../../constants/app_constants.dart';

class Record {
  final int? id;
  final int memberId;
  final int choreItemId;
  final String recordDate;     // YYYY-MM-DD
  final String recordedAt;     // ISO8601 UTC
  final String idempotencyKey; // ${memberId}_${choreItemId}_${epoch}

  const Record({
    this.id,
    required this.memberId,
    required this.choreItemId,
    required this.recordDate,
    required this.recordedAt,
    required this.idempotencyKey,
  });

  Map<String, dynamic> toMap() {
    return {
      if (id != null) AppConstants.colId: id,
      AppConstants.colMemberId: memberId,
      AppConstants.colChoreItemId: choreItemId,
      AppConstants.colRecordDate: recordDate,
      AppConstants.colRecordedAt: recordedAt,
      AppConstants.colIdempotencyKey: idempotencyKey,
    };
  }

  factory Record.fromMap(Map<String, dynamic> map) {
    return Record(
      id: map[AppConstants.colId] as int,
      memberId: map[AppConstants.colMemberId] as int,
      choreItemId: map[AppConstants.colChoreItemId] as int,
      recordDate: map[AppConstants.colRecordDate] as String,
      recordedAt: map[AppConstants.colRecordedAt] as String,
      idempotencyKey: map[AppConstants.colIdempotencyKey] as String,
    );
  }
}
