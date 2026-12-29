import 'package:flutter/material.dart';
import 'package:foodlence/models/scan_model.dart';
import 'package:foodlence/models/scan_result_model.dart';
import 'package:foodlence/views/auth/forgot_password_screen.dart';
import 'package:foodlence/views/auth/login_screen.dart';
import 'package:foodlence/views/auth/register_screen.dart';
import 'package:foodlence/views/disclaimer/disclaimer_screen.dart';
import 'package:foodlence/views/history/history_detail_screen.dart';
import 'package:foodlence/views/history/history_screen.dart';
import 'package:foodlence/views/onboarding/onboarding_screen.dart';
import 'package:foodlence/views/profiles/add_profile_screen.dart';
import 'package:foodlence/views/profiles/allergens_screen.dart';
import 'package:foodlence/views/profiles/profile_screen.dart';
import 'package:foodlence/views/results/scan_result_screen.dart';
import 'package:foodlence/views/scanner/image_preview_screen.dart';
import 'package:foodlence/views/scanner/manual_input_screen.dart';
import 'package:foodlence/views/scanner/scanner_screen.dart';
import 'package:foodlence/views/scanner/scanning_screen.dart';
import 'package:foodlence/views/search/ingredient_detail_screen.dart';
import 'package:foodlence/views/search/ingredient_search_screen.dart';
import 'package:foodlence/views/settings/settings_screen.dart';
import 'package:foodlence/views/splash/splash_screen.dart';
import 'package:foodlence/widgets/navigation/bottom_navigation_bar.dart';

/// Centralized route names and route generation for FoodLence.
class AppRoutes {
  AppRoutes._();

  static const String splash = '/';
  static const String onboarding = '/onboarding';
  static const String disclaimer = '/disclaimer';
  static const String login = '/login';
  static const String register = '/register';
  static const String forgotPassword = '/forgot-password';
  static const String home = '/home';
  static const String dashboard = '/dashboard';
  static const String profiles = '/profiles';
  static const String profile = '/profile';
  static const String addProfile = '/add-profile';
  static const String allergens = '/allergens';
  static const String search = '/search';
  static const String scanner = '/scanner';
  static const String manualInput = '/manual-input';
  static const String scanning = '/scanning';
  static const String processing = '/processing';
  static const String ocrReview = '/ocr-review';
  static const String imagePreview = '/image-preview';
  static const String result = '/result';
  static const String scanResult = '/scan-result';
  static const String ingredientDetail = '/ingredient-detail';
  static const String settings = '/settings';
  static const String backendStatus = '/backend-status';
  static const String history = '/history';
  static const String historyDetail = '/history-detail';

