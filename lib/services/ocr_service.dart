import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';
import 'package:image_picker/image_picker.dart';

/// Result returned by on-device Google ML Kit OCR after capturing or uploading a label image.
class OcrScanResult {
  final String imagePath;
  final String extractedText;
  final String source; // 'camera' or 'gallery'

  const OcrScanResult({
    required this.imagePath,
    required this.extractedText,
    required this.source,
  });
}

/// On-device Camera/Gallery picker + Google ML Kit Text Recognition service.
class OcrService {
  OcrService._();

  static final ImagePicker _picker = ImagePicker();

  static Future<OcrScanResult?> scanFromCamera() {
    return _pickAndRecognize(ImageSource.camera);
  }

  static Future<OcrScanResult?> scanFromGallery() {
    return _pickAndRecognize(ImageSource.gallery);
  }

  static Future<OcrScanResult?> _pickAndRecognize(ImageSource source) async {
    final XFile? picked = await _picker.pickImage(
      source: source,
      imageQuality: 90,
      maxWidth: 2048,
      maxHeight: 2048,
    );
    if (picked == null) return null;

    final inputImage = InputImage.fromFilePath(picked.path);
    final recognizer = TextRecognizer(script: TextRecognitionScript.latin);
    try {
      final recognized = await recognizer.processImage(inputImage);
      final cleaned = recognized.text
          .replaceAll(RegExp(r'\s+'), ' ')
          .trim();
      return OcrScanResult(
        imagePath: picked.path,
        extractedText: cleaned,
        source: source == ImageSource.camera ? 'camera' : 'gallery',
      );
    } finally {
      await recognizer.close();
    }
  }
}
