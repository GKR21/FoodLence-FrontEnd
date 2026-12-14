import 'ingredient_model.dart';
import 'scan_model.dart';

enum MatchType { exact, related }

extension MatchTypeLabel on MatchType {
  String get label =>
      this == MatchType.exact ? 'Exact Match' : 'Related Ingredient';
}

class AllergenMatch {
  final IngredientModel ingredient;
  final String allergenId;
  final String allergenLabel;
  final MatchType matchType;
  final String reason;

  const AllergenMatch({
    required this.ingredient,
    required this.allergenId,
    required this.allergenLabel,
    required this.matchType,
    required this.reason,
  });
}

class ScanResultModel {
  final List<IngredientModel> ingredients;
  final List<AllergenMatch> matches;
  final DateTime scannedAt;

  const ScanResultModel({
    required this.ingredients,
    required this.matches,
    required this.scannedAt,
  });

  Verdict get verdict {
    if (matches.any((m) => m.matchType == MatchType.exact)) {
      return Verdict.unsafe;
    }
    if (matches.isNotEmpty) {
      return Verdict.caution;
    }
    return Verdict.safe;
  }

  Set<String> get flaggedNames => matches.map((m) => m.ingredient.name).toSet();

  List<IngredientModel> get clearIngredients =>
      ingredients.where((i) => !flaggedNames.contains(i.name)).toList();
}

/// Live finding returned by POST /api/v1/analyze and GET /api/v1/history/{scan_id}.
class SafetyFinding {
  final String scanIngredientId;
  final String detectedText;
  final String ingredientId;
  final String slug;
  final String canonicalName;
  final String? allergenCode;
  final String? allergenName;
  final String? certainty;
  final String? source;
  final String? severity;
  final bool isPrecautionary;
  final bool isAdditiveWarning;
  final Verdict finding;
  final String reason;

  const SafetyFinding({
    required this.scanIngredientId,
    required this.detectedText,
    required this.ingredientId,
    required this.slug,
    required this.canonicalName,
    this.allergenCode,
    this.allergenName,
    this.certainty,
    this.source,
    this.severity,
    this.isPrecautionary = false,
    this.isAdditiveWarning = false,
    required this.finding,
    required this.reason,
  });

  String get matchBadgeLabel {
    if (isAdditiveWarning) return 'Avoided Additive';
    if (isPrecautionary) return 'May Contain (Traces)';
    switch (certainty) {
      case 'definite':
        return 'Confirmed Allergen';
      case 'probable':
        return 'Likely Derived';
      case 'possible':
        return 'Possible Hidden Source';
      default:
        return 'Profile Match';
    }
  }

  String get severityDisplay {
    switch ((severity ?? '').toLowerCase()) {
      case 'severe':
        return 'High';
      case 'moderate':
        return 'Moderate';
      case 'mild':
        return 'Mild';
      default:
        return isAdditiveWarning ? 'Avoid' : 'Moderate';
    }
  }

  factory SafetyFinding.fromJson(Map<String, dynamic> json) {
    return SafetyFinding(
      scanIngredientId: (json['scan_ingredient_id'] ?? '').toString(),
      detectedText: (json['detected_text'] ?? '').toString(),
      ingredientId: (json['ingredient_id'] ?? '').toString(),
      slug: (json['slug'] ?? '').toString(),
      canonicalName: (json['canonical_name'] ?? '').toString(),
      allergenCode: json['allergen_code'] as String?,
      allergenName: json['allergen_name'] as String?,
      certainty: json['certainty'] as String?,
      source: json['source'] as String?,
      severity: json['severity'] as String?,
      isPrecautionary: json['is_precautionary'] as bool? ?? false,
      isAdditiveWarning: json['is_additive_warning'] as bool? ?? false,
      finding: verdictFromString(json['finding'] as String?),
      reason: (json['reason'] ?? '').toString(),
    );
  }
}

/// Per-ingredient breakdown returned by backend analysis.
class ScannedIngredientItem {
  final String scanIngredientId;
  final int positionIndex;
  final String detectedText;
  final bool isPrecautionary;
  final bool matched;
  final String? slug;
  final String? canonicalName;
  final String? ingredientType;
  final String? explanation;
  final String? eNumber;
  final String? additiveCategory;
  final int? concernLevel;
  final String? matchMethod;
  final double? matchScore;
  final List<IngredientAllergenInfo> allergens;
  final String status; // 'safe' | 'caution' | 'unsafe' | 'unmatched'

