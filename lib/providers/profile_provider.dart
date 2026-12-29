import 'package:flutter/foundation.dart';
import 'package:foodlence/models/additive_model.dart';
import 'package:foodlence/models/allergen_model.dart';
import 'package:foodlence/models/profile_model.dart';
import 'package:foodlence/services/api_service.dart';
import 'package:foodlence/services/profile_service.dart';

class ProfileProvider extends ChangeNotifier {
  final ProfileService _service;

  List<Allergen> _catalog = List<Allergen>.from(Allergen.catalog);
  List<AdditiveModel> _additivesCatalog = const [];
  List<ProfileModel> _profiles = const [];
  bool _isLoading = false;
  String? _error;

  ProfileProvider({ProfileService? service})
      : _service = service ?? ProfileService();

  List<Allergen> get allergenCatalog => List.unmodifiable(_catalog);
  List<AdditiveModel> get additivesCatalog => List.unmodifiable(_additivesCatalog);
  List<ProfileModel> get profiles => List.unmodifiable(_profiles);
  bool get isLoading => _isLoading;
  String? get error => _error;
  bool get canAddProfile => _profiles.length < 5;

  ProfileModel? get activeProfile {
    if (_profiles.isEmpty) return null;
    for (final p in _profiles) {
      if (p.isDefault) return p;
    }
    return _profiles.first;
  }

  Set<String> get allergenIds =>
      activeProfile?.allergens.map((a) => a.code).toSet() ?? const {};

  int get allergenCount => activeProfile?.allergens.length ?? 0;

  bool hasAllergen(String code) =>
      allergenIds.contains(code.toUpperCase().replaceAll('-', '_'));

  Future<void> loadAllergenCatalog() async {
    try {
      final fetched = await _service.fetchAllergenCatalog();
      if (fetched.isNotEmpty) {
        _catalog = fetched;
        notifyListeners();
      }
    } catch (_) {
      // Keep built-in fallback catalog if offline.
    }
  }

  Future<void> loadAdditivesCatalog({String query = ''}) async {
    try {
      _additivesCatalog = await _service.fetchAdditives(query: query, limit: 60);
      notifyListeners();
    } catch (_) {}
  }

  Future<void> loadProfiles() async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      await loadAllergenCatalog();
      _profiles = await _service.fetchProfiles();
    } on ApiException catch (e) {
      _error = e.message;
    } catch (e) {
      _error = 'Failed to load profiles: $e';
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<ProfileModel?> createProfile({
    required String profileName,
    bool isDefault = false,
    List<Map<String, dynamic>> allergens = const [],
    List<String> avoidedAdditiveSlugs = const [],
  }) async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      final created = await _service.createProfile(
        profileName: profileName,
        isDefault: isDefault,
        allergens: allergens,
        avoidedAdditiveSlugs: avoidedAdditiveSlugs,
      );
      _profiles = await _service.fetchProfiles();
      _isLoading = false;
      notifyListeners();
      return created;
    } on ApiException catch (e) {
      _error = e.message;
      _isLoading = false;
      notifyListeners();
      return null;
    } catch (e) {
      _error = 'Failed to create profile: $e';
      _isLoading = false;
      notifyListeners();
      return null;
    }
  }

  Future<ProfileModel?> updateActiveProfileAllergens(
    List<Map<String, dynamic>> allergens, {
    List<String>? avoidedAdditiveSlugs,
  }) async {
    final current = activeProfile;
    if (current == null) return null;
    return updateProfile(
      profileId: current.profileId,
      allergens: allergens,
      avoidedAdditiveSlugs: avoidedAdditiveSlugs,
    );
  }

  Future<ProfileModel?> updateProfile({
    required String profileId,
    String? profileName,
    bool? isDefault,
    List<Map<String, dynamic>>? allergens,
    List<String>? avoidedAdditiveSlugs,
  }) async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      final updated = await _service.updateProfile(
        profileId: profileId,
        profileName: profileName,
        isDefault: isDefault,
        allergens: allergens,
        avoidedAdditiveSlugs: avoidedAdditiveSlugs,
      );
      _profiles = await _service.fetchProfiles();
      _isLoading = false;
      notifyListeners();
      return updated;
    } on ApiException catch (e) {
      _error = e.message;
      _isLoading = false;
      notifyListeners();
      return null;
    } catch (e) {
      _error = 'Failed to update profile: $e';
      _isLoading = false;
      notifyListeners();
      return null;
    }
  }

  Future<bool> switchActiveProfile(String profileId) async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      await _service.setDefaultProfile(profileId);
      _profiles = await _service.fetchProfiles();
      _isLoading = false;
      notifyListeners();
      return true;
    } on ApiException catch (e) {
      _error = e.message;
      _isLoading = false;
      notifyListeners();
      return false;
    } catch (e) {
      _error = 'Failed to switch profile: $e';
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }

  Future<bool> deleteProfile(String profileId) async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      await _service.deleteProfile(profileId);
      _profiles = await _service.fetchProfiles();
      _isLoading = false;
      notifyListeners();
      return true;
    } on ApiException catch (e) {
      _error = e.message;
      _isLoading = false;
      notifyListeners();
      return false;
    } catch (e) {
      _error = 'Failed to delete profile: $e';
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }

  void clear() {
    _profiles = const [];
    _error = null;
    notifyListeners();
  }
}
