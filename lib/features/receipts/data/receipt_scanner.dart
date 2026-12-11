import 'package:flutter/foundation.dart';
import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';
import 'package:image_picker/image_picker.dart';

enum ReceiptSource { camera, gallery }

/// What the scanner read from one photo.
class ReceiptScan {
  const ReceiptScan({required this.text, required this.imagePath});

  /// All text found, one line per row.
  final String text;

  /// Where the photo is on the phone. Kept so the receipt can be uploaded
  /// later (week 6, once the Storage bucket exists).
  final String imagePath;
}

/// Gets a receipt photo and reads its text. Screens use this, never the plugins.
abstract class ReceiptScanner {
  /// Returns null when the user closes the camera or gallery without a photo.
  /// Throws if the photo cannot be opened or read.
  Future<ReceiptScan?> scan(ReceiptSource source);
}

/// Camera or gallery with `image_picker`, then Google ML Kit on the phone.
///
/// ML Kit's text model reads Latin letters and digits (0-9). Arabic words in
/// a photo are not recognised, so on Arabic receipts the amounts and dates
/// are still found but the shop name often is not.
class MlKitReceiptScanner implements ReceiptScanner {
  MlKitReceiptScanner({ImagePicker? picker}) : _picker = picker ?? ImagePicker();

  final ImagePicker _picker;

  @override
  Future<ReceiptScan?> scan(ReceiptSource source) async {
    final photo = await _picker.pickImage(
      source: source == ReceiptSource.camera ? ImageSource.camera : ImageSource.gallery,
      maxWidth: 2400, // enough for small print, and not slow
      imageQuality: 90,
    );
    if (photo == null) return null;

    final recognizer = TextRecognizer(script: TextRecognitionScript.latin);
    try {
      final result = await recognizer.processImage(InputImage.fromFilePath(photo.path));
      // Debug builds only: lets a wrong result be traced to the text that was read.
      if (kDebugMode) debugPrint('RECEIPT-OCR-TEXT-START\n${result.text}\nRECEIPT-OCR-TEXT-END');
      return ReceiptScan(text: result.text, imagePath: photo.path);
    } finally {
      await recognizer.close();
    }
  }
}
