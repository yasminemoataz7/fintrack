import 'dart:async';

import '../../../core/sync/sync_models.dart';
import '../../../core/sync/sync_service.dart';

/// Asks the Edge Function `train-category-model` to retrain the user's
/// Naive Bayes model, then downloads the new model through sync.
///
/// Called a few seconds after the user saves category choices (batched),
/// or by hand from the Categorisation test screen.
class CategoryModelTrainer {
  CategoryModelTrainer({
    required SyncService sync,
    required Future<Map<String, dynamic>?> Function() callEdgeFunction,
    this.delay = const Duration(seconds: 10),
  })  : _sync = sync,
        _call = callEdgeFunction;

  final SyncService _sync;
  final Future<Map<String, dynamic>?> Function() _call;

  /// Wait this long after the last choice, so several choices train once.
  final Duration delay;

  Timer? _timer;
  Future<String>? _running;

  /// Train soon (debounced).
  void schedule() {
    _timer?.cancel();
    _timer = Timer(delay, trainNow);
  }

  /// Upload choices → train on the server → download the model.
  /// Returns a short message for the UI.
  Future<String> trainNow() => _running ??= _train().whenComplete(() => _running = null);

  Future<String> _train() async {
    // 1. Make sure the latest choices are on the server.
    final pushed = await _sync.syncNow();
    if (pushed.state != SyncState.idle) {
      return 'Offline: the model will be trained when you are back online.';
    }
    try {
      // 2. Train on the server.
      final result = await _call();
      // 3. Download the new model.
      await _sync.syncNow();
      final n = result?['trained_on'];
      final acc = result?['accuracy'];
      final accText = acc is num ? ', accuracy ${(acc * 100).round()}%' : '';
      return 'Model trained on ${n ?? '?'} choices$accText.';
    } catch (e) {
      return 'Training failed: $e';
    }
  }

  void dispose() => _timer?.cancel();
}
