class ClientWalletRow {
  const ClientWalletRow({
    required this.clientId,
    required this.clientName,
    required this.orderCount,
    required this.chargedCents,
    required this.expensesCents,
  });

  final int clientId;
  final String clientName;
  final int orderCount;
  final int chargedCents;
  final int expensesCents;

  int get balanceCents => chargedCents - expensesCents;

  factory ClientWalletRow.fromMap(Map<String, Object?> map) {
    return ClientWalletRow(
      clientId: (map['client_id'] as num).toInt(),
      clientName: (map['client_name'] as String?) ?? '',
      orderCount: (map['order_count'] as num?)?.toInt() ?? 0,
      chargedCents: (map['charged_cents'] as num?)?.toInt() ?? 0,
      expensesCents: (map['expenses_cents'] as num?)?.toInt() ?? 0,
    );
  }
}

class WalletReport {
  const WalletReport({
    required this.startDate,
    required this.endDate,
    required this.rows,
  });

  final DateTime startDate;
  final DateTime endDate;
  final List<ClientWalletRow> rows;

  int get totalOrders => rows.fold<int>(0, (sum, r) => sum + r.orderCount);
  int get totalChargedCents =>
      rows.fold<int>(0, (sum, r) => sum + r.chargedCents);
  int get totalExpensesCents =>
      rows.fold<int>(0, (sum, r) => sum + r.expensesCents);
  int get totalBalanceCents => totalChargedCents - totalExpensesCents;
}
