import 'package:flutter/material.dart';
import 'package:foodlence/config/app_colors.dart';
import 'package:foodlence/config/app_routes.dart';
import 'package:foodlence/models/scan_model.dart';
import 'package:foodlence/models/scan_result_model.dart';
import 'package:foodlence/providers/auth_provider.dart';
import 'package:foodlence/providers/history_provider.dart';
import 'package:foodlence/providers/profile_provider.dart';
import 'package:foodlence/services/ocr_service.dart';
import 'package:foodlence/widgets/app_toast.dart';
import 'package:foodlence/widgets/dashboard/quick_action_card.dart';
import 'package:foodlence/widgets/dashboard/safety_summary_card.dart';
import 'package:provider/provider.dart';

/// Main Dashboard and Home screen connected to live FoodLence backend APIs.
class HomeScreen extends StatefulWidget {
  final VoidCallback? onOpenScanner;
  final VoidCallback? onOpenHistory;
  final VoidCallback? onOpenProfile;

  const HomeScreen({
    super.key,
    this.onOpenScanner,
    this.onOpenHistory,
    this.onOpenProfile,
  });

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  bool _isScanningImage = false;

  Future<void> _handleImageScan({required bool fromCamera}) async {
    if (_isScanningImage) return;
    setState(() => _isScanningImage = true);
    try {
      final result = fromCamera
          ? await OcrService.scanFromCamera()
          : await OcrService.scanFromGallery();
      if (!mounted) return;
      if (result == null) return; // User canceled picker/camera

      if (result.extractedText.isEmpty) {
        AppToast.warning(
          'No text detected in image. You can type or edit the ingredients manually.',
          context: context,
        );
      } else {
        AppToast.success('Ingredient text extracted! Please review.', context: context);
      }

      Navigator.of(context).pushNamed(
        AppRoutes.ocrReview,
        arguments: {
          'rawOcrText': result.extractedText,
          'ocrEngine': 'mlkit_ondevice',
        },
      );
    } catch (e) {
      if (!mounted) return;
      AppToast.error(
        fromCamera
            ? 'Could not open camera: $e'
            : 'Could not read selected image: $e',
        context: context,
      );
    } finally {
      if (mounted) setState(() => _isScanningImage = false);
    }
  }

