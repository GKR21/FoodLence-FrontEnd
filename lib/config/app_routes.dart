import 'package:flutter/material.dart';
import 'package:foodlence/models/scan_model.dart';
import 'package:foodlence/views/auth/login_screen.dart';
import 'package:foodlence/views/auth/register_screen.dart';
import 'package:foodlence/views/disclaimer/disclaimer_screen.dart';
import 'package:foodlence/views/history/history_detail_screen.dart';
import 'package:foodlence/views/history/history_screen.dart';
import 'package:foodlence/views/onboarding/onboarding_screen.dart';
import 'package:foodlence/views/profiles/allergens_screen.dart';
import 'package:foodlence/views/profiles/profile_screen.dart';
import 'package:foodlence/views/results/scan_result_screen.dart';
import 'package:foodlence/views/search/ingredient_search_screen.dart';
import 'package:foodlence/views/scanner/image_preview_screen.dart';
import 'package:foodlence/views/scanner/manual_input_screen.dart';
import 'package:foodlence/views/scanner/scanner_screen.dart';
import 'package:foodlence/views/scanner/scanning_screen.dart';
import 'package:foodlence/views/search/ingredient_detail_screen.dart';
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
  static const String home = '/home';
  static const String dashboard = '/dashboard';
  static const String profiles = '/profiles';
  static const String profile = '/profile';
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
            onSkip: () => Navigator.of(context).pushReplacementNamed(login),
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
            onAnalyse: (_) =>
                Navigator.of(context).pushReplacementNamed(processing),
          ),
        );
      case processing:
      case scanning:
        return MaterialPageRoute(
          settings: routeSettings,
          builder: (context) => ProcessingScreen(
            go: (target, {data}) {
              if (target == 'ocr-review') {
                Navigator.of(context).pushReplacementNamed(ocrReview);
              } else if (target == 'result') {
                Navigator.of(context).pushReplacementNamed(
                  result,
                  arguments: data?['resultType'] ?? 'unsafe',
                );
              } else if (target == 'home') {
                Navigator.of(context).pushReplacementNamed(home);
              }
            },
          ),
        );
      case ocrReview:
      case imagePreview:
        return MaterialPageRoute(
          settings: routeSettings,
          builder: (context) => OCRReviewScreen(
            go: (target, data) {
              if (target == "scanner") {
                Navigator.of(context).pushReplacementNamed(home);
              } else if (target == "result") {
                Navigator.of(context).pushReplacementNamed(
                  result,
                  arguments: data?["resultType"] ?? "unsafe",
                );
              } else {
                Navigator.of(context).maybePop();
              }
            },
          ),
        );
      case result:
      case scanResult:
        final resType = routeSettings.arguments is String
            ? routeSettings.arguments as String
            : (routeSettings.arguments is Map &&
                    (routeSettings.arguments as Map).containsKey('resultType')
                ? (routeSettings.arguments as Map)['resultType'] as String
                : 'unsafe');
        return MaterialPageRoute(
          settings: routeSettings,
          builder: (context) => ResultScreen(
            resultType: resType,
            onHome: () => Navigator.of(context).pushNamedAndRemoveUntil(
              home,
              (route) => false,
            ),
            onScanner: () => Navigator.of(context).pushReplacementNamed(home),
            onHistory: () => Navigator.of(context).pushNamed(history),
            onIngredientDetail: (name) => Navigator.of(context).pushNamed(
              ingredientDetail,
              arguments: name,
            ),
          ),
        );
      case ingredientDetail:
        final ingredientName = routeSettings.arguments is String
            ? routeSettings.arguments as String
            : 'Casein';
        return MaterialPageRoute(
          settings: routeSettings,
          builder: (context) => IngredientDetailScreen(
            ingredientName: ingredientName,
          ),
        );
      case login:
        return MaterialPageRoute(
          settings: routeSettings,
          builder: (context) => LoginScreen(
            onSignIn: () => Navigator.of(context).pushReplacementNamed(home),
            onCreateAccount: () => Navigator.of(context).pushNamed(register),
            onGoogleSignIn: () =>
                Navigator.of(context).pushReplacementNamed(home),
          ),
        );
      case register:
        return MaterialPageRoute(
          settings: routeSettings,
          builder: (context) => RegisterScreen(
            onGoToLogin: () => Navigator.of(context).pop(),
            onCreateAccount: () =>
                Navigator.of(context).pushReplacementNamed(home),
          ),
        );
      case profiles:
      case profile:
        return MaterialPageRoute(
          settings: routeSettings,
          builder: (_) => const ProfilesScreen(),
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
            : kHistory.first;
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
