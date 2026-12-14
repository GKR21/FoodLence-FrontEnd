import 'package:flutter/material.dart';
import 'package:foodlence/config/app_routes.dart';
import 'package:foodlence/models/profile_model.dart';
import 'package:foodlence/providers/auth_provider.dart';
import 'package:foodlence/providers/history_provider.dart';
import 'package:foodlence/providers/profile_provider.dart';
import 'package:foodlence/providers/scan_provider.dart';
import 'package:foodlence/widgets/app_toast.dart';
import 'package:provider/provider.dart';

class ProfileScreen extends StatelessWidget {
  final dynamic state;
  final Function(String, [Map<String, dynamic>?])? go;
  final bool showBottomNav;
  final ValueChanged<int>? onTabSelected;

  const ProfileScreen({
    super.key,
    this.state,
    this.go,
    this.showBottomNav = true,
    this.onTabSelected,
  });

  static const Color primaryColor = Color(0xFF16A085);
  static const Color backgroundColor = Color(0xFFF8FAFC);

  void _handleNavigation(
    BuildContext context,
    String screen, [
    Map<String, dynamic>? args,
  ]) {
    if (go != null) {
      go!(screen, args);
      return;
    }
    final target = screen.toLowerCase();
    if (target == 'allergens') {
      Navigator.of(context).pushNamed(AppRoutes.allergens);
    } else if (target == 'login') {
      _confirmLogout(context);
    } else {
      Navigator.of(context).pushNamed(AppRoutes.settings);
    }
  }