  const ScannedIngredientItem({
    required this.scanIngredientId,
    required this.positionIndex,
    required this.detectedText,
    required this.isPrecautionary,
    required this.matched,
    this.slug,
    this.canonicalName,
    this.ingredientType,
    this.explanation,
    this.eNumber,
    this.additiveCategory,
    this.concernLevel,
    this.matchMethod,
    this.matchScore,
    this.allergens = const [],
    required this.status,
  });

  String get displayName => canonicalName ?? detectedText;

  String get subtitle {
    final parts = <String>[];
    if (additiveCategory != null && additiveCategory!.isNotEmpty) {
      parts.add(additiveCategory!);
    } else if (ingredientType == 'allergen_source') {
      parts.add('Allergen source');
    } else if (ingredientType == 'additive') {
      parts.add('Additive');
    } else if (!matched) {
      parts.add('Unverified');
    } else {
      parts.add('Ingredient');
    }
    if (eNumber != null && eNumber!.isNotEmpty) {
      parts.add(eNumber!);
    }
    if (matchMethod != null) {
      final pct = matchScore != null ? ' ${(matchScore! * 100).round()}%' : '';
      parts.add('${matchMethod!.toUpperCase()}$pct');
    }
    return parts.join(' · ');
  }

  factory ScannedIngredientItem.fromJson(Map<String, dynamic> json) {
    return ScannedIngredientItem(
      scanIngredientId: (json['scan_ingredient_id'] ?? '').toString(),
      positionIndex: (json['position_index'] as num?)?.toInt() ?? 0,
      detectedText: (json['detected_text'] ?? '').toString(),
      isPrecautionary: json['is_precautionary'] as bool? ?? false,
      matched: json['matched'] as bool? ?? false,
      slug: json['slug'] as String?,
      canonicalName: json['canonical_name'] as String?,
      ingredientType: json['ingredient_type'] as String?,
      explanation: json['explanation'] as String?,
      eNumber: json['e_number'] as String?,
      additiveCategory: json['additive_category'] as String?,
      concernLevel: (json['concern_level'] as num?)?.toInt(),
      matchMethod: json['match_method'] as String?,
      matchScore: (json['match_score'] as num?)?.toDouble(),
      allergens: (json['allergens'] as List<dynamic>? ?? const [])
          .map((e) => IngredientAllergenInfo.fromJson(e as Map<String, dynamic>))
          .toList(),
      status: (json['status'] ?? 'unmatched').toString(),
    );
  }
}

/// Viva Bonus: Family Safety Matrix entry for zero-rescan multi-profile evaluation.
class FamilyProfileEval {
  final String profileId;
  final String profileName;
  final bool isDefault;
  final Verdict verdict;
  final List<String> flaggedAllergens;
  final int findingsCount;

  const FamilyProfileEval({
    required this.profileId,
    required this.profileName,
    required this.isDefault,
    required this.verdict,
    this.flaggedAllergens = const [],
    this.findingsCount = 0,
  });

  factory FamilyProfileEval.fromJson(Map<String, dynamic> json) {
    return FamilyProfileEval(
      profileId: (json['profile_id'] ?? '').toString(),
      profileName: (json['profile_name'] ?? '').toString(),
      isDefault: json['is_default'] as bool? ?? false,
      verdict: verdictFromString(json['safety_result'] as String?),
      flaggedAllergens: (json['flagged_allergens'] as List<dynamic>? ?? const [])
          .map((e) => e.toString())
          .toList(),
      findingsCount: (json['findings_count'] as num?)?.toInt() ?? 0,
    );
  }
}

/// Complete live analysis / scan detail response model.
class AnalysisResultModel {
  final String scanId;
  final String? profileId;
  final String? profileName;
  final String? productName;
  final String rawOcrText;
  final Verdict verdict;
  final bool isLowConfidence;
  final double? modelConfidence;
  final String engineMode;
  final int? processingMs;
  final DateTime? scannedAt;
  final int unmatchedCount;
  final List<String> unmatchedIngredients;
  final List<SafetyFinding> findings;
  final List<ScannedIngredientItem> ingredients;
  final List<FamilyProfileEval> familyMatrix;

  const AnalysisResultModel({
    required this.scanId,
    this.profileId,
    this.profileName,
    this.productName,
    required this.rawOcrText,
    required this.verdict,
    required this.isLowConfidence,
    this.modelConfidence,
    this.engineMode = 'kb_deterministic',
    this.processingMs,
    this.scannedAt,
    this.unmatchedCount = 0,
    this.unmatchedIngredients = const [],
    this.findings = const [],
    this.ingredients = const [],
    this.familyMatrix = const [],
  });

