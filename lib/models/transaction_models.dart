class TransactionsPayload {
  final bool success;
  final List<TransactionEntry> items;
  final String message;

  TransactionsPayload({
    required this.success,
    required this.items,
    required this.message,
  });

  factory TransactionsPayload.fromJson(Map<String, dynamic> json) {
    final data = (json['data'] is List ? json['data'] as List : const [])
        .whereType<Map>()
        .map((e) => TransactionEntry.fromJson(Map<String, dynamic>.from(e)))
        .toList();
    return TransactionsPayload(
      success: json['success'] == true,
      items: data,
      message: (json['message'] ?? '').toString(),
    );
  }
}

class TransactionEntry {
  final int id;
  final int userId;
  final String crBalance; // "6000.00"
  final String drBalance; // "150.00"
  final int? grabLeadId;
  final int? studentGetCourseId; // note: api key is "stuentgetcourse_id"
  final int? transactionsId; // key: "trasactions_id"
  final String reason;
  final String createdAt;

  TransactionEntry({
    required this.id,
    required this.userId,
    required this.crBalance,
    required this.drBalance,
    required this.grabLeadId,
    required this.studentGetCourseId,
    required this.transactionsId,
    required this.reason,
    required this.createdAt,
  });

  factory TransactionEntry.fromJson(Map<String, dynamic> json) {
    // The server sends some numbers as text.
    int? int_(dynamic v) =>
        v is num ? v.toInt() : num.tryParse('${v ?? ''}')?.toInt();

    return TransactionEntry(
      id: int_(json['id']) ?? 0,
      userId: int_(json['user_id']) ?? 0,
      crBalance: (json['cr_balance'] ?? '0').toString(),
      drBalance: (json['dr_balance'] ?? '0').toString(),
      grabLeadId: int_(json['grablead_id']),
      studentGetCourseId: int_(json['stuentgetcourse_id']),
      transactionsId: int_(json['trasactions_id']),
      reason: (json['reason'] ?? '').toString(),
      createdAt: (json['created_at'] ?? '').toString(),
    );
  }

  double get credit => double.tryParse(crBalance) ?? 0.0;
  double get debit => double.tryParse(drBalance) ?? 0.0;
  bool get isCredit => credit > 0;
  bool get isDebit => debit > 0;
}
