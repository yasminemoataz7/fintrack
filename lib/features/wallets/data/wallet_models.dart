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