  static Route<dynamic> onGenerateRoute(RouteSettings routeSettings) {
    switch (routeSettings.name) {
      case splash:
        return MaterialPageRoute(
          settings: routeSettings,
          builder: (context) => const SplashScreen(),
        );
      case onboarding:
        return MaterialPageRoute(
          settings: routeSettings,
          builder: (context) => OnboardingScreen(
            onFinish: () =>
                Navigator.of(context).pushReplacementNamed(disclaimer),
            onSkip: () =>
                Navigator.of(context).pushReplacementNamed(disclaimer),
            onLogin: () => Navigator.of(context).pushReplacementNamed(login),
          ),
        );
      case disclaimer:
        return MaterialPageRoute(
          settings: routeSettings,
          builder: (context) => DisclaimerScreen(
            onAccept: () => Navigator.of(context).pushReplacementNamed(login),
          ),
        );
      case home:
      case dashboard:
        return MaterialPageRoute(
          settings: routeSettings,
          builder: (_) => const MainNavigationScreen(),
        );
      case scanner:
        return MaterialPageRoute(
          settings: routeSettings,
          builder: (_) => const ScannerScreen(),
        );
      case manualInput:
        return MaterialPageRoute(
          settings: routeSettings,
          builder: (context) => ManualInputScreen(
            onBack: () => Navigator.of(context).maybePop(),
            onAnalyse: (rawText) => Navigator.of(context).pushReplacementNamed(
              processing,
              arguments: {
                'rawOcrText': rawText,
                'ocrEngine': 'manual_entry',
                'productName': 'Manual Ingredient Check',
              },
            ),
          ),
        );
      case processing:
      case scanning:
        final args = routeSettings.arguments is Map<String, dynamic>
            ? routeSettings.arguments as Map<String, dynamic>
            : null;
        return MaterialPageRoute(
          settings: routeSettings,
          builder: (context) => ProcessingScreen(
            rawOcrText: args?['rawOcrText'] as String?,
            productName: args?['productName'] as String?,
            ocrEngine: (args?['ocrEngine'] as String?) ?? 'manual_entry',
            go: (target, {data}) {
              if (target == 'ocr-review') {
                Navigator.of(context).pushReplacementNamed(
                  ocrReview,
                  arguments: data,
                );
              } else if (target == 'result') {
                Navigator.of(context).pushReplacementNamed(
                  result,
                  arguments: data?['analysis'] ?? data?['resultType'] ?? 'caution',
                );
              } else if (target == 'home') {
                Navigator.of(context).pushReplacementNamed(home);
              }
            },
          ),
        );
      case ocrReview:
      case imagePreview:
        final args = routeSettings.arguments is Map<String, dynamic>
            ? routeSettings.arguments as Map<String, dynamic>
            : null;
        return MaterialPageRoute(
          settings: routeSettings,
          builder: (context) => OCRReviewScreen(
            initialText: args?['rawOcrText'] as String?,
            imagePath: args?['imagePath'] as String?,
            ocrEngine: (args?['ocrEngine'] as String?) ?? 'mlkit_ondevice',
            go: (target, data) {
              if (target == 'scanner') {
                Navigator.of(context).pushReplacementNamed(home);
              } else if (target == 'processing') {
                Navigator.of(context).pushReplacementNamed(
                  processing,
                  arguments: data,
                );
              } else if (target == 'result') {
                Navigator.of(context).pushReplacementNamed(
                  result,
                  arguments: data?['analysis'] ?? data?['resultType'] ?? 'caution',
                );
              } else {
                Navigator.of(context).maybePop();
              }
            },
          ),
        );
      case result:
      case scanResult:
        AnalysisResultModel? analysis;
        String resType = 'caution';
        if (routeSettings.arguments is AnalysisResultModel) {
          analysis = routeSettings.arguments as AnalysisResultModel;
          resType = analysis.verdict.name;
        } else if (routeSettings.arguments is String) {
          resType = routeSettings.arguments as String;
        } else if (routeSettings.arguments is Map) {
          final map = routeSettings.arguments as Map;
          if (map['analysis'] is AnalysisResultModel) {
            analysis = map['analysis'] as AnalysisResultModel;
            resType = analysis.verdict.name;
          } else if (map['resultType'] is String) {
            resType = map['resultType'] as String;
          }
        }
        return MaterialPageRoute(
          settings: routeSettings,
          builder: (context) => ResultScreen(
            resultType: resType,
            analysis: analysis,
            onHome: () => Navigator.of(context).pushNamedAndRemoveUntil(
              home,
              (route) => false,
            ),
            onScanner: () => Navigator.of(context).pushReplacementNamed(home),
            onHistory: () => Navigator.of(context).pushNamed(history),
            onIngredientDetail: (nameOrSlug) => Navigator.of(context).pushNamed(
              ingredientDetail,
              arguments: nameOrSlug,
            ),
          ),
        );
      case ingredientDetail:
        final ingredientIdentifier = routeSettings.arguments is String
            ? routeSettings.arguments as String
            : 'casein';
        return MaterialPageRoute(
          settings: routeSettings,
          builder: (context) => IngredientDetailScreen(
            ingredientName: ingredientIdentifier,
          ),
        );
      case login:
        return MaterialPageRoute(
          settings: routeSettings,
          builder: (context) => LoginScreen(
            onSignIn: () => Navigator.of(context).pushNamedAndRemoveUntil(
              home,
              (route) => false,
            ),
            onCreateAccount: () => Navigator.of(context).pushNamed(register),
            onForgotPassword: () =>
                Navigator.of(context).pushNamed(forgotPassword),
            onGoogleSignIn: () {},
          ),
        );
      case forgotPassword:
        return MaterialPageRoute(
          settings: routeSettings,
          builder: (context) => ForgotPasswordScreen(
            onBackToLogin: () => Navigator.of(context).pop(),
          ),
        );
      case register:
        return MaterialPageRoute(
          settings: routeSettings,
          builder: (context) => RegisterScreen(
            onGoToLogin: () => Navigator.of(context).pop(),
            onCreateAccount: () => Navigator.of(context).pushNamedAndRemoveUntil(
              home,
              (route) => false,
            ),
          ),
        );
      case profiles:
      case profile:
        return MaterialPageRoute(
          settings: routeSettings,
          builder: (_) => const ProfilesScreen(),
        );
      case addProfile:
        return MaterialPageRoute(
          settings: routeSettings,
          builder: (_) => const AddProfileScreen(),
        );
      case allergens:
        return MaterialPageRoute(
          settings: routeSettings,
          builder: (_) => const AllergensScreen(),
        );
      case search:
        return MaterialPageRoute(
          settings: routeSettings,
          builder: (_) => const IngredientSearchScreen(),
        );
      case settings:
      case backendStatus:
        return MaterialPageRoute(
          settings: routeSettings,
          builder: (_) => const SettingsScreen(),
        );
      case history:
        return MaterialPageRoute(
          settings: routeSettings,
          builder: (context) => HistoryListScreen(
            onItemTap: (item) =>
                Navigator.of(context).pushNamed(historyDetail, arguments: item),
            onStartScanning: () =>
                Navigator.of(context).pushReplacementNamed(home),
          ),
        );
      case historyDetail:
        final item = routeSettings.arguments is ScanItem
            ? routeSettings.arguments! as ScanItem
            : const ScanItem(
                name: 'Scanned Product',
                date: 'Recently',
                verdict: Verdict.caution,
              );
        return MaterialPageRoute(
          settings: routeSettings,
          builder: (context) => HistoryDetailScreen(
            item: item,
            onScanAnother: () =>
                Navigator.of(context).pushReplacementNamed(home),
          ),
        );
      default:
        return MaterialPageRoute(
          settings: routeSettings,
          builder: (_) => const MainNavigationScreen(),
        );
    }
  }
}
