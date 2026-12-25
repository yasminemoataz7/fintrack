import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_theme.dart';
import '../../../l10n/app_localizations.dart';
import '../logic/receipt_providers.dart';

/// The photo that was just scanned, read from the phone.
class PickedReceiptThumbnail extends StatelessWidget {
  const PickedReceiptThumbnail({super.key, required this.path});

  final String path;

  @override
  Widget build(BuildContext context) => _Thumbnail(image: FileImage(File(path)));
}

/// The receipt of a saved transaction: the copy still on the phone if it is
/// waiting to be uploaded, otherwise the one in Storage.
class SavedReceiptThumbnail extends ConsumerWidget {
  const SavedReceiptThumbnail({super.key, required this.transactionId, this.remotePath});

  final String transactionId;
  final String? remotePath;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = AppLocalizations.of(context);
    final receipt = ref.watch(
      savedReceiptProvider((transactionId: transactionId, remotePath: remotePath)),
    );
    return receipt.when(
      loading: () => const _Box(child: CircularProgressIndicator()),
      error: (_, __) => _Message(t.receiptViewFailed),
      data: (saved) {
        if (saved == null) return const SizedBox.shrink();
        final local = saved.localPath;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(t.receiptSaved, style: const TextStyle(color: AppColors.grey)),
            const SizedBox(height: 8),
            _Thumbnail(image: local != null ? FileImage(File(local)) : NetworkImage(saved.url!)),
          ],
        );
      },
    );
  }
}

/// A small preview; tapping it opens the photo full screen with pinch to zoom.
class _Thumbnail extends StatelessWidget {
  const _Thumbnail({required this.image});

  final ImageProvider image;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    return Semantics(
      button: true,
      label: t.viewReceipt,
      child: InkWell(
        key: const Key('receipt-thumbnail'),
        borderRadius: BorderRadius.circular(AppTheme.radius),
        onTap: () => showDialog<void>(
          context: context,
          builder: (_) => Dialog.fullscreen(child: _FullReceipt(image: image)),
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(AppTheme.radius),
          child: _ReceiptImage(image: image, height: 160, fit: BoxFit.cover),
        ),
      ),
    );
  }
}

class _FullReceipt extends StatelessWidget {
  const _FullReceipt({required this.image});

  final ImageProvider image;

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: Text(AppLocalizations.of(context).viewReceipt)),
        body: InteractiveViewer(
          maxScale: 5,
          child: Center(child: _ReceiptImage(image: image, fit: BoxFit.contain)),
        ),
      );
}

/// An image with a spinner while it loads and a message if it cannot.
class _ReceiptImage extends StatelessWidget {
  const _ReceiptImage({required this.image, required this.fit, this.height});

  final ImageProvider image;
  final BoxFit fit;
  final double? height;

  @override
  Widget build(BuildContext context) => Image(
        image: image,
        height: height,
        width: double.infinity,
        fit: fit,
        loadingBuilder: (context, child, progress) =>
            progress == null ? child : const _Box(child: CircularProgressIndicator()),
        errorBuilder: (context, _, __) => _Message(AppLocalizations.of(context).receiptViewFailed),
      );
}

class _Box extends StatelessWidget {
  const _Box({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => SizedBox(height: 160, child: Center(child: child));
}

class _Message extends StatelessWidget {
  const _Message(this.text);

  final String text;

  @override
  Widget build(BuildContext context) =>
      _Box(child: Text(text, textAlign: TextAlign.center, style: const TextStyle(color: AppColors.grey)));
}