  Future<void> _confirmLogout(BuildContext context) async {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: isDark ? const Color(0xFF1E293B) : Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text(
          'Sign Out?',
          style: TextStyle(
            fontWeight: FontWeight.bold,
            color: isDark ? Colors.white : const Color(0xFF111827),
          ),
        ),
        content: Text(
          'Are you sure you want to sign out of your account?',
          style: TextStyle(
            color: isDark ? const Color(0xFF94A3B8) : const Color(0xFF4B5563),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: Text(
              'Cancel',
              style: TextStyle(
                color: isDark ? Colors.white70 : const Color(0xFF6B7280),
              ),
            ),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: const Color(0xFFDC2626),
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Sign Out'),
          ),
        ],
      ),
    );

    if (confirmed != true || !context.mounted) return;
    if (go != null) {
      go!('login');
      return;
    }
    await _performLogout(context);
  }

  Future<void> _confirmDeleteProfile(
    BuildContext sheetContext,
    ProfileProvider provider,
    ProfileModel profile,
    bool isDark,
  ) async {
    final confirmed = await showDialog<bool>(
      context: sheetContext,
      builder: (ctx) => AlertDialog(
        backgroundColor: isDark ? const Color(0xFF1E293B) : Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text(
          'Delete Profile?',
          style: TextStyle(
            fontWeight: FontWeight.bold,
            color: isDark ? Colors.white : const Color(0xFF111827),
          ),
        ),
        content: Text(
          'Are you sure you want to delete "${profile.profileName}" and its allergen settings? This action cannot be undone.',
          style: TextStyle(
            color: isDark ? const Color(0xFF94A3B8) : const Color(0xFF4B5563),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: Text(
              'Cancel',
              style: TextStyle(
                color: isDark ? Colors.white70 : const Color(0xFF6B7280),
              ),
            ),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: const Color(0xFFDC2626),
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirmed != true) return;
    final deleted = await provider.deleteProfile(profile.profileId);
    if (deleted) {
      AppToast.success('Profile "${profile.profileName}" deleted.');
    } else {
      AppToast.error(provider.error ?? 'Failed to delete profile.');
    }
  }

  Future<void> _performLogout(BuildContext context) async {
    await context.read<AuthProvider>().logout();
    if (!context.mounted) return;
    context.read<ProfileProvider>().clear();
    context.read<HistoryProvider>().clear();
    context.read<ScanProvider>().clear();
    AppToast.info('Signed out successfully.');
    Navigator.of(context).pushNamedAndRemoveUntil(AppRoutes.login, (_) => false);
  }

  void _showSwitchProfileModal(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: isDark ? const Color(0xFF1E293B) : Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) {
        return Consumer<ProfileProvider>(
          builder: (context, provider, _) {
            return SafeArea(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 20),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Allergen Profiles (${provider.profiles.length}/5)',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color: isDark ? Colors.white : const Color(0xFF111827),
                          ),
                        ),
                        IconButton(
                          icon: Icon(
                            Icons.close,
                            color: isDark ? Colors.white : Colors.black,
                          ),
                          onPressed: () => Navigator.of(ctx).pop(),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    for (final profile in provider.profiles)
                      _buildProfileSheetTile(ctx, provider, profile, isDark),
                    const SizedBox(height: 12),
                    SizedBox(
                      width: double.infinity,
                      child: FilledButton.icon(
                        style: FilledButton.styleFrom(
                          backgroundColor: primaryColor,
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                        onPressed: provider.canAddProfile
                            ? () {
                                Navigator.of(ctx).pop();
                                Navigator.of(context).pushNamed(AppRoutes.addProfile);
                              }
                            : null,
                        icon: const Icon(Icons.person_add_alt_1_outlined),
                        label: Text(
                          provider.canAddProfile
                              ? 'Add Family Profile'
                              : 'Maximum 5 Profiles Reached',
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildProfileSheetTile(
    BuildContext sheetContext,
    ProfileProvider provider,
    ProfileModel profile,
    bool isDark,
  ) {
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
      leading: CircleAvatar(
        backgroundColor:
            profile.isDefault ? primaryColor : const Color(0xFF3B82F6),
        child: Text(
          profile.initial,
          style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
        ),
      ),
      title: Text(
        profile.isDefault ? '${profile.profileName} (Active)' : profile.profileName,
        style: TextStyle(
          fontWeight: profile.isDefault ? FontWeight.bold : FontWeight.w500,
          color: isDark ? Colors.white : const Color(0xFF111827),
        ),
      ),
      subtitle: Text(
        profile.allergenSummary,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(
          fontSize: 12.5,
          color: isDark ? const Color(0xFF94A3B8) : const Color(0xFF6B7280),
        ),
      ),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (profile.isDefault)
            const Icon(Icons.check_circle, color: primaryColor)
          else if (provider.profiles.length > 1)
            IconButton(
              tooltip: 'Delete profile',
              icon: const Icon(Icons.delete_outline, color: Color(0xFFDC2626), size: 20),
              onPressed: () => _confirmDeleteProfile(
                sheetContext,
                provider,
                profile,
                isDark,
              ),
            ),
        ],
      ),
      onTap: () async {
        if (!profile.isDefault) {
          final switched = await provider.switchActiveProfile(profile.profileId);
          if (switched) {
            AppToast.success('Switched to "${profile.profileName}".');
          } else if (provider.error != null) {
            AppToast.error(provider.error!);
          }
        }
        if (sheetContext.mounted) {
          Navigator.of(sheetContext).pop();
        }
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final auth = context.watch<AuthProvider>();
    final profileProvider = context.watch<ProfileProvider>();
    final active = profileProvider.activeProfile;

    final userName = auth.user?.name ?? 'User';
    final userEmail = auth.user?.email ?? '';
    final userInitial = auth.user?.initial ?? '?';

    final menuItems = [
      {
        'icon': '🛡️',
        'label': 'My Allergens & Additives',
        'sub':
            '${active?.allergens.length ?? 0} allergens · ${active?.avoidedAdditives.length ?? 0} additives',
        'screen': 'allergens',
      },
      {
        'icon': '🩺',
        'label': 'Backend & Diagnostics',
        'sub': auth.backendHealth?.isOnline == true ? 'Connected' : 'Check status',
        'screen': 'settings',
      },
      {
        'icon': '🎨',
        'label': 'Appearance & Settings',
        'sub': 'Theme, server URL, privacy',
        'screen': 'settings',
      },
    ];

    return Scaffold(
      backgroundColor: isDark ? const Color(0xFF0F172A) : backgroundColor,
      body: SafeArea(
        child: RefreshIndicator(
          color: primaryColor,
          onRefresh: () => profileProvider.loadProfiles(),
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 32),
            children: [
              Text(
                'Profile',
                style: TextStyle(
                  fontSize: 26,
                  fontWeight: FontWeight.bold,
                  color: isDark ? Colors.white : const Color(0xFF111827),
                ),
              ),
              const SizedBox(height: 16),

              // Account & Active Profile Card
              Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: isDark ? const Color(0xFF1E293B) : Colors.white,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: isDark ? const Color(0xFF334155) : const Color(0xFFE5E7EB),
                  ),
                ),
                child: Column(
                  children: [
                    Row(
                      children: [
                        Container(
                          width: 56,
                          height: 56,
                          decoration: const BoxDecoration(
                            color: primaryColor,
                            shape: BoxShape.circle,
                          ),
                          alignment: Alignment.center,
                          child: Text(
                            userInitial,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 22,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                userName,
                                style: TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.bold,
                                  color: isDark ? Colors.white : const Color(0xFF111827),
                                ),
                              ),
                              if (userEmail.isNotEmpty)
                                Text(
                                  userEmail,
                                  style: TextStyle(
                                    fontSize: 13,
                                    color: isDark
                                        ? const Color(0xFF94A3B8)
                                        : const Color(0xFF6B7280),
                                  ),
                                ),
                              const SizedBox(height: 4),
                              Text(
                                'Active profile: ${active?.profileName ?? "Loading..."}',
                                style: const TextStyle(
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w600,
                                  color: primaryColor,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: () => _showSwitchProfileModal(context),
                            icon: const Icon(Icons.switch_account_outlined, size: 18),
                            label: Text(
                              'Switch (${profileProvider.profiles.length}/5)',
                            ),
                            style: OutlinedButton.styleFrom(
                              foregroundColor: primaryColor,
                              side: const BorderSide(color: primaryColor),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: FilledButton.icon(
                            onPressed: profileProvider.canAddProfile
                                ? () => Navigator.of(context)
                                    .pushNamed(AppRoutes.addProfile)
                                : null,
                            icon: const Icon(Icons.add, size: 18),
                            label: const Text('New Profile'),
                            style: FilledButton.styleFrom(
                              backgroundColor: primaryColor,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 20),

              // Menu List
              Container(
                decoration: BoxDecoration(
                  color: isDark ? const Color(0xFF1E293B) : Colors.white,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: isDark ? const Color(0xFF334155) : const Color(0xFFE5E7EB),
                  ),
                ),
                child: Column(
                  children: [
                    for (int i = 0; i < menuItems.length; i++) ...[
                      ListTile(
                        leading: Text(
                          menuItems[i]['icon']!,
                          style: const TextStyle(fontSize: 22),
                        ),
                        title: Text(
                          menuItems[i]['label']!,
                          style: TextStyle(
                            fontWeight: FontWeight.w600,
                            color: isDark ? Colors.white : const Color(0xFF111827),
                          ),
                        ),
                        subtitle: Text(
                          menuItems[i]['sub']!,
                          style: TextStyle(
                            fontSize: 12.5,
                            color: isDark
                                ? const Color(0xFF94A3B8)
                                : const Color(0xFF6B7280),
                          ),
                        ),
                        trailing: const Icon(Icons.chevron_right_rounded),
                        onTap: () => _handleNavigation(
                          context,
                          menuItems[i]['screen']!,
                        ),
                      ),
                      if (i < menuItems.length - 1)
                        Divider(
                          height: 1,
                          indent: 16,
                          endIndent: 16,
                          color: isDark
                              ? const Color(0xFF334155)
                              : const Color(0xFFF3F4F6),
                        ),
                    ],
                  ],
                ),
              ),

              const SizedBox(height: 20),

              // Sign Out Button
              OutlinedButton.icon(
                onPressed: () => _confirmLogout(context),
                icon: const Icon(Icons.logout_rounded, color: Color(0xFFDC2626)),
                label: const Text(
                  'Sign Out',
                  style: TextStyle(
                    color: Color(0xFFDC2626),
                    fontWeight: FontWeight.w600,
                  ),
                ),
                style: OutlinedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  side: const BorderSide(color: Color(0xFFFECACA)),
                  backgroundColor: isDark
                      ? const Color(0xFF450A0A).withValues(alpha: 0.3)
                      : const Color(0xFFFEF2F2),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Compatibility alias matching the 65-file architecture naming.
typedef ProfilesScreen = ProfileScreen;
