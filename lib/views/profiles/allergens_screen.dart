import 'package:flutter/material.dart';
import 'package:foodlence/config/app_colors.dart';
import 'package:foodlence/models/allergen_model.dart';
import 'package:foodlence/models/profile_model.dart';
import 'package:foodlence/providers/profile_provider.dart';
import 'package:foodlence/widgets/app_toast.dart';
import 'package:provider/provider.dart';

/// Live Allergen & Severity management screen synced with PATCH /api/v1/profiles/{id}.
class AllergensScreen extends StatefulWidget {
  final Function(String, {Map<String, dynamic>? data})? go;
  final Widget? bottomNavigationBar;

  const AllergensScreen({
    super.key,
    this.go,
    this.bottomNavigationBar,
  });

  @override
  State<AllergensScreen> createState() => _AllergensScreenState();
}

class _AllergensScreenState extends State<AllergensScreen> {
  static const _teal = AppColors.teal;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final provider = context.read<ProfileProvider>();
      if (provider.profiles.isEmpty) {
        provider.loadProfiles();
      } else {
        provider.loadAllergenCatalog();
      }
    });
  }

  Future<void> _saveAllergens(
    ProfileProvider provider,
    List<ProfileAllergenItem> updated, {
    String? successMessage,
  }) async {
    final payload = updated.map((e) => e.toInputJson()).toList();
    final res = await provider.updateActiveProfileAllergens(payload);
    if (!mounted) return;
    if (res == null && provider.error != null) {
      AppToast.error(provider.error!, context: context);
    } else if (res != null && successMessage != null) {
      AppToast.success(successMessage, context: context);
    }
  }

  Future<void> _confirmDeleteAllergen(
    BuildContext context,
    ProfileProvider provider,
    List<ProfileAllergenItem> allergens,
    ProfileAllergenItem item,
  ) async {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final profileName = provider.activeProfile?.profileName ?? 'this profile';

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: isDark ? const Color(0xFF1E293B) : Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text(
          'Remove Allergen?',
          style: TextStyle(
            fontWeight: FontWeight.bold,
            color: isDark ? Colors.white : const Color(0xFF111827),
          ),
        ),
        content: Text(
          'Are you sure you want to remove "${item.name}" from $profileName?',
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

    if (confirmed != true || !mounted) return;
    final updated = allergens.where((a) => a.code != item.code).toList();
    await _saveAllergens(
      provider,
      updated,
      successMessage: '${item.name} removed from allergens.',
    );
  }

  void _showAddAllergenSheet(BuildContext context, ProfileProvider provider) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final current = provider.activeProfile;
    if (current == null) return;

    final existingCodes = current.allergens.map((a) => a.code).toSet();
    final available = provider.allergenCatalog
        .where((a) => !existingCodes.contains(a.code))
        .toList();

    if (available.isEmpty) {
      AppToast.info(
        'All supported allergen groups are already added.',
        context: context,
      );
      return;
    }

    Allergen selected = available.first;
    String severity = 'severe';

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: isDark ? const Color(0xFF1E293B) : Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (context, setModalState) => SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Add Allergen to ${current.profileName}',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: isDark ? Colors.white : const Color(0xFF111827),
                  ),
                ),
                const SizedBox(height: 14),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: available.map((a) {
                    final isSel = a.code == selected.code;
                    return ChoiceChip(
                      label: Text('${a.emoji} ${a.label}'),
                      selected: isSel,
                      selectedColor: _teal.withValues(alpha: 0.2),
                      onSelected: (_) => setModalState(() => selected = a),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 16),
                Text(
                  'Severity Level',
                  style: TextStyle(
                    fontWeight: FontWeight.w600,
                    color: isDark ? Colors.white70 : const Color(0xFF374151),
                  ),
                ),
                const SizedBox(height: 8),
                SegmentedButton<String>(
                  segments: const [
                    ButtonSegment(value: 'mild', label: Text('Mild')),
                    ButtonSegment(value: 'moderate', label: Text('Moderate')),
                    ButtonSegment(value: 'severe', label: Text('Severe')),
                  ],
                  selected: {severity},
                  onSelectionChanged: (v) =>
                      setModalState(() => severity = v.first),
                ),
                const SizedBox(height: 20),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    style: FilledButton.styleFrom(
                      backgroundColor: _teal,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                    ),
                    onPressed: () async {
                      Navigator.of(ctx).pop();
                      final next = [
                        ...current.allergens,
                        ProfileAllergenItem(
                          allergenGroupId: selected.allergenGroupId ?? 0,
                          code: selected.code,
                          name: selected.label,
                          iconCode: selected.iconCode,
                          severity: severity,
                        ),
                      ];
                      await _saveAllergens(
                        provider,
                        next,
                        successMessage: '${selected.label} added to allergens.',
                      );
                    },
                    child: const Text('Save Allergen'),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final provider = context.watch<ProfileProvider>();
    final active = provider.activeProfile;
    final allergens = active?.allergens ?? const <ProfileAllergenItem>[];

    return Scaffold(
      backgroundColor: isDark ? const Color(0xFF0F172A) : const Color(0xFFF8FAFC),
      bottomNavigationBar: widget.bottomNavigationBar,
      appBar: AppBar(
        backgroundColor: isDark ? const Color(0xFF1E293B) : Colors.white,
        elevation: 0,
        title: Text(
          active != null ? '${active.profileName} · Allergens' : 'My Allergens',
          style: TextStyle(
            color: isDark ? Colors.white : const Color(0xFF111827),
            fontWeight: FontWeight.bold,
            fontSize: 18,
          ),
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: _teal,
        foregroundColor: Colors.white,
        onPressed: provider.isLoading || active == null
            ? null
            : () => _showAddAllergenSheet(context, provider),
        icon: const Icon(Icons.add),
        label: const Text('Add Allergen'),
      ),
      body: provider.isLoading && active == null
          ? const Center(child: CircularProgressIndicator(color: _teal))
          : ListView(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 90),
              children: [
                if (provider.error != null)
                  Container(
                    padding: const EdgeInsets.all(12),
                    margin: const EdgeInsets.only(bottom: 12),
                    decoration: BoxDecoration(
                      color: isDark
                          ? const Color(0xFF450A0A)
                          : const Color(0xFFFEF2F2),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: isDark
                            ? const Color(0xFF7F1D1D)
                            : const Color(0xFFFECACA),
                      ),
                    ),
                    child: Text(
                      provider.error!,
                      style: TextStyle(
                        color: isDark
                            ? const Color(0xFFFCA5A5)
                            : const Color(0xFFB91C1C),
                      ),
                    ),
                  ),
                if (allergens.isEmpty)
                  Container(
                    padding: const EdgeInsets.all(24),
                    decoration: BoxDecoration(
                      color: isDark ? const Color(0xFF1E293B) : Colors.white,
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Column(
                      children: [
                        const Icon(Icons.shield_outlined, size: 42, color: _teal),
                        const SizedBox(height: 10),
                        Text(
                          'No allergens configured yet',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: isDark ? Colors.white : const Color(0xFF111827),
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          'Tap "Add Allergen" to select from the 9 FDA major allergen groups + sulfites.',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 13,
                            color: isDark
                                ? const Color(0xFF94A3B8)
                                : const Color(0xFF6B7280),
                          ),
                        ),
                      ],
                    ),
                  )
                else
                  for (final item in allergens)
                    Card(
                      margin: const EdgeInsets.only(bottom: 10),
                      color: isDark ? const Color(0xFF1E293B) : Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: ListTile(
                        leading: Text(
                          item.emoji,
                          style: const TextStyle(fontSize: 26),
                        ),
                        title: Text(
                          item.name,
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            color: isDark ? Colors.white : const Color(0xFF111827),
                          ),
                        ),
                        subtitle: Text('Severity: ${item.severityLabel} (${item.code})'),
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            PopupMenuButton<String>(
                              tooltip: 'Change severity',
                              initialValue: item.severity,
                              onSelected: (newSeverity) async {
                                final updated = allergens.map((a) {
                                  if (a.code != item.code) return a;
                                  return ProfileAllergenItem(
                                    allergenGroupId: a.allergenGroupId,
                                    code: a.code,
                                    name: a.name,
                                    iconCode: a.iconCode,
                                    severity: newSeverity,
                                  );
                                }).toList();
                                await _saveAllergens(
                                  provider,
                                  updated,
                                  successMessage:
                                      '${item.name} severity updated to ${newSeverity[0].toUpperCase()}${newSeverity.substring(1)}.',
                                );
                              },
                              itemBuilder: (_) => const [
                                PopupMenuItem(value: 'mild', child: Text('Mild')),
                                PopupMenuItem(value: 'moderate', child: Text('Moderate')),
                                PopupMenuItem(value: 'severe', child: Text('Severe')),
                              ],
                              child: const Icon(Icons.tune_rounded, size: 20),
                            ),
                            IconButton(
                              tooltip: 'Delete allergen',
                              icon: const Icon(
                                Icons.delete_outline,
                                color: Color(0xFFDC2626),
                              ),
                              onPressed: () => _confirmDeleteAllergen(
                                context,
                                provider,
                                allergens,
                                item,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
              ],
            ),
    );
  }
}
