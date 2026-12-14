import 'package:flutter/material.dart';
import 'package:foodlence/models/ingredient_model.dart';
import 'package:foodlence/providers/profile_provider.dart';
import 'package:foodlence/services/ingredient_service.dart';
import 'package:provider/provider.dart';

/// Live Knowledge Base ingredient detail view with allergen certainty & regulatory provenance.
class IngredientDetailScreen extends StatefulWidget {
  final String ingredientName;
  final VoidCallback? onBack;

  const IngredientDetailScreen({
    super.key,
    this.ingredientName = 'casein',
    this.onBack,
  });

  @override
  State<IngredientDetailScreen> createState() => _IngredientDetailScreenState();
}

class _IngredientDetailScreenState extends State<IngredientDetailScreen> {
  final _service = IngredientService();
  IngredientModel? _detail;
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final fetched = await _service.fetchDetail(widget.ingredientName);
      if (!mounted) return;
      setState(() {
        _detail = fetched;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.toString();
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final profileProvider = context.watch<ProfileProvider>();
    final activeAllergenCodes = profileProvider.allergenIds;

    final title = _detail?.name ?? widget.ingredientName;
    final matchingUserAllergens = (_detail?.allergens ?? const [])
        .where((a) => activeAllergenCodes.contains(a.code.toUpperCase()))
        .toList();
    final isProfileFlagged = matchingUserAllergens.isNotEmpty;

    return Scaffold(
      backgroundColor:
          isDark ? const Color(0xFF0F172A) : const Color(0xFFF8FAFC),
      appBar: AppBar(
        backgroundColor: isDark ? const Color(0xFF1E293B) : Colors.white,
        elevation: 0,
        leading: IconButton(
          icon: Icon(
            Icons.arrow_back,
            color: isDark ? Colors.white : const Color(0xFF111827),
          ),
          onPressed: widget.onBack ?? () => Navigator.of(context).maybePop(),
        ),
        title: Text(
          title,
          style: TextStyle(
            color: isDark ? Colors.white : const Color(0xFF111827),
            fontWeight: FontWeight.bold,
            fontSize: 18,
          ),
        ),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.search_off_rounded, size: 48, color: Colors.grey),
                        const SizedBox(height: 12),
                        Text(
                          _error!,
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: isDark ? Colors.white70 : const Color(0xFF4B5563),
                          ),
                        ),
                        const SizedBox(height: 16),
                        FilledButton(onPressed: _load, child: const Text('Retry')),
                      ],
                    ),
                  ),
                )
              : SingleChildScrollView(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Profile Safety Banner
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: isDark ? const Color(0xFF1E293B) : Colors.white,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(
                            color: isDark
                                ? const Color(0xFF334155)
                                : const Color(0xFFE5E7EB),
                          ),
                        ),
                        child: Row(
                          children: [
                            Container(
                              width: 48,
                              height: 48,
                              decoration: BoxDecoration(
                                color: isProfileFlagged
                                    ? const Color(0xFFFEE2E2)
                                    : const Color(0xFFDCFCE7),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              alignment: Alignment.center,
                              child: Icon(
                                isProfileFlagged
                                    ? Icons.warning_amber_rounded
                                    : Icons.check_circle_outline,
                                color: isProfileFlagged
                                    ? const Color(0xFFDC2626)
                                    : const Color(0xFF16A34A),
                                size: 26,
                              ),
                            ),
                            const SizedBox(width: 14),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    isProfileFlagged
                                        ? 'Matches Your Active Profile'
                                        : 'No Match in Active Profile',
                                    style: TextStyle(
                                      fontSize: 16,
                                      fontWeight: FontWeight.bold,
                                      color: isProfileFlagged
                                          ? const Color(0xFFDC2626)
                                          : const Color(0xFF16A34A),
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    isProfileFlagged
                                        ? 'Triggered allergen(s): ${matchingUserAllergens.map((a) => a.name).join(', ')}'
                                        : 'Active profile: ${profileProvider.activeProfile?.profileName ?? 'None'}',
                                    style: TextStyle(
                                      fontSize: 12.5,
                                      color: isDark
                                          ? const Color(0xFF94A3B8)
                                          : const Color(0xFF6B7280),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 20),

                      // Plain-language Explanation
                      Text(
                        'Plain-Language Explanation',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: isDark ? Colors.white : const Color(0xFF111827),
                        ),
                      ),
                      const SizedBox(height: 8),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: isDark ? const Color(0xFF1E293B) : Colors.white,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(
                            color: isDark
                                ? const Color(0xFF334155)
                                : const Color(0xFFE5E7EB),
                          ),
                        ),
                        child: Text(
                          _detail?.explanation ??
                              'No description recorded in the knowledge base yet.',
                          style: TextStyle(
                            fontSize: 14,
                            height: 1.55,
                            color: isDark
                                ? const Color(0xFFE2E8F0)
                                : const Color(0xFF374151),
                          ),
                        ),
                      ),
                      const SizedBox(height: 20),

                      // Metadata Card
                      Text(
                        'Knowledge Base Record',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: isDark ? Colors.white : const Color(0xFF111827),
                        ),
                      ),
                      const SizedBox(height: 8),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: isDark ? const Color(0xFF1E293B) : Colors.white,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(
                            color: isDark
                                ? const Color(0xFF334155)
                                : const Color(0xFFE5E7EB),
                          ),
                        ),
                        child: Column(
                          children: [
                            _infoRow('Canonical Name', _detail!.name, isDark),
                            const Divider(height: 20),
                            _infoRow('Classification', _detail!.displayType, isDark),
                            if (_detail!.eNumber != null) ...[
                              const Divider(height: 20),
                              _infoRow('E-Number', _detail!.eNumber!, isDark),
                            ],
                            if (_detail!.concernLevel != null) ...[
                              const Divider(height: 20),
                              _infoRow(
                                'Concern Level',
                                '${_detail!.concernLevel} / 3',
                                isDark,
                              ),
                            ],
                            if (_detail!.slug != null) ...[
                              const Divider(height: 20),
                              _infoRow('ML Entity Slug', _detail!.slug!, isDark),
                            ],
                          ],
                        ),
                      ),

                      // Linked Allergens & Regulatory Authorities
                      if (_detail!.allergens.isNotEmpty) ...[
                        const SizedBox(height: 20),
                        Text(
                          'Linked Allergen Groups',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: isDark ? Colors.white : const Color(0xFF111827),
                          ),
                        ),
                        const SizedBox(height: 8),
                        for (final alg in _detail!.allergens)
                          Container(
                            width: double.infinity,
                            margin: const EdgeInsets.only(bottom: 8),
                            padding: const EdgeInsets.all(14),
                            decoration: BoxDecoration(
                              color: isDark ? const Color(0xFF1E293B) : Colors.white,
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(
                                color: isDark
                                    ? const Color(0xFF334155)
                                    : const Color(0xFFE5E7EB),
                              ),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                  children: [
                                    Text(
                                      '${alg.name} (${alg.code})',
                                      style: TextStyle(
                                        fontWeight: FontWeight.bold,
                                        color: isDark
                                            ? Colors.white
                                            : const Color(0xFF111827),
                                      ),
                                    ),
                                    Chip(
                                      visualDensity: VisualDensity.compact,
                                      label: Text(
                                        '${alg.certainty.toUpperCase()} · ${alg.source}',
                                        style: const TextStyle(fontSize: 11),
                                      ),
                                    ),
                                  ],
                                ),
                                if (alg.note != null && alg.note!.isNotEmpty) ...[
                                  const SizedBox(height: 6),
                                  Text(
                                    alg.note!,
                                    style: TextStyle(
                                      fontSize: 12.5,
                                      color: isDark
                                          ? const Color(0xFF94A3B8)
                                          : const Color(0xFF6B7280),
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ),
                      ],

                      // Curated Aliases
                      if (_detail!.aliases.isNotEmpty) ...[
                        const SizedBox(height: 20),
                        Text(
                          'Also Known As (Curated Aliases)',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: isDark ? Colors.white : const Color(0xFF111827),
                          ),
                        ),
                        const SizedBox(height: 8),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: _detail!.aliases
                              .map((alias) => Chip(label: Text(alias)))
                              .toList(),
                        ),
                      ],
                    ],
                  ),
                ),
    );
  }

  Widget _infoRow(String label, String value, bool isDark) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: TextStyle(
            fontSize: 13,
            color: isDark ? const Color(0xFF94A3B8) : const Color(0xFF6B7280),
          ),
        ),
        const SizedBox(width: 12),
        Flexible(
          child: Text(
            value,
            textAlign: TextAlign.right,
            style: TextStyle(
              fontSize: 13.5,
              fontWeight: FontWeight.w600,
              color: isDark ? Colors.white : const Color(0xFF111827),
            ),
          ),
        ),
      ],
    );
  }
}
