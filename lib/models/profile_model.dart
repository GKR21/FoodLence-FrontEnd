import 'package:foodlence/models/additive_model.dart';
import 'package:foodlence/models/allergen_model.dart';

class ProfileAllergenItem {
  final int allergenGroupId;
  final String code;
  final String name;
  final String iconCode;
  final String severity; // 'mild' | 'moderate' | 'severe'

  const ProfileAllergenItem({
    required this.allergenGroupId,
    required this.code,
    required this.name,
    required this.iconCode,
    required this.severity,
  });

  String get emoji => Allergen.emojiForCode(code);

  String get severityLabel {
    switch (severity.toLowerCase()) {
      case 'severe':
        return 'High';
      case 'moderate':
        return 'Moderate';
      case 'mild':
        return 'Mild';
      default:
        return severity;
    }
  }

  factory ProfileAllergenItem.fromJson(Map<String, dynamic> json) {
    return ProfileAllergenItem(
      allergenGroupId: (json['allergen_group_id'] as num?)?.toInt() ?? 0,
      code: (json['code'] ?? '').toString().toUpperCase(),
      name: (json['name'] ?? '').toString(),
      iconCode: (json['icon_code'] ?? '').toString(),
      severity: (json['severity'] ?? 'moderate').toString(),
    );
  }

  Map<String, dynamic> toInputJson() => {
        'allergen_code': code,
        'severity': severity,
      };
}

class ProfileModel {
  final String profileId;
  final String profileName;
  final bool isDefault;
  final List<ProfileAllergenItem> allergens;
  final List<AdditiveModel> avoidedAdditives;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  const ProfileModel({
    required this.profileId,
    required this.profileName,
    required this.isDefault,
    this.allergens = const [],
    this.avoidedAdditives = const [],
    this.createdAt,
    this.updatedAt,
  });

  String get initial =>
      profileName.trim().isEmpty ? '?' : profileName.trim()[0].toUpperCase();

  String get allergenSummary {
    if (allergens.isEmpty) return 'No allergens selected';
    return allergens.map((a) => a.name).join(', ');
  }

  factory ProfileModel.fromJson(Map<String, dynamic> json) {
    return ProfileModel(
      profileId: (json['profile_id'] ?? '').toString(),
      profileName: (json['profile_name'] ?? '').toString(),
      isDefault: json['is_default'] as bool? ?? false,
      allergens: (json['allergens'] as List<dynamic>? ?? const [])
          .map((e) => ProfileAllergenItem.fromJson(e as Map<String, dynamic>))
          .toList(),
      avoidedAdditives: (json['avoided_additives'] as List<dynamic>? ?? const [])
          .map((e) => AdditiveModel.fromJson(e as Map<String, dynamic>))
          .toList(),
      createdAt: json['created_at'] != null
          ? DateTime.tryParse(json['created_at'].toString())
          : null,
      updatedAt: json['updated_at'] != null
          ? DateTime.tryParse(json['updated_at'].toString())
          : null,
    );
  }
}
