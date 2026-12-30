class AdditiveModel {
  final String ingredientId;
  final String slug;
  final String canonicalName;
  final String? eNumber;
  final String? category;
  final int? concernLevel;
  final String? explanation;

  const AdditiveModel({
    required this.ingredientId,
    required this.slug,
    required this.canonicalName,
    this.eNumber,
    this.category,
    this.concernLevel,
    this.explanation,
  });

  factory AdditiveModel.fromJson(Map<String, dynamic> json) {
    return AdditiveModel(
      ingredientId: (json['ingredient_id'] ?? '').toString(),
      slug: (json['slug'] ?? '').toString(),
      canonicalName: (json['canonical_name'] ?? '').toString(),
      eNumber: json['e_number'] as String?,
      category: (json['additive_category'] ?? json['category']) as String?,
      concernLevel: (json['concern_level'] as num?)?.toInt(),
      explanation: json['explanation'] as String?,
    );
  }
}
