import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../config/app_routes.dart';
import '../../models/scan_model.dart';
import '../../models/scan_result_model.dart';
import '../../providers/scan_provider.dart';
import '../../widgets/results/allergen_warning_card.dart';
import '../../widgets/results/ingredient_card.dart';
import '../../widgets/results/safety_status_card.dart';

/// Full screen displaying live food label scan results, explainable matches,
/// unmatched guardrails, and the zero-rescan Family Safety Matrix.
class ResultScreen extends StatefulWidget {
  final String resultType;
  final AnalysisResultModel? analysis;
  final VoidCallback? onHome;
  final Function(String)? onIngredientDetail;
  final VoidCallback? onScanner;
  final VoidCallback? onHistory;
  final Widget? bottomNavigation;

  const ResultScreen({
    super.key,
    this.resultType = 'caution',
    this.analysis,
    this.onHome,
    this.onIngredientDetail,
    this.onScanner,
    this.onHistory,
    this.bottomNavigation,
  });

  @override
  State<ResultScreen> createState() => _ResultScreenState();
}

class _ResultScreenState extends State<ResultScreen> {
  bool _showAllIngredients = false;
  AnalysisResultModel? _localAnalysis;
  bool _isSwitchingProfile = false;

  @override
  void initState() {
    super.initState();
    _localAnalysis = widget.analysis;
  }

  AnalysisResultModel? _resolveAnalysis(BuildContext context) {
    if (_localAnalysis != null) return _localAnalysis;
    return context.watch<ScanProvider>().latestResult;
  }

  Future<void> _switchProfileEvaluation(String profileId) async {
    setState(() => _isSwitchingProfile = true);
    final updated = await context
        .read<ScanProvider>()
        .reEvaluateLatestForProfile(profileId);
    if (!mounted) return;
    setState(() {
      if (updated != null) {
        _localAnalysis = updated;
      }
      _isSwitchingProfile = false;
    });
  }

  void _handleBack() {
    if (widget.onHome != null) {
      widget.onHome!();
    } else {
      Navigator.of(context).pushNamedAndRemoveUntil(
        AppRoutes.home,
        (route) => false,
      );
    }
  }

  void _handleIngredientDetail(String identifier) {
    if (widget.onIngredientDetail != null) {
      widget.onIngredientDetail!(identifier);
    } else {
      Navigator.of(context).pushNamed(
        AppRoutes.ingredientDetail,
        arguments: identifier,
      );
    }
  }

  void _handleScanner() {
    if (widget.onScanner != null) {
      widget.onScanner!();
    } else {
      Navigator.of(context).pushReplacementNamed(AppRoutes.home);
    }
  }

  void _handleHistory() {
    if (widget.onHistory != null) {
      widget.onHistory!();
    } else {
      Navigator.of(context).pushNamed(AppRoutes.history);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final analysis = _resolveAnalysis(context);
    final effectiveResultType = analysis?.verdict.name ?? widget.resultType;
    final isSafe = effectiveResultType.toLowerCase() == 'safe';

    final findings = analysis?.findings ?? const <SafetyFinding>[];
    final ingredients = analysis?.ingredients ?? const <ScannedIngredientItem>[];
    final familyMatrix = analysis?.familyMatrix ?? const <FamilyProfileEval>[];

    final displayedIngredients = _showAllIngredients
        ? ingredients
        : ingredients.take(4).toList();

    return Scaffold(
      backgroundColor:
          isDark ? const Color(0xFF0F172A) : const Color(0xFFF8FAFC),
      body: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(
          parent: BouncingScrollPhysics(),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Hero Status Header (Safe / Caution / Unsafe)
            SafetyStatusCard(
              resultType: effectiveResultType,
              onBack: _handleBack,
              scanTime: _formatScanTime(analysis?.scannedAt),
              labelQuality: analysis == null
                  ? 'Label Quality: Standard'
                  : (analysis.isLowConfidence
                      ? 'Label Quality: Low'
                      : 'Label Quality: Good'),
              profileName: analysis?.profileName ?? 'Active profile',
            ),

            // Active Profile & Engine Provenance Strip
            if (analysis != null)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 14, 16, 0),
                child: Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    if (analysis.profileName != null)
                      _metaChip(
                        icon: Icons.person_outline,
                        label: 'Profile: ${analysis.profileName}',
                        isDark: isDark,
                      ),
                    _metaChip(
                      icon: Icons.memory_rounded,
                      label: analysis.engineMode == 'ml_hybrid'
                          ? 'Hybrid AI + KB'
                          : 'Verified KB Engine',
                      isDark: isDark,
                    ),
                    if (analysis.processingMs != null)
                      _metaChip(
                        icon: Icons.bolt_rounded,
                        label: '${analysis.processingMs} ms',
                        isDark: isDark,
                      ),
                  ],
                ),
              ),

