import 'package:flutter/material.dart';
import 'package:foodlence/config/app_colors.dart';
import 'package:foodlence/config/app_routes.dart';
import 'package:foodlence/models/scan_model.dart';
import 'package:foodlence/models/scan_result_model.dart';
import 'package:foodlence/providers/history_provider.dart';
import 'package:provider/provider.dart';

/// Shows full live details of a single saved scan, with zero-rescan Family Safety Matrix switching.
class HistoryDetailScreen extends StatefulWidget {
  final ScanItem item;
  final VoidCallback? onBack;
  final VoidCallback? onScanAnother;

  const HistoryDetailScreen({
    super.key,
    required this.item,
    this.onBack,
    this.onScanAnother,
  });

  @override
  State<HistoryDetailScreen> createState() => _HistoryDetailScreenState();
}

class _HistoryDetailScreenState extends State<HistoryDetailScreen> {
  static const _teal = AppColors.teal;

  AnalysisResultModel? _detail;
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadDetail();
  }

  Future<void> _loadDetail({String? profileId}) async {
    if (widget.item.scanId.isEmpty) {
      setState(() => _loading = false);
      return;
    }
    setState(() {
      _loading = true;
      _error = null;
    });
    final fetched = await context.read<HistoryProvider>().fetchDetail(
          widget.item.scanId,
          profileId: profileId,
        );
    if (!mounted) return;
    setState(() {
      _detail = fetched;
      _loading = false;
      if (fetched == null) {
        _error = context.read<HistoryProvider>().error ??
            'Failed to load scan details.';
      }
    });
  }

  String _messageFor(Verdict v) => switch (v) {
        Verdict.safe =>
          'No ingredients matching the selected allergen profile were found.',
        Verdict.caution =>
          'Precautionary traces, avoided additives, or unverified ingredients require attention.',
        Verdict.unsafe =>
          'This product contains confirmed ingredients matching the selected allergen profile.',
      };

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final verdict = _detail?.verdict ?? widget.item.verdict;
    final title = _detail?.productName ?? widget.item.name;

    return Scaffold(
      backgroundColor: isDark ? const Color(0xFF0F172A) : AppColors.surfaceSlate,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  GestureDetector(
                    onTap: widget.onBack ?? () => Navigator.of(context).maybePop(),
                    behavior: HitTestBehavior.opaque,
                    child: const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.arrow_back, size: 20, color: _teal),
                        SizedBox(width: 8),
                        Text(
                          'Back',
                          style: TextStyle(
                            color: _teal,
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (widget.item.scanId.isNotEmpty)
                    IconButton(
                      tooltip: 'Delete scan',
                      icon: const Icon(Icons.delete_outline, color: Color(0xFFDC2626)),
                      onPressed: () async {
                        final confirmed = await showDialog<bool>(
                          context: context,
                          builder: (ctx) => AlertDialog(
                            backgroundColor:
                                isDark ? const Color(0xFF1E293B) : Colors.white,
                            title: const Text('Delete Scan'),
                            content: Text(
                              'Delete "${widget.item.name}" from your scan history?',
                            ),
                            actions: [
                              TextButton(
                                onPressed: () => Navigator.of(ctx).pop(false),
                                child: const Text('Cancel'),
                              ),
                              FilledButton(
                                style: FilledButton.styleFrom(
                                  backgroundColor: const Color(0xFFDC2626),
                                ),
                                onPressed: () => Navigator.of(ctx).pop(true),
                                child: const Text('Delete'),
                              ),
                            ],
                          ),
                        );
                        if (confirmed != true || !context.mounted) return;
                        final ok = await context
                            .read<HistoryProvider>()
                            .deleteScan(widget.item.scanId);
                        if (ok && context.mounted) {
                          Navigator.of(context).maybePop();
                        }
                      },
                    ),
                ],
              ),
              const SizedBox(height: 16),
              Text(
                title,
                style: TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                  color: isDark ? Colors.white : const Color(0xFF111827),
                ),
              ),
              const SizedBox(height: 4),
              Text(
                'Scanned ${widget.item.date}'
                '${_detail?.profileName != null ? ' · Profile: ${_detail!.profileName}' : ''}',
                style: TextStyle(
                  fontSize: 13,
                  color: isDark ? const Color(0xFF94A3B8) : const Color(0xFF6B7280),
                ),
              ),
              const SizedBox(height: 16),

              // Verdict Card
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: verdict.bg,
                  borderRadius: BorderRadius.circular(18),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          width: 34,
                          height: 34,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: verdict.dot,
                            shape: BoxShape.circle,
                          ),
                          child: Text(
                            verdict.icon,
                            style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Text(
                          verdict.label,
                          style: TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.bold,
                            color: verdict.color,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Text(
                      _messageFor(verdict),
                      style: TextStyle(
                        fontSize: 13.5,
                        height: 1.5,
                        color: verdict.color,
                      ),
                    ),
                  ],
                ),
              ),

              if (_loading) ...[
                const SizedBox(height: 28),
                const Center(child: CircularProgressIndicator(color: _teal)),
              ] else if (_error != null) ...[
                const SizedBox(height: 16),
                Text(_error!, style: const TextStyle(color: Color(0xFFDC2626))),
              ] else if (_detail != null) ...[
                // Family Safety Matrix (Zero-rescan switching)
                if (_detail!.familyMatrix.length > 1) ...[
                  const SizedBox(height: 20),
                  Text(
                    'Evaluate for Another Profile',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: isDark ? Colors.white : const Color(0xFF111827),
                    ),
                  ),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: _detail!.familyMatrix.map((m) {
                      final active = m.profileId == _detail!.profileId;
                      return ActionChip(
                        avatar: CircleAvatar(
                          backgroundColor: m.verdict.dot,
                          child: Text(
                            m.verdict.icon,
                            style: const TextStyle(color: Colors.white, fontSize: 11),
                          ),
                        ),
                        label: Text('${m.profileName} (${m.verdict.label})'),
                        side: BorderSide(
                          color: active ? _teal : Colors.transparent,
                          width: 1.5,
                        ),
                        onPressed: () => _loadDetail(profileId: m.profileId),
                      );
                    }).toList(),
                  ),
                ],

                // Findings
                if (_detail!.findings.isNotEmpty) ...[
                  const SizedBox(height: 20),
                  Text(
                    'Triggered Alerts (${_detail!.findings.length})',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: isDark ? Colors.white : const Color(0xFF111827),
                    ),
                  ),
                  const SizedBox(height: 8),
                  for (final f in _detail!.findings)
                    Card(
                      margin: const EdgeInsets.only(bottom: 8),
                      color: isDark ? const Color(0xFF1E293B) : Colors.white,
                      child: ListTile(
                        title: Text(
                          '${f.canonicalName} · ${f.allergenName ?? "Additive"}',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            color: isDark ? Colors.white : const Color(0xFF111827),
                          ),
                        ),
                        subtitle: Text(f.reason),
                        trailing: const Icon(Icons.chevron_right),
                        onTap: () => Navigator.of(context).pushNamed(
                          AppRoutes.ingredientDetail,
                          arguments: f.slug,
                        ),
                      ),
                    ),
                ],

                // Ingredients Breakdown
                const SizedBox(height: 20),
                Text(
                  'Detected Ingredients (${_detail!.ingredients.length})',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: isDark ? Colors.white : const Color(0xFF111827),
                  ),
                ),
                const SizedBox(height: 8),
                for (final ing in _detail!.ingredients)
                  Card(
                    margin: const EdgeInsets.only(bottom: 6),
                    color: isDark ? const Color(0xFF1E293B) : Colors.white,
                    child: ListTile(
                      dense: true,
                      leading: Icon(
                        ing.status == 'safe'
                            ? Icons.check_circle_outline
                            : Icons.warning_amber_rounded,
                        color: ing.status == 'safe'
                            ? const Color(0xFF16A34A)
                            : ing.status == 'unsafe'
                                ? const Color(0xFFDC2626)
                                : const Color(0xFFD97706),
                      ),
                      title: Text(
                        ing.displayName,
                        style: TextStyle(
                          fontWeight: FontWeight.w600,
                          color: isDark ? Colors.white : const Color(0xFF111827),
                        ),
                      ),
                      subtitle: Text(ing.subtitle),
                      onTap: () => Navigator.of(context).pushNamed(
                        AppRoutes.ingredientDetail,
                        arguments: ing.slug ?? ing.detectedText,
                      ),
                    ),
                  ),

                // Raw Label Text
                const SizedBox(height: 16),
                Text(
                  'Original Label Text',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                    color: isDark ? Colors.white : const Color(0xFF111827),
                  ),
                ),
                const SizedBox(height: 6),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: isDark ? const Color(0xFF1E293B) : Colors.white,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    _detail!.rawOcrText,
                    style: TextStyle(
                      fontSize: 12.5,
                      height: 1.5,
                      color: isDark ? const Color(0xFFCBD5E1) : const Color(0xFF4B5563),
                    ),
                  ),
                ),
              ],

              if (widget.onScanAnother != null) ...[
                const SizedBox(height: 24),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    style: FilledButton.styleFrom(
                      backgroundColor: _teal,
                      padding: const EdgeInsets.symmetric(vertical: 15),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    onPressed: widget.onScanAnother,
                    child: const Text('Scan Another Product'),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
