import 'package:flutter/material.dart';
import 'package:foodlence/config/app_colors.dart';
import 'package:foodlence/models/scan_model.dart';
import 'package:foodlence/providers/history_provider.dart';
import 'package:foodlence/widgets/app_toast.dart';
import 'package:provider/provider.dart';

enum HistoryFilter { all, safe, caution, unsafe }

class HistoryListScreen extends StatefulWidget {
  final ValueChanged<ScanItem> onItemTap;
  final VoidCallback onStartScanning;
  final Widget? bottomNavigationBar;

  const HistoryListScreen({
    super.key,
    required this.onItemTap,
    required this.onStartScanning,
    this.bottomNavigationBar,
  });

  @override
  State<HistoryListScreen> createState() => _HistoryListScreenState();
}

class _HistoryListScreenState extends State<HistoryListScreen> {
  static const _teal = AppColors.teal;

  HistoryFilter _filter = HistoryFilter.all;
  String _search = '';

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        context.read<HistoryProvider>().loadHistory();
      }
    });
  }

  List<ScanItem> _filtered(List<ScanItem> source) {
    return source.where((item) {
      if (_filter != HistoryFilter.all && item.verdict.name != _filter.name) {
        return false;
      }
      if (_search.isNotEmpty) {
        final q = _search.toLowerCase();
        if (!item.name.toLowerCase().contains(q) &&
            !item.rawOcrPreview.toLowerCase().contains(q)) {
          return false;
        }
      }
      return true;
    }).toList();
  }

  Future<void> _refresh() async {
    await context.read<HistoryProvider>().loadHistory(
      verdict: _filter == HistoryFilter.all ? null : _filter.name,
      search: _search.trim().isEmpty ? null : _search.trim(),
    );
  }

  Future<void> _confirmDelete(ScanItem item) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete Scan'),
        content: Text('Delete "${item.name}" from your scan history?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: const Color(0xFFDC2626)),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirmed == true && mounted) {
      final history = context.read<HistoryProvider>();
      final ok = await history.deleteScan(item.scanId);
      if (!mounted) return;
      if (ok) {
        AppToast.success('Deleted "${item.name}" from scan history.');
      } else {
        AppToast.error(
          history.error ?? 'Failed to delete "${item.name}".',
          context: context,
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final history = context.watch<HistoryProvider>();
    final items = _filtered(history.items);

    return Scaffold(
      backgroundColor: isDark ? const Color(0xFF0F172A) : AppColors.surfaceSlate,
      bottomNavigationBar: widget.bottomNavigationBar,
      body: SafeArea(
        child: Column(
          children: [
            _buildHeader(isDark, history.total),
            if (history.error != null)
              Container(
                width: double.infinity,
                margin: const EdgeInsets.fromLTRB(16, 12, 16, 0),
                padding: const EdgeInsets.all(12),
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
                  history.error!,
                  style: TextStyle(
                    color: isDark
                        ? const Color(0xFFFCA5A5)
                        : const Color(0xFFB91C1C),
                    fontSize: 13,
                  ),
                ),
              ),
            Expanded(
              child: RefreshIndicator(
                color: _teal,
                onRefresh: _refresh,
                child: history.isLoading && history.items.isEmpty
                    ? const Center(child: CircularProgressIndicator(color: _teal))
                    : items.isEmpty
                        ? _buildEmptyState(isDark)
                        : ListView.separated(
                            padding: const EdgeInsets.all(16),
                            itemCount: items.length,
                            separatorBuilder: (_, _) => const SizedBox(height: 12),
                            itemBuilder: (_, i) => _HistoryTile(
                              item: items[i],
                              onTap: () => widget.onItemTap(items[i]),
                              onDelete: () => _confirmDelete(items[i]),
                              isDark: isDark,
                            ),
                          ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader(bool isDark, int total) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(24, 12, 24, 16),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1E293B) : Colors.white,
        boxShadow: const [
          BoxShadow(
            color: Color(0x0D000000),
            blurRadius: 3,
            offset: Offset(0, 1),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Scan History',
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                  color: isDark ? Colors.white : const Color(0xFF111827),
                ),
              ),
              Text(
                '$total saved',
                style: TextStyle(
                  fontSize: 13,
                  color: isDark
                      ? const Color(0xFF94A3B8)
                      : const Color(0xFF6B7280),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          TextField(
            onChanged: (v) => setState(() => _search = v),
            onSubmitted: (_) => _refresh(),
            textInputAction: TextInputAction.search,
            decoration: InputDecoration(
              hintText: 'Search products or ingredients...',
              prefixIcon: const Icon(Icons.search_rounded, size: 20),
              isDense: true,
              filled: true,
              fillColor:
                  isDark ? const Color(0xFF0F172A) : const Color(0xFFF3F4F6),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide.none,
              ),
            ),
          ),
          const SizedBox(height: 12),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: HistoryFilter.values.map((f) {
                final selected = _filter == f;
                final label = f.name[0].toUpperCase() + f.name.substring(1);
                return Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: ChoiceChip(
                    label: Text(label),
                    selected: selected,
                    selectedColor: _teal,
                    labelStyle: TextStyle(
                      color: selected
                          ? Colors.white
                          : (isDark ? Colors.white70 : const Color(0xFF374151)),
                      fontWeight: FontWeight.w600,
                      fontSize: 12.5,
                    ),
                    onSelected: (_) {
                      setState(() => _filter = f);
                      _refresh();
                    },
                  ),
                );
              }).toList(),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyState(bool isDark) {
    return ListView(
      padding: const EdgeInsets.all(32),
      children: [
        const SizedBox(height: 60),
        Icon(
          Icons.history_rounded,
          size: 56,
          color: isDark ? const Color(0xFF475569) : const Color(0xFF9CA3AF),
        ),
        const SizedBox(height: 16),
        Text(
          'No matching scans',
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.bold,
            color: isDark ? Colors.white : const Color(0xFF111827),
          ),
        ),
        const SizedBox(height: 8),
        Text(
          'Your saved label analyses will appear here so you can review or re-check them for other family profiles anytime.',
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 13.5,
            color: isDark ? const Color(0xFF94A3B8) : const Color(0xFF6B7280),
          ),
        ),
        const SizedBox(height: 20),
        Center(
          child: FilledButton(
            style: FilledButton.styleFrom(backgroundColor: _teal),
            onPressed: widget.onStartScanning,
            child: const Text('Start Scanning'),
          ),
        ),
      ],
    );
  }
}

class _HistoryTile extends StatelessWidget {
  final ScanItem item;
  final VoidCallback onTap;
  final VoidCallback onDelete;
  final bool isDark;

  const _HistoryTile({
    required this.item,
    required this.onTap,
    required this.onDelete,
    required this.isDark,
  });

  @override
  Widget build(BuildContext context) {
    final v = item.verdict;
    return InkWell(
      onTap: onTap,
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
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                color: v.bg,
                borderRadius: BorderRadius.circular(14),
              ),
              alignment: Alignment.center,
              child: Text(
                v.icon,
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: v.color,
                ),
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    item.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: isDark ? Colors.white : const Color(0xFF111827),
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    '${item.date}${item.profileName != null ? ' · ${item.profileName}' : ''}',
                    style: TextStyle(
                      fontSize: 12,
                      color: isDark
                          ? const Color(0xFF94A3B8)
                          : const Color(0xFF6B7280),
                    ),
                  ),
                  if (item.rawOcrPreview.isNotEmpty) ...[
                    const SizedBox(height: 4),
                    Text(
                      item.rawOcrPreview,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 12,
                        color: isDark
                            ? const Color(0xFF64748B)
                            : const Color(0xFF9CA3AF),
                      ),
                    ),
                  ],
                ],
              ),
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: v.bg,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    v.label,
                    style: TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.bold,
                      color: v.color,
                    ),
                  ),
                ),
                const SizedBox(height: 6),
                InkWell(
                  onTap: onDelete,
                  child: const Icon(
                    Icons.delete_outline,
                    size: 18,
                    color: Color(0xFF9CA3AF),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// Compatibility alias matching the 65-file architecture naming.
typedef HistoryScreen = HistoryListScreen;
