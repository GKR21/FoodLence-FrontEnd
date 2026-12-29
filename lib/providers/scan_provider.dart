import 'package:flutter/foundation.dart';
import 'package:foodlence/models/scan_result_model.dart';
import 'package:foodlence/services/api_service.dart';
import 'package:foodlence/services/history_service.dart';
import 'package:foodlence/services/scan_service.dart';

class ScanProvider extends ChangeNotifier {
  final ScanService _scanService;
  final HistoryService _historyService;

  AnalysisResultModel? _latestResult;
  bool _isAnalyzing = false;
  String? _error;

  ScanProvider({
    ScanService? scanService,
    HistoryService? historyService,
  })  : _scanService = scanService ?? ScanService(),
        _historyService = historyService ?? HistoryService();

  AnalysisResultModel? get latestResult => _latestResult;
  bool get isAnalyzing => _isAnalyzing;
  String? get error => _error;

  Future<AnalysisResultModel?> analyzeLabel({
    required String rawOcrText,
    String? productName,
    String? profileId,
    String ocrEngine = 'manual_entry',
    double? ocrConfidence,
  }) async {
    _isAnalyzing = true;
    _error = null;
    notifyListeners();

    try {
      final result = await _scanService.analyzeLabel(
        rawOcrText: rawOcrText,
        productName: productName,
        profileId: profileId,
        ocrEngine: ocrEngine,
        ocrConfidence: ocrConfidence,
      );
      _latestResult = result;
      _isAnalyzing = false;
      notifyListeners();
      return result;
    } on ApiException catch (e) {
      _error = e.message;
      _isAnalyzing = false;
      notifyListeners();
      return null;
    } catch (e) {
      _error = 'Analysis failed: $e';
      _isAnalyzing = false;
      notifyListeners();
      return null;
    }
  }

  /// Zero-rescan multi-profile re-evaluation via GET /api/v1/history/{scan_id}?profile_id=...
  Future<AnalysisResultModel?> reEvaluateLatestForProfile(String profileId) async {
    final current = _latestResult;
    if (current == null || current.scanId.isEmpty) return null;

    _isAnalyzing = true;
    _error = null;
    notifyListeners();

    try {
      final updated = await _historyService.fetchScanDetail(
        current.scanId,
        profileId: profileId,
      );
      _latestResult = updated;
      _isAnalyzing = false;
      notifyListeners();
      return updated;
    } on ApiException catch (e) {
      _error = e.message;
      _isAnalyzing = false;
      notifyListeners();
      return null;
    } catch (e) {
      _error = 'Re-evaluation failed: $e';
      _isAnalyzing = false;
      notifyListeners();
      return null;
    }
  }

  void setLatestResult(AnalysisResultModel? result) {
    _latestResult = result;
    notifyListeners();
  }

  void clear() {
    _latestResult = null;
    _error = null;
    _isAnalyzing = false;
    notifyListeners();
  }
}
