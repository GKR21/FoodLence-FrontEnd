class Allergen {
  final int? allergenGroupId;
  final String id; // Canonical uppercase code (e.g. 'MILK', 'PEANUT', 'TREE_NUT')
  final String label;
  final String emoji;
  final String? description;
  final bool isMajor;
  final String iconCode;

  const Allergen({
    this.allergenGroupId,
    required this.id,
    required this.label,
    required this.emoji,
    this.description,
    this.isMajor = true,
    this.iconCode = '',
  });

  String get code => id;

  factory Allergen.fromJson(Map<String, dynamic> json) {
    final code = (json['code'] ?? '').toString().toUpperCase();
    return Allergen(
      allergenGroupId: (json['allergen_group_id'] as num?)?.toInt(),
      id: code,
      label: (json['name'] ?? code).toString(),
      emoji: emojiForCode(code),
      description: json['description'] as String?,
      isMajor: json['is_major'] as bool? ?? true,
      iconCode: (json['icon_code'] ?? '').toString(),
    );
  }

  static String emojiForCode(String code) {
    switch (code.toUpperCase()) {
      case 'MILK':
        return '🥛';
      case 'EGG':
        return '🥚';
      case 'PEANUT':
        return '🥜';
      case 'TREE_NUT':
        return '🌰';
      case 'SOY':
        return '🫘';
      case 'WHEAT':
        return '🌾';
      case 'FISH':
        return '🐟';
      case 'SHELLFISH':
        return '🦐';
      case 'SESAME':
        return '⚪';
      case 'SULFITE':
        return '🧪';
      default:
        return '⚠️';
    }
  }

  /// Fallback catalog aligned with kb.allergen_groups (used while loading or offline).
  static const List<Allergen> catalog = [
    Allergen(id: 'PEANUT', label: 'Peanut', emoji: '🥜', iconCode: 'peanut'),
    Allergen(id: 'TREE_NUT', label: 'Tree nuts', emoji: '🌰', iconCode: 'tree-nut'),
    Allergen(id: 'MILK', label: 'Milk', emoji: '🥛', iconCode: 'milk'),
    Allergen(id: 'EGG', label: 'Egg', emoji: '🥚', iconCode: 'egg'),
    Allergen(id: 'SOY', label: 'Soy', emoji: '🫘', iconCode: 'soy'),
    Allergen(id: 'WHEAT', label: 'Wheat', emoji: '🌾', iconCode: 'wheat'),
    Allergen(id: 'FISH', label: 'Fish', emoji: '🐟', iconCode: 'fish'),
    Allergen(id: 'SHELLFISH', label: 'Shellfish', emoji: '🦐', iconCode: 'shellfish'),
    Allergen(id: 'SESAME', label: 'Sesame', emoji: '⚪', iconCode: 'sesame'),
    Allergen(id: 'SULFITE', label: 'Sulfites', emoji: '🧪', isMajor: false, iconCode: 'sulfite'),
  ];
}