  Future<void> _refreshDashboard() async {
    final auth = context.read<AuthProvider>();
    final profiles = context.read<ProfileProvider>();
    final history = context.read<HistoryProvider>();
    await Future.wait([
      auth.refreshBackendHealth(),
      if (auth.isAuthenticated) profiles.loadProfiles(),
      if (auth.isAuthenticated) history.loadHistory(),
    ]);
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final auth = context.watch<AuthProvider>();
    final profileProvider = context.watch<ProfileProvider>();
    final historyProvider = context.watch<HistoryProvider>();

    return Scaffold(
      backgroundColor: isDark ? const Color(0xFF0F172A) : Colors.white,
      body: SafeArea(
        child: RefreshIndicator(
          color: AppColors.teal,
          onRefresh: _refreshDashboard,
          child: SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(
              parent: BouncingScrollPhysics(),
            ),
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildTopHeader(context, isDark, auth, profileProvider),
                const SizedBox(height: 20),
                SafetySummaryCard(
                  onScanNow: () => _handleImageScan(fromCamera: true),
                  onUploadImage: () => _handleImageScan(fromCamera: false),
                ),
                const SizedBox(height: 22),
                _buildQuickActions(context, isDark),
                const SizedBox(height: 22),
                _buildSafetyStatsStrip(historyProvider.stats, isDark),
                const SizedBox(height: 22),
                _buildRecentScansSection(context, historyProvider, isDark),
                const SizedBox(height: 16),
                _buildBackendStatusBanner(context, auth.backendHealth, isDark),
                const SizedBox(height: 80),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildTopHeader(
    BuildContext context,
    bool isDark,
    AuthProvider auth,
    ProfileProvider profileProvider,
  ) {
    final hour = TimeOfDay.now().hour;
    final greeting = hour < 12
        ? 'Good morning'
        : hour < 17
            ? 'Good afternoon'
            : 'Good evening';

    final userFirstName = auth.user?.firstName ?? 'Guest';
    final userInitial = auth.user?.initial ?? '?';
    final activeProfileName =
        profileProvider.activeProfile?.profileName ?? userFirstName;
    final allergenCount = profileProvider.allergenCount;

    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '$greeting 👋',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w500,
                  color: isDark
                      ? const Color(0xFF94A3B8)
                      : const Color(0xFF6B7280),
                ),
              ),
              const SizedBox(height: 2),
              Text(
                userFirstName,
                style: TextStyle(
                  fontSize: 26,
                  fontWeight: FontWeight.bold,
                  color: isDark ? Colors.white : const Color(0xFF111827),
                  letterSpacing: -0.5,
                ),
              ),
              const SizedBox(height: 2),
              RichText(
                text: TextSpan(
                  text: 'Scanning for: ',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w400,
                    color: isDark
                        ? const Color(0xFF94A3B8)
                        : const Color(0xFF9CA3AF),
                  ),
                  children: [
                    TextSpan(
                      text: '$activeProfileName ($allergenCount allergens)',
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: Color(0xFF16A085),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: 8),
        Row(
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: isDark
                    ? const Color(0xFF1E293B)
                    : const Color(0xFFF3F4F6),
                shape: BoxShape.circle,
              ),
              child: IconButton(
                tooltip: 'Refresh',
                icon: Icon(
                  Icons.refresh_rounded,
                  color: isDark ? Colors.white : const Color(0xFF374151),
                  size: 20,
                ),
                onPressed: _refreshDashboard,
              ),
            ),
            const SizedBox(width: 10),
            InkWell(
              onTap: () {
                if (widget.onOpenProfile != null) {
                  widget.onOpenProfile!();
                } else {
                  Navigator.of(context).pushNamed(AppRoutes.profiles);
                }
              },
              borderRadius: BorderRadius.circular(22),
              child: Container(
                width: 44,
                height: 44,
                decoration: const BoxDecoration(
                  color: Color(0xFF16A085),
                  shape: BoxShape.circle,
                ),
                alignment: Alignment.center,
                child: Text(
                  userInitial,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildQuickActions(BuildContext context, bool isDark) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Quick Actions',
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.bold,
            color: isDark ? Colors.white : const Color(0xFF111827),
          ),
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            QuickActionCard(
              icon: Container(
                width: 32,
                height: 32,
                decoration: BoxDecoration(
                  color: const Color(0xFFEFF6FF),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Icon(
                  Icons.shield_outlined,
                  color: Color(0xFF3B82F6),
                  size: 20,
                ),
              ),
              title: 'My Allergens',
              onTap: () => Navigator.of(context).pushNamed(AppRoutes.allergens),
            ),
            const SizedBox(width: 10),
            QuickActionCard(
              icon: Container(
                width: 32,
                height: 32,
                decoration: BoxDecoration(
                  color: const Color(0xFFF5F3FF),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Icon(
                  Icons.search_rounded,
                  color: Color(0xFF8B5CF6),
                  size: 20,
                ),
              ),
              title: 'Search',
              onTap: () => Navigator.of(context).pushNamed(AppRoutes.search),
            ),
            const SizedBox(width: 10),
            QuickActionCard(
              icon: Container(
                width: 32,
                height: 32,
                decoration: BoxDecoration(
                  color: const Color(0xFFF3F4F6),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Icon(
                  Icons.access_time_rounded,
                  color: Color(0xFF6B7280),
                  size: 20,
                ),
              ),
              title: 'Scan History',
              onTap: () {
                if (widget.onOpenHistory != null) {
                  widget.onOpenHistory!();
                } else {
                  Navigator.of(context).pushNamed(AppRoutes.history);
                }
              },
            ),
            const SizedBox(width: 10),
            QuickActionCard(
              icon: Container(
                width: 32,
                height: 32,
                decoration: BoxDecoration(
                  color: const Color(0xFFECFDF5),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Icon(
                  Icons.settings_outlined,
                  color: Color(0xFF10B981),
                  size: 20,
                ),
              ),
              title: 'Settings',
              onTap: () => Navigator.of(context).pushNamed(AppRoutes.settings),
            ),
          ],
        ),
      ],
    );
  }

  /// Viva Bonus #3: Personal Safety Insights powered by GET /api/v1/history/stats.
  Widget _buildSafetyStatsStrip(HistoryStatsModel stats, bool isDark) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1E293B) : const Color(0xFFF8FAFC),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isDark ? const Color(0xFF334155) : const Color(0xFFE5E7EB),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Safety Insights',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                  color: isDark ? Colors.white : const Color(0xFF111827),
                ),
              ),
              Text(
                '${stats.totalScans} total scans',
                style: TextStyle(
                  fontSize: 12,
                  color: isDark
                      ? const Color(0xFF94A3B8)
                      : const Color(0xFF6B7280),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              _statPill('Safe', stats.safeCount, AppColors.safeText, AppColors.safeBg),
              const SizedBox(width: 8),
              _statPill('Caution', stats.cautionCount, AppColors.cautionText, AppColors.cautionBg),
              const SizedBox(width: 8),
              _statPill('Unsafe', stats.unsafeCount, AppColors.unsafeText, AppColors.unsafeBg),
            ],
          ),
          if (stats.topTriggeredAllergens.isNotEmpty) ...[
            const SizedBox(height: 10),
            Text(
              'Most triggered: ${stats.topTriggeredAllergens.take(3).map((e) => '${e.name} (${e.count})').join(' · ')}',
              style: TextStyle(
                fontSize: 12,
                color: isDark
                    ? const Color(0xFFCBD5E1)
                    : const Color(0xFF4B5563),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _statPill(String label, int count, Color textColor, Color bgColor) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 10),
        decoration: BoxDecoration(
          color: bgColor,
          borderRadius: BorderRadius.circular(10),
        ),
        child: Column(
          children: [
            Text(
              '$count',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: textColor,
              ),
            ),
            Text(
              label,
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w600,
                color: textColor,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildRecentScansSection(
    BuildContext context,
    HistoryProvider history,
    bool isDark,
  ) {
    final recentItems = history.items.take(3).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'Recent Scans',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: isDark ? Colors.white : const Color(0xFF111827),
              ),
            ),
            InkWell(
              onTap: () {
                if (widget.onOpenHistory != null) {
                  widget.onOpenHistory!();
                } else {
                  Navigator.of(context).pushNamed(AppRoutes.history);
                }
              },
              child: const Padding(
                padding: EdgeInsets.symmetric(horizontal: 4, vertical: 2),
                child: Text(
                  'See all',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: Color(0xFF16A085),
                  ),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        if (history.isLoading && recentItems.isEmpty)
          const Center(
            child: Padding(
              padding: EdgeInsets.all(24),
              child: CircularProgressIndicator(color: AppColors.teal),
            ),
          )
        else if (recentItems.isEmpty)
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: isDark ? const Color(0xFF1E293B) : const Color(0xFFF8FAFC),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: isDark ? const Color(0xFF334155) : const Color(0xFFE5E7EB),
              ),
            ),
            child: Column(
              children: [
                Icon(
                  Icons.document_scanner_outlined,
                  size: 32,
                  color: isDark ? const Color(0xFF64748B) : const Color(0xFF9CA3AF),
                ),
                const SizedBox(height: 8),
                Text(
                  'No scans yet',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    color: isDark ? Colors.white : const Color(0xFF111827),
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Paste or scan a food ingredient label to get an instant personalized safety verdict.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 12.5,
                    color: isDark ? const Color(0xFF94A3B8) : const Color(0xFF6B7280),
                  ),
                ),
              ],
            ),
          )
        else
          ListView.separated(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: recentItems.length,
            separatorBuilder: (_, _) => const SizedBox(height: 10),
            itemBuilder: (context, index) =>
                _buildRecentScanTile(context, recentItems[index], isDark),
          ),
      ],
    );
  }

