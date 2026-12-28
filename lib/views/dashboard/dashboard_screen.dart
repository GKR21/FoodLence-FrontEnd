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
          'imagePath': result.imagePath,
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
      backgroundColor: isDark
          ? const Color(0xFF0F172A)
          : AppColors.surfaceGreenTint,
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
                _buildRecentScansSection(
                  context,
                  historyProvider,
                  isDark,
                  auth.isAuthenticated,
                ),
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
    final userInitial = auth.user?.initial ?? userFirstName[0].toUpperCase();
    final activeProfileName =
        profileProvider.activeProfile?.profileName ?? userFirstName;
    final allergenCount = profileProvider.allergenCount;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                greeting,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: isDark ? const Color(0xFF94A3B8) : AppColors.gray,
                ),
              ),
              const SizedBox(height: 3),
              Text(
                userFirstName,
                style: TextStyle(
                  fontSize: 28,
                  fontWeight: FontWeight.w800,
                  color: isDark ? Colors.white : AppColors.textDark,
                  letterSpacing: -0.7,
                ),
              ),
              const SizedBox(height: 9),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 7,
                ),
                decoration: BoxDecoration(
                  color: isDark
                      ? const Color(0xFF123E37)
                      : AppColors.primaryLight,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.shield_outlined,
                      color: AppColors.teal,
                      size: 15,
                    ),
                    const SizedBox(width: 6),
                    Flexible(
                      child: Text(
                        '$activeProfileName  ?  $allergenCount allergens',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w700,
                          color: isDark
                              ? const Color(0xFFA7F3D0)
                              : AppColors.teal,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: 12),
        Padding(
          padding: const EdgeInsets.only(top: 8),
          child: Row(
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: isDark ? const Color(0xFF1E293B) : Colors.white,
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: isDark
                        ? const Color(0xFF334155)
                        : AppColors.primaryLight,
                  ),
                ),
                child: IconButton(
                  tooltip: 'Refresh dashboard',
                  icon: Icon(
                    Icons.refresh_rounded,
                    color: isDark ? Colors.white : AppColors.textSecondary,
                    size: 19,
                  ),
                  onPressed: _refreshDashboard,
                ),
              ),
              const SizedBox(width: 9),
              InkWell(
                onTap: () {
                  if (widget.onOpenProfile != null) {
                    widget.onOpenProfile!();
                  } else {
                    Navigator.of(context).pushNamed(AppRoutes.profiles);
                  }
                },
                borderRadius: BorderRadius.circular(24),
                child: Container(
                  width: 42,
                  height: 42,
                  decoration: const BoxDecoration(
                    gradient: LinearGradient(
                      colors: [AppColors.teal, AppColors.primaryGreen],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    shape: BoxShape.circle,
                  ),
                  alignment: Alignment.center,
                  child: Text(
                    userInitial,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ),
            ],
          ),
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
              accentColor: AppColors.teal,
              tintColor: const Color(0xFFDDF3EB),
              icon: Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: AppColors.primaryLight,
                  borderRadius: BorderRadius.circular(13),
                ),
                child: const Icon(
                  Icons.shield_outlined,
                  color: AppColors.teal,
                  size: 20,
                ),
              ),
              title: 'My Allergens',
              onTap: () => Navigator.of(context).pushNamed(AppRoutes.allergens),
            ),
            const SizedBox(width: 10),
            QuickActionCard(
              accentColor: AppColors.primaryGreen,
              tintColor: const Color(0xFFE4F5E8),
              icon: Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: AppColors.primaryLight,
                  borderRadius: BorderRadius.circular(13),
                ),
                child: const Icon(
                  Icons.search_rounded,
                  color: AppColors.primaryGreen,
                  size: 20,
                ),
              ),
              title: 'Search',
              onTap: () => Navigator.of(context).pushNamed(AppRoutes.search),
            ),
            const SizedBox(width: 10),
            QuickActionCard(
              accentColor: AppColors.navyAccent,
              tintColor: const Color(0xFFEAF0FA),
              icon: Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: const Color(0xFFEAF0FA),
                  borderRadius: BorderRadius.circular(13),
                ),
                child: const Icon(
                  Icons.access_time_rounded,
                  color: AppColors.navyAccent,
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
              accentColor: AppColors.teal,
              tintColor: const Color(0xFFDDF3EB),
              icon: Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: AppColors.primaryLight,
                  borderRadius: BorderRadius.circular(13),
                ),
                child: const Icon(
                  Icons.settings_outlined,
                  color: AppColors.teal,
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
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1E293B) : Colors.white,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(
          color: isDark ? const Color(0xFF334155) : AppColors.primaryLight,
        ),
        boxShadow: [
          BoxShadow(
            color: isDark
                ? Colors.black.withValues(alpha: 0.12)
                : const Color(0x0A163A31),
            blurRadius: 16,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: isDark
                      ? const Color(0xFF123E37)
                      : AppColors.primaryLight,
                  borderRadius: BorderRadius.circular(13),
                ),
                child: const Icon(
                  Icons.insights_rounded,
                  color: AppColors.teal,
                  size: 20,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Safety snapshot',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w800,
                        color: isDark ? Colors.white : AppColors.textDark,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Your saved scan results',
                      style: TextStyle(
                        fontSize: 11,
                        color: isDark
                            ? const Color(0xFF94A3B8)
                            : AppColors.gray,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: isDark
                      ? const Color(0xFF334155)
                      : AppColors.surfaceGreenTint,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  '${stats.totalScans} scans',
                  style: TextStyle(
                    color: isDark ? Colors.white : AppColors.textSecondary,
                    fontSize: 10.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              _statPill(
                'Safe',
                stats.safeCount,
                AppColors.safeText,
                AppColors.safeBg,
              ),
              const SizedBox(width: 8),
              _statPill(
                'Caution',
                stats.cautionCount,
                AppColors.cautionText,
                AppColors.cautionBg,
              ),
              const SizedBox(width: 8),
              _statPill(
                'Unsafe',
                stats.unsafeCount,
                AppColors.unsafeText,
                AppColors.unsafeBg,
              ),
            ],
          ),
          if (stats.topTriggeredAllergens.isNotEmpty) ...[
            const SizedBox(height: 12),
            Text(
              'Most triggered: ${stats.topTriggeredAllergens.take(3).map((e) => '${e.name} (${e.count})').join(' ? ')}',
              style: TextStyle(
                fontSize: 11.5,
                color: isDark
                    ? const Color(0xFFCBD5E1)
                    : AppColors.textSecondary,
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
    bool isAuthenticated,
  ) {
    final recentItems = history.items.take(3).toList();
    final textColor = isDark ? Colors.white : AppColors.textDark;
    final mutedColor = isDark ? const Color(0xFF94A3B8) : AppColors.gray;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'Recent scans',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w800,
                color: textColor,
              ),
            ),
            TextButton.icon(
              onPressed: () {
                if (widget.onOpenHistory != null) {
                  widget.onOpenHistory!();
                } else {
                  Navigator.of(context).pushNamed(AppRoutes.history);
                }
              },
              style: TextButton.styleFrom(
                foregroundColor: AppColors.teal,
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 7,
                ),
                backgroundColor: isDark
                    ? const Color(0xFF123E37)
                    : AppColors.primaryLight,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(999),
                ),
                textStyle: const TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                ),
              ),
              icon: const Icon(Icons.arrow_forward_rounded, size: 14),
              label: const Text('See all'),
            ),
          ],
        ),
        const SizedBox(height: 12),
        if (history.isLoading && recentItems.isEmpty && isAuthenticated)
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: isDark ? const Color(0xFF1E293B) : Colors.white,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(
                color: isDark
                    ? const Color(0xFF334155)
                    : AppColors.primaryLight,
              ),
            ),
            child: Row(
              children: [
                const SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(
                    color: AppColors.teal,
                    strokeWidth: 2,
                  ),
                ),
                const SizedBox(width: 12),
                Text(
                  'Loading your scans?',
                  style: TextStyle(color: mutedColor, fontSize: 12),
                ),
              ],
            ),
          )
        else if (recentItems.isEmpty)
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(17),
            decoration: BoxDecoration(
              color: isDark ? const Color(0xFF1E293B) : Colors.white,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(
                color: isDark
                    ? const Color(0xFF334155)
                    : AppColors.primaryLight,
              ),
              boxShadow: [
                BoxShadow(
                  color: isDark
                      ? Colors.black.withValues(alpha: 0.10)
                      : const Color(0x08163A31),
                  blurRadius: 14,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Row(
              children: [
                Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [AppColors.primaryLight, Color(0xFFEAF5F1)],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: const Icon(
                    Icons.document_scanner_outlined,
                    color: AppColors.teal,
                    size: 24,
                  ),
                ),
                const SizedBox(width: 13),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'No scans yet',
                        style: TextStyle(
                          color: textColor,
                          fontSize: 13,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Scan a product and your recent results will appear here.',
                        style: TextStyle(
                          color: mutedColor,
                          fontSize: 11.5,
                          height: 1.35,
                        ),
                      ),
                    ],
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
      onTap: () => Navigator.of(
        context,
      ).pushNamed(AppRoutes.historyDetail, arguments: item),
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
              ? (isDark
                    ? const Color(0xFF064E3B).withValues(alpha: 0.35)
                    : const Color(0xFFECFDF5))
              : (isDark
                    ? const Color(0xFF78350F).withValues(alpha: 0.35)
                    : const Color(0xFFFFFBEB)),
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
              color: isOnline
                  ? const Color(0xFF059669)
                  : const Color(0xFFD97706),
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
                      ? (isDark
                            ? const Color(0xFF6EE7B7)
                            : const Color(0xFF065F46))
                      : (isDark
                            ? const Color(0xFFFDE68A)
                            : const Color(0xFF92400E)),
                ),
              ),
            ),
            Icon(
              Icons.chevron_right_rounded,
              size: 18,
              color: isOnline
                  ? const Color(0xFF059669)
                  : const Color(0xFFD97706),
            ),
          ],
        ),
      ),
    );
  }
}

/// Compatibility alias matching the 65-file architecture naming.
typedef DashboardScreen = HomeScreen;
