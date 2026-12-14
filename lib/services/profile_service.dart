import 'package:foodlence/models/additive_model.dart';
import 'package:foodlence/models/allergen_model.dart';
import 'package:foodlence/models/profile_model.dart';
import 'package:foodlence/services/api_service.dart';

class ProfileService {
  final ApiService _api;

  ProfileService({ApiService? api}) : _api = api ?? ApiService.instance;

  Future<List<Allergen>> fetchAllergenCatalog() async {
    final data = await _api.get('/allergens', skipAuth: true) as List<dynamic>;
    return data
        .map((item) => Allergen.fromJson(item as Map<String, dynamic>))
        .toList();
  }

  Future<List<AdditiveModel>> fetchAdditives({
    String query = '',
    int limit = 50,
  }) async {
    final data = await _api.get(
      '/additives',
      skipAuth: true,
      queryParameters: {
        if (query.trim().isNotEmpty) 'q': query.trim(),
        'limit': limit,
      },
    ) as Map<String, dynamic>;
    final items = data['items'] as List<dynamic>? ?? const [];
    return items
        .map((e) => AdditiveModel.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<List<ProfileModel>> fetchProfiles() async {
    final data = await _api.get('/profiles') as Map<String, dynamic>;
    final items = data['items'] as List<dynamic>? ?? const [];
    return items
        .map((item) => ProfileModel.fromJson(item as Map<String, dynamic>))
        .toList();
  }

  Future<ProfileModel> createProfile({
    required String profileName,
    bool isDefault = false,
    List<Map<String, dynamic>> allergens = const [],
    List<String> avoidedAdditiveSlugs = const [],
  }) async {
    final data = await _api.post(
      '/profiles',
      data: {
        'profile_name': profileName.trim(),
        'is_default': isDefault,
        'allergens': allergens,
        'avoided_additive_slugs': avoidedAdditiveSlugs,
      },
    ) as Map<String, dynamic>;
    return ProfileModel.fromJson(data);
  }

  Future<ProfileModel> updateProfile({
    required String profileId,
    String? profileName,
    bool? isDefault,
    List<Map<String, dynamic>>? allergens,
    List<String>? avoidedAdditiveSlugs,
  }) async {
    final payload = <String, dynamic>{};
    if (profileName != null) payload['profile_name'] = profileName.trim();
    if (isDefault != null) payload['is_default'] = isDefault;
    if (allergens != null) payload['allergens'] = allergens;
    if (avoidedAdditiveSlugs != null) {
      payload['avoided_additive_slugs'] = avoidedAdditiveSlugs;
    }

    final data = await _api.patch('/profiles/$profileId', data: payload)
        as Map<String, dynamic>;
    return ProfileModel.fromJson(data);
  }

  Future<ProfileModel> setDefaultProfile(String profileId) async {
    final data = await _api.post('/profiles/$profileId/default')
        as Map<String, dynamic>;
    return ProfileModel.fromJson(data);
  }

  Future<void> deleteProfile(String profileId) async {
    await _api.delete('/profiles/$profileId');
  }
}