  Widget _buildRecentScanTile(
    BuildContext context,
    ScanItem item,
    bool isDark,
  ) {
    return InkWell(
      onTap: () => Navigator.of(context).pushNamed(
        AppRoutes.historyDetail,
        arguments: item,
      ),
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: isDark ? const Color(0xFF1E293B) : Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: isDark ? const Color(0xFF334155) : const Color(0xFFE5E7EB),
          ),
        ),
        child: Row(
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: item.verdict.bg,
                borderRadius: BorderRadius.circular(12),
              ),
              alignment: Alignment.center,
              child: Text(
                item.verdict.icon,
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: item.verdict.color,
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    item.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 14.5,
                      fontWeight: FontWeight.w600,
                      color: isDark ? Colors.white : const Color(0xFF111827),
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    '${item.date} · ${item.ingredientCount} ingredients',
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
            const SizedBox(width: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: item.verdict.bg,
                borderRadius: BorderRadius.circular(999),
              ),
              child: Text(
                item.verdict.label,
                style: TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.bold,
                  color: item.verdict.color,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBackendStatusBanner(
    BuildContext context,
    BackendHealthModel? health,
    bool isDark,
  ) {
    final isOnline = health?.isOnline == true;
    return InkWell(
      onTap: () => Navigator.of(context).pushNamed(AppRoutes.settings),
      borderRadius: BorderRadius.circular(14),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: isOnline
              ? (isDark ? const Color(0xFF064E3B).withValues(alpha: 0.35) : const Color(0xFFECFDF5))
              : (isDark ? const Color(0xFF78350F).withValues(alpha: 0.35) : const Color(0xFFFFFBEB)),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: isOnline
                ? const Color(0xFF10B981).withValues(alpha: 0.4)
                : const Color(0xFFF59E0B).withValues(alpha: 0.5),
          ),
        ),
        child: Row(
          children: [
            Icon(
              isOnline ? Icons.cloud_done_outlined : Icons.cloud_off_outlined,
              size: 18,
              color: isOnline ? const Color(0xFF059669) : const Color(0xFFD97706),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                isOnline
                    ? 'Connected · ${health?.ingredientsCount ?? 0} KB ingredients · '
                        '${health?.dbLatencyMs?.round() ?? 0} ms DB'
                    : 'Backend API offline — tap to inspect connection in Settings',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                  color: isOnline
                      ? (isDark ? const Color(0xFF6EE7B7) : const Color(0xFF065F46))
                      : (isDark ? const Color(0xFFFDE68A) : const Color(0xFF92400E)),
                ),
              ),
            ),
            Icon(
              Icons.chevron_right_rounded,
              size: 18,
              color: isOnline ? const Color(0xFF059669) : const Color(0xFFD97706),
            ),
          ],
        ),
      ),
    );
  }
}

/// Compatibility alias matching the 65-file architecture naming.
typedef DashboardScreen = HomeScreen;
