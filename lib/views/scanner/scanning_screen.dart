import 'dart:async';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../config/app_routes.dart';
import '../../providers/history_provider.dart';
import '../../providers/profile_provider.dart';
import '../../providers/scan_provider.dart';

class ProcessingScreen extends StatefulWidget {
  final String? rawOcrText;
  final String? productName;
  final String ocrEngine;
  final Function(String, {Map<String, dynamic>? data})? go;

  const ProcessingScreen({
    super.key,
    this.rawOcrText,
    this.productName,
    this.ocrEngine = 'manual_entry',
    this.go,
  });

  @override
  State<ProcessingScreen> createState() => _ProcessingScreenState();
}

class _ProcessingScreenState extends State<ProcessingScreen>
    with TickerProviderStateMixin {
  final List<String> steps = const [
    'Reading label',
    'Detecting ingredients',
    'Checking allergens',
    'Preparing result',
  ];

  List<int> completed = [];
  int active = 0;
  String? _errorMessage;

  late AnimationController scanController;
  late Animation<double> scanAnimation;
  late AnimationController pulseController;
  final List<Timer> timers = [];

  @override
  void initState() {
    super.initState();

    scanController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1400),
    )..repeat();
    scanAnimation = Tween<double>(begin: 0, end: 1).animate(scanController);

    pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1400),
    )..repeat();

    if (widget.rawOcrText != null && widget.rawOcrText!.trim().isNotEmpty) {
      _runLiveAnalysis();
    } else {
      _runOcrExtractionFlow();
    }
  }

  void _runOcrExtractionFlow() {
    const delays = [0, 500, 1000, 1400];
    for (int i = 0; i < steps.length; i++) {
      timers.add(
        Timer(Duration(milliseconds: delays[i]), () {
          if (!mounted) return;
          setState(() {
            active = i;
            if (i > 0 && !completed.contains(i - 1)) {
              completed.add(i - 1);
            }
          });
        }),
      );
    }
    timers.add(
      Timer(const Duration(milliseconds: 1700), () {
        if (!mounted) return;
        setState(() => completed = [0, 1, 2, 3]);
      }),
    );
    timers.add(
      Timer(const Duration(milliseconds: 1950), () {
        if (!mounted) return;
        if (widget.go != null) {
          widget.go!('ocr-review');
        } else {
          Navigator.of(context).pushReplacementNamed(AppRoutes.ocrReview);
        }
      }),
    );
  }

  Future<void> _runLiveAnalysis() async {
    setState(() {
      _errorMessage = null;
      completed = [];
      active = 0;
    });

    // Advance progress visually while the real API call executes
    timers.add(Timer(const Duration(milliseconds: 250), () {
      if (mounted) setState(() { completed = [0]; active = 1; });
    }));
    timers.add(Timer(const Duration(milliseconds: 600), () {
      if (mounted) setState(() { completed = [0, 1]; active = 2; });
    }));

    final profileProvider = context.read<ProfileProvider>();
    final scanProvider = context.read<ScanProvider>();
    final historyProvider = context.read<HistoryProvider>();

    final result = await scanProvider.analyzeLabel(
      rawOcrText: widget.rawOcrText!,
      productName: widget.productName,
      profileId: profileProvider.activeProfile?.profileId,
      ocrEngine: widget.ocrEngine,
    );

    if (!mounted) return;

    if (result == null) {
      for (final timer in timers) {
        timer.cancel();
      }
      timers.clear();
      setState(() {
        _errorMessage =
            scanProvider.error ?? 'Could not analyse this food label.';
      });
      return;
    }

    setState(() {
      completed = [0, 1, 2, 3];
      active = 3;
    });

    // Refresh scan history & dashboard stats asynchronously
    unawaited(historyProvider.loadHistory());

    await Future.delayed(const Duration(milliseconds: 300));
    if (!mounted) return;

    if (widget.go != null) {
      widget.go!(
        'result',
        data: {'analysis': result, 'resultType': result.verdict.name},
      );
    } else {
      Navigator.of(context).pushReplacementNamed(
        AppRoutes.result,
        arguments: result,
      );
    }
  }

  @override
  void dispose() {
    for (final timer in timers) {
      timer.cancel();
    }
    scanController.dispose();
    pulseController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: isDark ? const Color(0xFF0F172A) : Colors.white,
      body: SafeArea(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 32),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                _scannerAnimation(isDark),
                const SizedBox(height: 36),
                Text(
                  _errorMessage == null ? 'Analysing Label' : 'Analysis Failed',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: isDark ? Colors.white : const Color(0xFF111827),
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  _errorMessage ??
                      'Matching ingredients against the FoodLence Knowledge Base...',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 14,
                    color: _errorMessage != null
                        ? const Color(0xFFDC2626)
                        : (isDark
                            ? const Color(0xFF94A3B8)
                            : const Color(0xFF6B7280)),
                  ),
                ),
                const SizedBox(height: 32),
                if (_errorMessage != null) ...[
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      OutlinedButton(
                        onPressed: () => Navigator.of(context).maybePop(),
                        child: const Text('Go Back'),
                      ),
                      const SizedBox(width: 12),
                      FilledButton(
                        onPressed: _runLiveAnalysis,
                        style: FilledButton.styleFrom(
                          backgroundColor: const Color(0xFF16A085),
                        ),
                        child: const Text('Retry'),
                      ),
                    ],
                  ),
                ] else ...[
                  Column(
                    children: List.generate(steps.length, (i) {
                      final done = completed.contains(i);
                      final isCurrent = active == i && !done;
                      return Padding(
                        padding: const EdgeInsets.symmetric(vertical: 8),
                        child: Row(
                          children: [
                            Container(
                              width: 28,
                              height: 28,
                              decoration: BoxDecoration(
                                color: done
                                    ? const Color(0xFF16A085)
                                    : isCurrent
                                        ? const Color(0xFF16A085)
                                            .withValues(alpha: 0.15)
                                        : (isDark
                                            ? const Color(0xFF1E293B)
                                            : const Color(0xFFF3F4F6)),
                                shape: BoxShape.circle,
                              ),
                              child: Center(
                                child: done
                                    ? const Icon(
                                        Icons.check,
                                        size: 16,
                                        color: Colors.white,
                                      )
                                    : isCurrent
                                        ? const SizedBox(
                                            width: 14,
                                            height: 14,
                                            child: CircularProgressIndicator(
                                              strokeWidth: 2,
                                              color: Color(0xFF16A085),
                                            ),
                                          )
                                        : Icon(
                                            Icons.circle,
                                            size: 8,
                                            color: isDark
                                                ? const Color(0xFF475569)
                                                : const Color(0xFF9CA3AF),
                                          ),
                              ),
                            ),
                            const SizedBox(width: 14),
                            Text(
                              steps[i],
                              style: TextStyle(
                                fontSize: 15,
                                fontWeight: done || isCurrent
                                    ? FontWeight.w600
                                    : FontWeight.w400,
                                color: done || isCurrent
                                    ? (isDark
                                        ? Colors.white
                                        : const Color(0xFF111827))
                                    : (isDark
                                        ? const Color(0xFF64748B)
                                        : const Color(0xFF9CA3AF)),
                              ),
                            ),
                          ],
                        ),
                      );
                    }),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _scannerAnimation(bool isDark) {
    return SizedBox(
      width: 120,
      height: 120,
      child: Stack(
        alignment: Alignment.center,
        children: [
          AnimatedBuilder(
            animation: pulseController,
            builder: (_, _) {
              final scale = 0.85 + (pulseController.value * 0.25);
              return Transform.scale(
                scale: scale,
                child: Container(
                  width: 112,
                  height: 112,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: const Color(0xFF16A085)
                        .withValues(alpha: 0.14 * (1 - pulseController.value)),
                  ),
                ),
              );
            },
          ),
          Container(
            width: 84,
            height: 84,
            decoration: BoxDecoration(
              color: isDark ? const Color(0xFF1E293B) : const Color(0xFFECFDF5),
              borderRadius: BorderRadius.circular(24),
              border: Border.all(
                color: const Color(0xFF16A085).withValues(alpha: 0.4),
                width: 2,
              ),
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(22),
              child: Stack(
                children: [
                  const Center(
                    child: Icon(
                      Icons.document_scanner_outlined,
                      size: 38,
                      color: Color(0xFF16A085),
                    ),
                  ),
                  AnimatedBuilder(
                    animation: scanAnimation,
                    builder: (_, _) {
                      return Positioned(
                        top: scanAnimation.value * 76,
                        left: 6,
                        right: 6,
                        child: Container(
                          height: 3,
                          decoration: BoxDecoration(
                            color: const Color(0xFF16A085),
                            borderRadius: BorderRadius.circular(2),
                          ),
                        ),
                      );
                    },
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

/// Compatibility alias matching the 65-file architecture naming.
typedef ScanningScreen = ProcessingScreen;
