import 'package:flutter/material.dart';

import '../../../l10n/app_localizations.dart';
import '../data/wallet_models.dart';

IconData walletIcon(WalletType type) => switch (type) {
      WalletType.cash => Icons.payments_outlined,
      WalletType.bank => Icons.credit_card,
      WalletType.mobile => Icons.phone_iphone,
    };

String walletTypeLabel(AppLocalizations t, WalletType type) => switch (type) {
      WalletType.cash => t.walletCash,
      WalletType.bank => t.walletBank,
      WalletType.mobile => t.walletMobile,
    };
