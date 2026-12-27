enum WalletType { cash, bank, mobile }

/// Mirrors the `wallets` table.
class Wallet {
  const Wallet({
    required this.id,
    required this.name,
    required this.type,
    required this.balance,
    this.allowNegative = false,
  });

  final String id;
  final String name;
  final WalletType type;
  final double balance;
  final bool allowNegative;

  factory Wallet.fromJson(Map<String, dynamic> j) => Wallet(
        id: j['id'] as String,
        name: j['name'] as String,
        type: WalletType.values.byName(j['type'] as String),
        balance: (j['balance'] as num).toDouble(),
        allowNegative: (j['allow_negative'] as bool?) ?? false,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'type': type.name,
        'balance': balance,
        'allow_negative': allowNegative,
      };

  Wallet copyWith({String? name, WalletType? type, double? balance, bool? allowNegative}) =>
      Wallet(
        id: id,
        name: name ?? this.name,
        type: type ?? this.type,
        balance: balance ?? this.balance,
        allowNegative: allowNegative ?? this.allowNegative,
      );
}

/// Mirrors the `transfers` table: money moved between two of your wallets.
class Transfer {
  const Transfer({
    required this.id,
    required this.fromWalletId,
    required this.toWalletId,
    required this.amount,
    required this.occurredAt,
    this.note,
  });

  final String id;
  final String fromWalletId;
  final String toWalletId;
  final double amount;
  final String? note;
  final DateTime occurredAt;

  factory Transfer.fromJson(Map<String, dynamic> j) => Transfer(
        id: j['id'] as String,
        fromWalletId: j['from_wallet_id'] as String,
        toWalletId: j['to_wallet_id'] as String,
        amount: (j['amount'] as num).toDouble(),
        note: j['note'] as String?,
        occurredAt: DateTime.parse(j['occurred_at'] as String).toLocal(),
      );
}

/// Thrown when a transaction, transfer or delete would push a wallet below
/// zero and the wallet does not allow a negative balance.
/// Extends [ArgumentError] so existing `throwsArgumentError` checks still pass.
class InsufficientFundsException extends ArgumentError {
  InsufficientFundsException(this.walletName) : super('Not enough money in $walletName');

  final String walletName;
}

/// Thrown when deleting a wallet that still has transactions or transfers.
class WalletInUseException implements Exception {
  const WalletInUseException();

  @override
  String toString() => 'This wallet has transactions, so it cannot be deleted';
}
