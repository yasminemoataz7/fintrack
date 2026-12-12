import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/receipt_scanner.dart';

/// Tests replace this with a fake that returns fixed text.
final receiptScannerProvider = Provider<ReceiptScanner>((ref) => MlKitReceiptScanner());