            // Fail-Safe Unmatched Ingredients Guardrail (Viva Bonus #2)
            if (analysis != null && analysis.unmatchedCount > 0)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 14, 16, 0),
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: isDark
                        ? const Color(0xFF78350F).withValues(alpha: 0.3)
                        : const Color(0xFFFFFBEB),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: isDark
                          ? const Color(0xFFD97706)
                          : const Color(0xFFFDE68A),
                    ),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Icon(
                        Icons.shield_outlined,
                        color: Color(0xFFD97706),
                        size: 20,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          '${analysis.unmatchedCount} unverified ingredient(s): '
                          '${analysis.unmatchedIngredients.take(4).join(", ")}. '
                          'FoodLence never assumes unknown text is safe — please double-check the package.',
                          style: TextStyle(
                            fontSize: 12.5,
                            height: 1.45,
                            color: isDark
                                ? const Color(0xFFFDE68A)
                                : const Color(0xFF92400E),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),

            // Safe Mode Advisory Notice Box
            if (isSafe) ...[
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 14, 16, 0),
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: isDark
                        ? const Color(0xFF1E3A8A).withValues(alpha: 0.3)
                        : const Color(0xFFEFF6FF),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: isDark
                          ? const Color(0xFF2563EB).withValues(alpha: 0.4)
                          : const Color(0xFFDBEAFE),
                    ),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        Icons.info_outline,
                        color: isDark
                            ? const Color(0xFF60A5FA)
                            : const Color(0xFF3B82F6),
                        size: 20,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          'Always verify the original product label, especially for severe allergies.',
                          style: TextStyle(
                            fontSize: 13,
                            height: 1.4,
                            fontWeight: FontWeight.w500,
                            color: isDark
                                ? const Color(0xFF93C5FD)
                                : const Color(0xFF1D4ED8),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],

            // Viva Bonus #1: Family Safety Matrix (Zero-Rescan Multi-Profile Evaluation)
            if (familyMatrix.length > 1) ...[
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 20, 16, 10),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Family Safety Matrix',
                      style: TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.bold,
                        color: isDark ? Colors.white : const Color(0xFF111827),
                      ),
                    ),
                    if (_isSwitchingProfile)
                      const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    else
                      Text(
                        'Tap profile to switch',
                        style: TextStyle(
                          fontSize: 12,
                          color: isDark
                              ? const Color(0xFF94A3B8)
                              : const Color(0xFF6B7280),
                        ),
                      ),
                  ],
                ),
              ),
              SizedBox(
                height: 86,
                child: ListView.separated(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  scrollDirection: Axis.horizontal,
                  itemCount: familyMatrix.length,
                  separatorBuilder: (_, _) => const SizedBox(width: 10),
                  itemBuilder: (context, index) {
                    final member = familyMatrix[index];
                    final selected = member.profileId == analysis?.profileId;
                    return InkWell(
                      onTap: _isSwitchingProfile
                          ? null
                          : () => _switchProfileEvaluation(member.profileId),
                      borderRadius: BorderRadius.circular(14),
                      child: Container(
                        width: 158,
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: isDark ? const Color(0xFF1E293B) : Colors.white,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                            color: selected
                                ? const Color(0xFF16A085)
                                : (isDark
                                    ? const Color(0xFF334155)
                                    : const Color(0xFFE5E7EB)),
                            width: selected ? 2 : 1,
                          ),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    member.profileName,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontSize: 13,
                                      fontWeight: FontWeight.bold,
                                      color: isDark
                                          ? Colors.white
                                          : const Color(0xFF111827),
                                    ),
                                  ),
                                ),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 7,
                                    vertical: 2,
                                  ),
                                  decoration: BoxDecoration(
                                    color: member.verdict.bg,
                                    borderRadius: BorderRadius.circular(999),
                                  ),
                                  child: Text(
                                    member.verdict.label,
                                    style: TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.bold,
                                      color: member.verdict.color,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            Text(
                              member.flaggedAllergens.isEmpty
                                  ? 'No triggers found'
                                  : member.flaggedAllergens.join(', '),
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 11,
                                color: isDark
                                    ? const Color(0xFF94A3B8)
                                    : const Color(0xFF6B7280),
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),
            ],

            // Allergen & Additive Findings Section
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 20, 16, 12),
              child: Row(
                children: [
                  Icon(
                    findings.isEmpty
                        ? Icons.verified_user_outlined
                        : Icons.warning_amber_rounded,
                    color: findings.isEmpty
                        ? const Color(0xFF16A34A)
                        : const Color(0xFFF59E0B),
                    size: 22,
                  ),
                  const SizedBox(width: 8),
                  Text(
                    'Profile Alerts (${findings.length})',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: isDark ? Colors.white : const Color(0xFF111827),
                    ),
                  ),
                ],
              ),
            ),

            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: findings.isEmpty
                  ? Container(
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
                        'No allergens or avoided additives from your active profile were triggered.',
                        style: TextStyle(
                          fontSize: 13.5,
                          color: isDark
                              ? const Color(0xFF94A3B8)
                              : const Color(0xFF4B5563),
                        ),
                      ),
                    )
                  : Column(
                      children: findings.map((f) {
                        final authoritySuffix =
                            f.source != null ? ' · Source: ${f.source}' : '';
                        return AllergenWarningCard(
                          item: AllergenMatchItem(
                            name: f.canonicalName,
                            category: f.isAdditiveWarning
                                ? 'Avoided Additive'
                                : '${f.detectedText}$authoritySuffix',
                            matchType: f.matchBadgeLabel,
                            allergen: f.allergenName ?? 'Additive',
                            sensitivity: f.severityDisplay,
                            reason: f.reason,
                          ),
                          onViewDetails: () => _handleIngredientDetail(f.slug),
                        );
                      }).toList(),
                    ),
            ),

            const SizedBox(height: 10),

            // All Ingredients Breakdown Section
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'All Ingredients (${ingredients.length})',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: isDark ? Colors.white : const Color(0xFF111827),
                    ),
                  ),
                  if (ingredients.length > 4)
                    InkWell(
                      onTap: () => setState(
                        () => _showAllIngredients = !_showAllIngredients,
                      ),
                      borderRadius: BorderRadius.circular(8),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 4,
                        ),
                        child: Text(
                          _showAllIngredients ? 'Show less' : 'Show all',
                          style: const TextStyle(
                            color: Color(0xFF16A085),
                            fontSize: 14,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),

            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Column(
                children: displayedIngredients.map((ing) {
                  return IngredientCard(
                    item: IngredientCardItem(
                      name: ing.displayName,
                      category: ing.subtitle,
                      isSafe: ing.status == 'safe',
                    ),
                    onTap: () => _handleIngredientDetail(
                      ing.slug ?? ing.detectedText,
                    ),
                  );
                }).toList(),
              ),
            ),

            const SizedBox(height: 16),

            // Bottom Actions: Scan Another & View History
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Row(
                children: [
                  Expanded(
                    child: FilledButton(
                      onPressed: _handleScanner,
                      style: FilledButton.styleFrom(
                        backgroundColor: const Color(0xFF16A085),
                        foregroundColor: Colors.white,
                        minimumSize: const Size(double.infinity, 52),
                        elevation: 0,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                      ),
                      child: const Text(
                        'Scan Another',
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: OutlinedButton(
                      onPressed: _handleHistory,
                      style: OutlinedButton.styleFrom(
                        backgroundColor:
                            isDark ? const Color(0xFF1E293B) : Colors.white,
                        foregroundColor:
                            isDark ? Colors.white : const Color(0xFF1F2937),
                        minimumSize: const Size(double.infinity, 52),
                        side: BorderSide(
                          color: isDark
                              ? const Color(0xFF334155)
                              : const Color(0xFFE5E7EB),
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                      ),
                      child: const Text(
                        'View History',
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 36),
          ],
        ),
      ),
      bottomNavigationBar: widget.bottomNavigation,
    );
  }

  String _formatScanTime(DateTime? dt) {
    if (dt == null) return 'Just now';
    final now = DateTime.now();
    final hour12 = dt.hour % 12 == 0 ? 12 : dt.hour % 12;
    final min = dt.minute.toString().padLeft(2, '0');
    final amPm = dt.hour >= 12 ? 'PM' : 'AM';
    final timeStr = '$hour12:$min $amPm';

    final today = DateTime(now.year, now.month, now.day);
    final target = DateTime(dt.year, dt.month, dt.day);
    final diffDays = today.difference(target).inDays;

    if (diffDays == 0) return 'Today, $timeStr';
    if (diffDays == 1) return 'Yesterday, $timeStr';

    const months = [
      'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
      'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
    ];
    return '${dt.day} ${months[dt.month - 1]} ${dt.year}';
  }

  Widget _metaChip({
    required IconData icon,
    required String label,
    required bool isDark,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1E293B) : Colors.white,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(
          color: isDark ? const Color(0xFF334155) : const Color(0xFFE5E7EB),
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: const Color(0xFF16A085)),
          const SizedBox(width: 6),
          Text(
            label,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: isDark ? const Color(0xFFE2E8F0) : const Color(0xFF374151),
            ),
          ),
        ],
      ),
    );
  }
}

/// Compatibility alias matching the 65-file architecture naming.
typedef ScanResultScreen = ResultScreen;
