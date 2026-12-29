import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:foodlence/config/app_routes.dart';

/// Screen allowing users to manually type or paste an ingredient list for analysis.
class ManualInputScreen extends StatefulWidget {
  final Function(String, {Map<String, dynamic>? data})? go;
  final VoidCallback? onBack;
  final ValueChanged<String>? onAnalyse;

  const ManualInputScreen({
    super.key,
    this.go,
    this.onBack,
    this.onAnalyse,
  });

  @override
  State<ManualInputScreen> createState() => _ManualInputScreenState();
}

class _ManualInputScreenState extends State<ManualInputScreen> {
  final TextEditingController _controller = TextEditingController();

  bool get hasText => _controller.text.trim().isNotEmpty;

  @override
  void initState() {
    super.initState();
    _controller.addListener(() {
      if (mounted) {
        setState(() {});
      }
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _handleBack() {
    if (widget.onBack != null) {
      widget.onBack!();
    } else if (widget.go != null) {
      widget.go!('home', data: {'navTab': 'home'});
    } else {
      Navigator.of(context).maybePop();
    }
  }

  void _handleAnalyse() {
    final ingredients = _controller.text.trim();
    if (ingredients.isEmpty) return;

    FocusScope.of(context).unfocus();

    if (widget.onAnalyse != null) {
      widget.onAnalyse!(ingredients);
    } else if (widget.go != null) {
      widget.go!('processing', data: {
        'rawOcrText': ingredients,
        'ocrEngine': 'manual_entry',
        'productName': 'Manual Ingredient Check',
      });
    } else {
      Navigator.of(context).pushReplacementNamed(
        AppRoutes.processing,
        arguments: {
          'rawOcrText': ingredients,
          'ocrEngine': 'manual_entry',
          'productName': 'Manual Ingredient Check',
        },
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    const primaryColor = Color(0xFF16A085);
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      backgroundColor:
          isDark ? const Color(0xFF0F172A) : const Color(0xFFF8FAFC),
      body: SafeArea(
        child: Column(
          children: [
            // Header
            Container(
              width: double.infinity,
              color: isDark ? const Color(0xFF1E293B) : Colors.white,
              padding: const EdgeInsets.fromLTRB(24, 12, 24, 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Back Button
                  InkWell(
                    onTap: _handleBack,
                    borderRadius: BorderRadius.circular(8),
                    child: const Padding(
                      padding: EdgeInsets.only(bottom: 16),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.arrow_back,
                            size: 20,
                            color: primaryColor,
                          ),
                          SizedBox(width: 8),
                          Text(
                            'Back',
                            style: TextStyle(
                              color: primaryColor,
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),

                  // Title
                  Text(
                    'Manual Input',
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                      color: isDark ? Colors.white : const Color(0xFF111827),
                    ),
                  ),

                  const SizedBox(height: 4),

                  Text(
                    'Paste or type an ingredient list to analyse.',
                    style: TextStyle(
                      color: isDark
                          ? const Color(0xFF94A3B8)
                          : const Color(0xFF6B7280),
                      fontSize: 13,
                    ),
                  ),
                ],
              ),
            ),

            // Main Content
            Expanded(
              child: LayoutBuilder(
                builder: (context, constraints) {
                  return SingleChildScrollView(
                    keyboardDismissBehavior:
                        ScrollViewKeyboardDismissBehavior.onDrag,
                    child: SizedBox(
                      height: math.max(constraints.maxHeight, 440.0),
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          children: [
                            // Ingredient Input Box
                            Expanded(
                              child: Container(
                                width: double.infinity,
                                decoration: BoxDecoration(
                                  color: isDark
                                      ? const Color(0xFF1E293B)
                                      : Colors.white,
                                  borderRadius: BorderRadius.circular(16),
                                  border: Border.all(
                                    color: isDark
                                        ? const Color(0xFF334155)
                                        : const Color(0xFFE5E7EB),
                                  ),
                                ),
                                clipBehavior: Clip.antiAlias,
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    // Input Header
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 16,
                                        vertical: 12,
                                      ),
                                      decoration: BoxDecoration(
                                        border: Border(
                                          bottom: BorderSide(
                                            color: isDark
                                                ? const Color(0xFF334155)
                                                : const Color(0xFFF3F4F6),
                                          ),
                                        ),
                                      ),
                                      child: Row(
                                        mainAxisAlignment:
                                            MainAxisAlignment.spaceBetween,
                                        children: [
                                          Text(
                                            'Ingredient List',
                                            style: TextStyle(
                                              fontSize: 13,
                                              fontWeight: FontWeight.w600,
                                              color: isDark
                                                  ? const Color(0xFFE2E8F0)
                                                  : const Color(0xFF374151),
                                            ),
                                          ),
                                          if (hasText)
                                            GestureDetector(
                                              onTap: () {
                                                _controller.clear();
                                              },
                                              child: const Text(
                                                'Clear',
                                                style: TextStyle(
                                                  color: Color(0xFF9CA3AF),
                                                  fontSize: 12,
                                                  fontWeight: FontWeight.w600,
                                                ),
                                              ),
                                            ),
                                        ],
                                      ),
                                    ),

                                    // Text Area
                                    Expanded(
                                      child: TextField(
                                        controller: _controller,
                                        maxLines: null,
                                        expands: true,
                                        textAlignVertical:
                                            TextAlignVertical.top,
                                        keyboardType: TextInputType.multiline,
                                        style: TextStyle(
                                          fontSize: 14,
                                          color: isDark
                                              ? Colors.white
                                              : const Color(0xFF111827),
                                          height: 1.6,
                                        ),
                                        decoration: InputDecoration(
                                          hintText:
                                              'Paste the ingredient list here...\n\n'
                                              'Example:\n'
                                              'Ingredients: Wheat flour, Sugar, '
                                              'Cocoa powder, Milk powder, Salt, '
                                              'Natural flavours...',
                                          hintStyle: TextStyle(
                                            color: isDark
                                                ? const Color(0xFF64748B)
                                                : const Color(0xFF9CA3AF),
                                            fontSize: 14,
                                            height: 1.6,
                                          ),
                                          contentPadding:
                                              const EdgeInsets.all(16),
                                          filled: false,
                                          border: InputBorder.none,
                                          enabledBorder: InputBorder.none,
                                          focusedBorder: InputBorder.none,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),

                            const SizedBox(height: 16),

                            // Tips Card
                            Container(
                              width: double.infinity,
                              padding: const EdgeInsets.all(16),
                              decoration: BoxDecoration(
                                color: isDark
                                    ? const Color(0xFF1E3A8A)
                                        .withValues(alpha: 0.25)
                                    : const Color(0xFFEFF6FF),
                                borderRadius: BorderRadius.circular(16),
                                border: Border.all(
                                  color: isDark
                                      ? const Color(0xFF2563EB)
                                          .withValues(alpha: 0.4)
                                      : const Color(0xFFBFDBFE),
                                ),
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    '💡 Tips for better results',
                                    style: TextStyle(
                                      color: isDark
                                          ? const Color(0xFF93C5FD)
                                          : const Color(0xFF1D4ED8),
                                      fontSize: 12,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                  const SizedBox(height: 8),
                                  Text(
                                    '• Copy the full ingredient list including '
                                    '"Ingredients:" prefix\n'
                                    '• Separate ingredients with commas or '
                                    'line breaks\n'
                                    '• Include E-numbers if visible (e.g., E211)',
                                    style: TextStyle(
                                      color: isDark
                                          ? const Color(0xFF93C5FD)
                                          : const Color(0xFF1D4ED8),
                                      fontSize: 12,
                                      height: 1.7,
                                    ),
                                  ),
                                ],
                              ),
                            ),

                            const SizedBox(height: 16),

                            // Analyse Button
                            SizedBox(
                              width: double.infinity,
                              height: 56,
                              child: ElevatedButton(
                                onPressed: hasText ? _handleAnalyse : null,
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: primaryColor,
                                  disabledBackgroundColor: isDark
                                      ? const Color(0xFF334155)
                                      : const Color(0xFFE5E7EB),
                                  disabledForegroundColor: isDark
                                      ? const Color(0xFF64748B)
                                      : const Color(0xFF9CA3AF),
                                  foregroundColor: Colors.white,
                                  elevation: hasText ? 4 : 0,
                                  shadowColor:
                                      primaryColor.withValues(alpha: 0.3),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(16),
                                  ),
                                ),
                                child: const Text(
                                  'Analyse Ingredients',
                                  style: TextStyle(
                                    fontSize: 15,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}
