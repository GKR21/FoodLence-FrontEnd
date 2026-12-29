import 'package:flutter/foundation.dart';
import 'package:foodlence/models/scan_model.dart';
import 'package:foodlence/models/scan_result_model.dart';
import 'package:foodlence/services/api_service.dart';
import 'package:foodlence/services/history_service.dart';

class HistoryProvider extends ChangeNotifier {
  final HistoryService _service;

  List<ScanItem> _items = const [];
  int _total = 0;
  HistoryStatsModel _stats = const HistoryStatsModel();
  bool _isLoading = false;
  String? _error;

  HistoryProvider({HistoryService? service})
      : _service = service ?? HistoryService();

  List<ScanItem> get items => List.unmodifiable(_items);
  int get total => _total;
  HistoryStatsModel get stats => _stats;
  bool get isLoading => _isLoading;
  String? get error => _error;

  Future<void> loadHistory({
    String? verdict,
    String? search,
    String? profileId,
    int limit = 25,
  }) async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      final results = await Future.wait([
        _service.fetchHistory(
          verdict: verdict,
          search: search,
          profileId: profileId,
          limit: limit,
        ),
        _service.fetchStats(),
      ]);
      final page = results[0] as HistoryPageResult;
      _items = page.items;
      _total = page.total;
      _stats = results[1] as HistoryStatsModel;
    } on ApiException catch (e) {
      _error = e.message;
    } catch (e) {
      _error = 'Failed to load history: $e';
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<AnalysisResultModel?> fetchDetail(
    String scanId, {
    String? profileId,
  }) async {
    try {
      return await _service.fetchScanDetail(scanId, profileId: profileId);
    } on ApiException catch (e) {
      _error = e.message;
      notifyListeners();
      return null;
    } catch (e) {
      _error = 'Failed to load scan details: $e';
      notifyListeners();
      return null;
    }
  }

  Future<bool> deleteScan(String scanId) async {
    try {
      await _service.deleteScan(scanId);
      _items = _items.where((i) => i.scanId != scanId).toList();
      _total = (_total > 0) ? _total - 1 : 0;
      try {
        _stats = await _service.fetchStats();
      } catch (_) {
        // Deletion succeeded; stats will refresh on next load.
      }
      notifyListeners();
      return true;
    } on ApiException catch (e) {
      _error = e.message;
      notifyListeners();
      return false;
    } catch (e) {
      _error = 'Failed to delete scan: $e';
      notifyListeners();
      return false;
    }
  }

  void clear() {
    _items = const [];
    _total = 0;
    _stats = const HistoryStatsModel();
    _error = null;
    notifyListeners();
  }
}
