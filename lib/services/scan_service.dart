import 'package:flutter/foundation.dart';
import 'package:foodlence/models/scan_result_model.dart';
import 'package:foodlence/services/api_service.dart';

class ScanService {
  final ApiService _api;

  ScanService({ApiService? api}) : _api = api ?? ApiService.instance;

  Future<AnalysisResultModel> analyzeLabel({
    required String rawOcrText,
    String? productName,
    String? profileId,
    String ocrEngine = 'manual_entry',
    double? ocrConfidence,
  }) async {
    String? platform;
    if (!kIsWeb) {
      if (defaultTargetPlatform == TargetPlatform.android) {
        platform = 'android';
      } else if (defaultTargetPlatform == TargetPlatform.iOS) {
        platform = 'ios';
      }
    }

    final data = await _api.post(
      '/analyze',
      data: {
        'raw_ocr_text': rawOcrText.trim(),
        if (productName != null && productName.trim().isNotEmpty)
          'product_name': productName.trim(),
        if (profileId != null && profileId.isNotEmpty) 'profile_id': profileId,
        'ocr_engine': ocrEngine,
        if (ocrConfidence != null) 'ocr_confidence': ocrConfidence,
        if (platform != null) 'device_platform': platform,
      },
    ) as Map<String, dynamic>;

    return AnalysisResultModel.fromJson(data);
  }
}