  factory AnalysisResultModel.fromJson(Map<String, dynamic> json) {
    return AnalysisResultModel(
      scanId: (json['scan_id'] ?? '').toString(),
      profileId: json['profile_id']?.toString(),
      profileName: json['profile_name'] as String?,
      productName: json['product_name'] as String?,
      rawOcrText: (json['raw_ocr_text'] ?? '').toString(),
      verdict: verdictFromString(json['safety_result'] as String?),
      isLowConfidence: json['is_low_confidence'] as bool? ?? false,
      modelConfidence: (json['model_confidence'] as num?)?.toDouble(),
      engineMode: (json['engine_mode'] ?? 'kb_deterministic').toString(),
      processingMs: (json['processing_ms'] as num?)?.toInt(),
      scannedAt: json['scanned_at'] != null
          ? DateTime.tryParse(json['scanned_at'].toString())?.toLocal()
          : null,
      unmatchedCount: (json['unmatched_count'] as num?)?.toInt() ?? 0,
      unmatchedIngredients: (json['unmatched_ingredients'] as List<dynamic>? ?? const [])
          .map((e) => e.toString())
          .toList(),
      findings: (json['findings'] as List<dynamic>? ?? const [])
          .map((e) => SafetyFinding.fromJson(e as Map<String, dynamic>))
          .toList(),
      ingredients: (json['ingredients'] as List<dynamic>? ?? const [])
          .map((e) => ScannedIngredientItem.fromJson(e as Map<String, dynamic>))
          .toList(),
      familyMatrix: (json['family_matrix'] as List<dynamic>? ?? const [])
          .map((e) => FamilyProfileEval.fromJson(e as Map<String, dynamic>))
          .toList(),
    );
  }
}

class TopAllergenStat {
  final String code;
  final String name;
  final int count;

  const TopAllergenStat({
    required this.code,
    required this.name,
    required this.count,
  });

  factory TopAllergenStat.fromJson(Map<String, dynamic> json) {
    return TopAllergenStat(
      code: (json['code'] ?? '').toString(),
      name: (json['name'] ?? '').toString(),
      count: (json['count'] as num?)?.toInt() ?? 0,
    );
  }
}

class HistoryStatsModel {
  final int totalScans;
  final int safeCount;
  final int cautionCount;
  final int unsafeCount;
  final List<TopAllergenStat> topTriggeredAllergens;

  const HistoryStatsModel({
    this.totalScans = 0,
    this.safeCount = 0,
    this.cautionCount = 0,
    this.unsafeCount = 0,
    this.topTriggeredAllergens = const [],
  });

  factory HistoryStatsModel.fromJson(Map<String, dynamic> json) {
    return HistoryStatsModel(
      totalScans: (json['total_scans'] as num?)?.toInt() ?? 0,
      safeCount: (json['safe_count'] as num?)?.toInt() ?? 0,
      cautionCount: (json['caution_count'] as num?)?.toInt() ?? 0,
      unsafeCount: (json['unsafe_count'] as num?)?.toInt() ?? 0,
      topTriggeredAllergens: (json['top_triggered_allergens'] as List<dynamic>? ?? const [])
          .map((e) => TopAllergenStat.fromJson(e as Map<String, dynamic>))
          .toList(),
    );
  }
}

class BackendHealthModel {
  final bool isOnline;
  final String status;
  final String environment;
  final String version;
  final String engineMode;
  final double? dbLatencyMs;
  final int? ingredientsCount;
  final int? allergensCount;
  final int? additivesCount;
  final String? errorMessage;

  const BackendHealthModel({
    required this.isOnline,
    required this.status,
    this.environment = 'unknown',
    this.version = '1.0.0',
    this.engineMode = 'kb_deterministic',
    this.dbLatencyMs,
    this.ingredientsCount,
    this.allergensCount,
    this.additivesCount,
    this.errorMessage,
  });

  factory BackendHealthModel.fromJson(Map<String, dynamic> json) {
    final db = json['database'] as Map<String, dynamic>? ?? const {};
    final connected = db['connected'] as bool? ?? false;
    return BackendHealthModel(
      isOnline: connected && json['status'] == 'ready',
      status: (json['status'] ?? 'unknown').toString(),
      environment: (json['environment'] ?? 'development').toString(),
      version: (json['version'] ?? '1.0.0').toString(),
      engineMode: (json['engine_mode'] ?? 'kb_deterministic').toString(),
      dbLatencyMs: (db['latency_ms'] as num?)?.toDouble(),
      ingredientsCount: (db['ingredients_count'] as num?)?.toInt(),
      allergensCount: (db['allergens_count'] as num?)?.toInt(),
      additivesCount: (db['additives_count'] as num?)?.toInt(),
      errorMessage: db['error'] as String?,
    );
  }
}
