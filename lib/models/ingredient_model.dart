class IngredientAllergenInfo {
  final String code;
  final String name;
  final String certainty; // 'definite' | 'probable' | 'possible'
  final String source; // 'FDA' | 'EFSA' | 'CODEX' | ...
  final String? note;

  const IngredientAllergenInfo({
    required this.code,
    required this.name,
    required this.certainty,
    required this.source,
    this.note,
  });

  factory IngredientAllergenInfo.fromJson(Map<String, dynamic> json) {
    return IngredientAllergenInfo(
      code: (json['code'] ?? '').toString(),
      name: (json['name'] ?? '').toString(),
      certainty: (json['certainty'] ?? 'definite').toString(),
      source: (json['source'] ?? 'TEAM_REVIEW').toString(),
      note: json['note'] as String?,
    );
  }
}

class IngredientModel {
  final String? ingredientId;
  final String? slug;
  final String name;
  final String type;
  final String? eNumber;
  final String? explanation;
  final String? additiveCategory;
  final int? concernLevel;
  final List<IngredientAllergenInfo> allergens;
  final List<String> aliases;
  final String? matchMethod;
  final double? matchScore;

  const IngredientModel({
    this.ingredientId,
    this.slug,
    required this.name,
    required this.type,
    this.eNumber,
    this.explanation,
    this.additiveCategory,
    this.concernLevel,
    this.allergens = const [],
    this.aliases = const [],
    this.matchMethod,
    this.matchScore,
  });

  String get displayType {
    if (additiveCategory != null && additiveCategory!.isNotEmpty) {
      return additiveCategory!;
    }
    switch (type) {
      case 'allergen_source':
        return 'Allergen Source';
      case 'additive':
        return 'Food Additive';
      case 'neutral':
        return 'General Ingredient';
      default:
        return type;
    }
  }

  factory IngredientModel.fromJson(Map<String, dynamic> json) {
    return IngredientModel(
      ingredientId: json['ingredient_id']?.toString(),
      slug: json['slug'] as String?,
      name: (json['canonical_name'] ?? json['name'] ?? '').toString(),
      type: (json['ingredient_type'] ?? json['type'] ?? 'neutral').toString(),
      eNumber: json['e_number'] as String?,
      explanation: json['explanation'] as String?,
      additiveCategory: json['additive_category'] as String?,
      concernLevel: (json['concern_level'] as num?)?.toInt(),
      allergens: (json['allergens'] as List<dynamic>? ?? const [])
          .whereType<Map<String, dynamic>>()
          .map(IngredientAllergenInfo.fromJson)
          .toList(),
      aliases: (json['aliases'] as List<dynamic>? ?? const [])
          .map((e) => e.toString())
          .toList(),
      matchMethod: json['match_method'] as String?,
      matchScore: (json['match_score'] as num?)?.toDouble(),
    );
  }
}

class IngredientInfo {
  final String what;
  final String why;
  final String foundIn;

  const IngredientInfo({
    required this.what,
    required this.why,
    required this.foundIn,
  });
}
