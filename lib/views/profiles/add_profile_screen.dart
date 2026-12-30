import 'package:flutter/material.dart';
import 'package:foodlence/config/app_colors.dart';
import 'package:foodlence/providers/profile_provider.dart';
import 'package:foodlence/widgets/app_toast.dart';
import 'package:provider/provider.dart';

/// Create a new allergen profile (up to 5 per user) via POST /api/v1/profiles.
class AddProfileScreen extends StatefulWidget {
  const AddProfileScreen({super.key});

  @override
  State<AddProfileScreen> createState() => _AddProfileScreenState();
}

class _AddProfileScreenState extends State<AddProfileScreen> {
  final _nameCtrl = TextEditingController();
  final Map<String, String> _selectedSeverity = {};
  bool _makeDefault = false;
  String? _localError;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        context.read<ProfileProvider>().loadAllergenCatalog();
      }
    });
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final name = _nameCtrl.text.trim();
    if (name.isEmpty) {
      setState(() => _localError = 'Please enter a profile name.');
      AppToast.error('Please enter a profile name.', context: context);
      return;
    }
    setState(() => _localError = null);

    final provider = context.read<ProfileProvider>();
    final allergensPayload = _selectedSeverity.entries
        .map((e) => {'allergen_code': e.key, 'severity': e.value})
        .toList();

    final created = await provider.createProfile(
      profileName: name,
      isDefault: _makeDefault,
      allergens: allergensPayload,
    );
    if (!mounted) return;

    if (created != null) {
      AppToast.success('Profile "${created.profileName}" created!');
      Navigator.of(context).pop(created);
    } else {
      final err = provider.error ?? 'Failed to create profile.';
      setState(() => _localError = err);
      AppToast.error(err, context: context);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final provider = context.watch<ProfileProvider>();
    final catalog = provider.allergenCatalog;

    return Scaffold(
      backgroundColor: isDark ? const Color(0xFF0F172A) : const Color(0xFFF8FAFC),
      appBar: AppBar(
        backgroundColor: isDark ? const Color(0xFF1E293B) : Colors.white,
        elevation: 0,
        title: Text(
          'Create Allergen Profile',
          style: TextStyle(
            color: isDark ? Colors.white : const Color(0xFF111827),
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            if (_localError != null)
              Container(
                padding: const EdgeInsets.all(12),
                margin: const EdgeInsets.only(bottom: 14),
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
                  _localError!,
                  style: TextStyle(
                    color: isDark
                        ? const Color(0xFFFCA5A5)
                        : const Color(0xFFB91C1C),
                  ),
                ),
              ),
            TextField(
              controller: _nameCtrl,
              decoration: InputDecoration(
                labelText: 'Profile Name',
                hintText: 'e.g. Sachini, Child, Dad',
                filled: true,
                fillColor: isDark ? const Color(0xFF1E293B) : Colors.white,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
            ),
            const SizedBox(height: 12),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(
                'Set as active profile',
                style: TextStyle(
                  color: isDark ? Colors.white : const Color(0xFF111827),
                  fontWeight: FontWeight.w600,
                ),
              ),
              value: _makeDefault,
              activeThumbColor: AppColors.teal,
              onChanged: (v) => setState(() => _makeDefault = v),
            ),
            const SizedBox(height: 14),
            Text(
              'Select Allergens (${_selectedSeverity.length})',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: isDark ? Colors.white : const Color(0xFF111827),
              ),
            ),
            const SizedBox(height: 10),
            for (final allergen in catalog) ...[
              Builder(
                builder: (context) {
                  final selected = _selectedSeverity.containsKey(allergen.code);
                  return Card(
                    margin: const EdgeInsets.only(bottom: 8),
                    color: isDark ? const Color(0xFF1E293B) : Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                      side: BorderSide(
                        color: selected ? AppColors.teal : Colors.transparent,
                        width: 1.5,
                      ),
                    ),
                    child: Column(
                      children: [
                        CheckboxListTile(
                          value: selected,
                          activeColor: AppColors.teal,
                          title: Text('${allergen.emoji} ${allergen.label}'),
                          subtitle: Text(
                            selected
                                ? 'Severity: ${_selectedSeverity[allergen.code]}'
                                : (allergen.description ?? allergen.code),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          onChanged: (checked) {
                            setState(() {
                              if (checked == true) {
                                _selectedSeverity[allergen.code] = 'severe';
                              } else {
                                _selectedSeverity.remove(allergen.code);
                              }
                            });
                          },
                        ),
                        if (selected)
                          Padding(
                            padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                            child: SegmentedButton<String>(
                              segments: const [
                                ButtonSegment(value: 'mild', label: Text('Mild')),
                                ButtonSegment(
                                  value: 'moderate',
                                  label: Text('Moderate'),
                                ),
                                ButtonSegment(
                                  value: 'severe',
                                  label: Text('Severe'),
                                ),
                              ],
                              selected: {_selectedSeverity[allergen.code]!},
                              onSelectionChanged: (v) {
                                setState(() {
                                  _selectedSeverity[allergen.code] = v.first;
                                });
                              },
                            ),
                          ),
                      ],
                    ),
                  );
                },
              ),
            ],
            const SizedBox(height: 20),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.teal,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                onPressed: provider.isLoading ? null : _submit,
                child: provider.isLoading
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : const Text(
                        'Save Profile',
                        style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
                      ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
