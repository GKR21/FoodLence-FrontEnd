import 'package:foodlence/models/scan_model.dart';
import 'package:foodlence/models/scan_result_model.dart';
import 'package:foodlence/services/api_service.dart';

class HistoryPageResult {
  final List<ScanItem> items;
  final int total;

  const HistoryPageResult({required this.items, required this.total});
}

class HistoryService {
  final ApiService _api;

  HistoryService({ApiService? api}) : _api = api ?? ApiService.instance;

  Future<HistoryPageResult> fetchHistory({
    String? verdict,
    String? search,
    String? profileId,
    int limit = 25,
    int offset = 0,
  }) async {
    final data = await _api.get(
      '/history',
      queryParameters: {
        if (verdict != null && verdict.isNotEmpty && verdict != 'all')
          'verdict': verdict,
        if (search != null && search.trim().isNotEmpty) 'q': search.trim(),
        if (profileId != null && profileId.isNotEmpty) 'profile_id': profileId,
        'limit': limit,
        'offset': offset,
      },
    ) as Map<String, dynamic>;

    final rawItems = data['items'] as List<dynamic>? ?? const [];
    return HistoryPageResult(
      items: rawItems
          .map((e) => ScanItem.fromJson(e as Map<String, dynamic>))
          .toList(),
      total: (data['total'] as num?)?.toInt() ?? rawItems.length,
    );
  }

  Future<AnalysisResultModel> fetchScanDetail(
    String scanId, {
    String? profileId,
  }) async {
    final data = await _api.get(
      '/history/$scanId',
      queryParameters: {
        if (profileId != null && profileId.isNotEmpty) 'profile_id': profileId,
      },
    ) as Map<String, dynamic>;
    return AnalysisResultModel.fromJson(data);
  }

  Future<HistoryStatsModel> fetchStats() async {
    final data = await _api.get('/history/stats') as Map<String, dynamic>;
    return HistoryStatsModel.fromJson(data);
  }

  Future<void> deleteScan(String scanId) async {
    await _api.delete('/history/$scanId');
  }
}
