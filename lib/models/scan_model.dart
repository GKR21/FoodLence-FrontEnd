import 'package:flutter/material.dart';
import 'package:foodlence/config/app_colors.dart';

/// Safety verdict classification for a scanned product.
enum Verdict { safe, caution, unsafe }

Verdict verdictFromString(String? value) {
  switch ((value ?? '').toLowerCase()) {
    case 'safe':
      return Verdict.safe;
    case 'unsafe':
      return Verdict.unsafe;
    default:
      return Verdict.caution;
  }
}

/// Visual styling helpers for [Verdict].
extension VerdictStyle on Verdict {
  String get label => switch (this) {
        Verdict.safe => 'Safe',
        Verdict.caution => 'Caution',
        Verdict.unsafe => 'Unsafe',
      };

  Color get color => switch (this) {
        Verdict.safe => AppColors.safeText,
        Verdict.caution => AppColors.cautionText,
        Verdict.unsafe => AppColors.unsafeText,
      };

  Color get bg => switch (this) {
        Verdict.safe => AppColors.safeBg,
        Verdict.caution => AppColors.cautionBg,
        Verdict.unsafe => AppColors.unsafeBg,
      };

  Color get dot => switch (this) {
        Verdict.safe => AppColors.safeDot,
        Verdict.caution => AppColors.cautionDot,
        Verdict.unsafe => AppColors.unsafeDot,
      };

  String get icon => switch (this) {
        Verdict.safe => '✓',
        Verdict.caution => '⚠',
        Verdict.unsafe => '✕',
      };
}

/// Data model representing a scanned food product in scan history.
class ScanItem {
  final String scanId;
  final String? profileId;
  final String? profileName;
  final String name;
  final String date;
  final Verdict verdict;
  final String img;
  final String rawOcrPreview;
  final int ingredientCount;
  final int flaggedCount;
  final int unmatchedCount;
  final bool isLowConfidence;
  final DateTime? scannedAt;

  const ScanItem({
    this.scanId = '',
    this.profileId,
    this.profileName,
    required this.name,
    required this.date,
    required this.verdict,
    this.img = '',
    this.rawOcrPreview = '',
    this.ingredientCount = 0,
    this.flaggedCount = 0,
    this.unmatchedCount = 0,
    this.isLowConfidence = false,
    this.scannedAt,
  });

  factory ScanItem.fromJson(Map<String, dynamic> json) {
    final parsedDate = json['scanned_at'] != null
        ? DateTime.tryParse(json['scanned_at'].toString())?.toLocal()
        : null;
    return ScanItem(
      scanId: (json['scan_id'] ?? '').toString(),
      profileId: json['profile_id']?.toString(),
      profileName: json['profile_name'] as String?,
      name: (json['product_name'] as String?)?.trim().isNotEmpty == true
          ? (json['product_name'] as String).trim()
          : 'Scanned Food Label',
      date: _formatRelativeDate(parsedDate),
      verdict: verdictFromString(json['safety_result'] as String?),
      rawOcrPreview: (json['raw_ocr_text_preview'] ?? '').toString(),
      ingredientCount: (json['ingredient_count'] as num?)?.toInt() ?? 0,
      flaggedCount: (json['flagged_count'] as num?)?.toInt() ?? 0,
      unmatchedCount: (json['unmatched_count'] as num?)?.toInt() ?? 0,
      isLowConfidence: json['is_low_confidence'] as bool? ?? false,
      scannedAt: parsedDate,
    );
  }

  static String _formatRelativeDate(DateTime? dt) {
    if (dt == null) return 'Recently';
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
}

/// Empty default list retained only for fallback route safety (live data comes from HistoryProvider).
const List<ScanItem> kHistory = [];
