import 'package:flutter/material.dart';
import 'package:foodlence/config/app_constants.dart';
import 'package:foodlence/config/app_routes.dart';
import 'package:foodlence/config/app_theme.dart';
import 'package:foodlence/providers/auth_provider.dart';
import 'package:foodlence/providers/history_provider.dart';
import 'package:foodlence/providers/profile_provider.dart';
import 'package:foodlence/providers/scan_provider.dart';
import 'package:foodlence/widgets/app_toast.dart';
import 'package:provider/provider.dart';

/// Root application widget configuring providers, theme, and routing.
class FoodLenceApp extends StatelessWidget {
  const FoodLenceApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => AuthProvider()),
        ChangeNotifierProvider(create: (_) => ProfileProvider()),
        ChangeNotifierProvider(create: (_) => ScanProvider()),
        ChangeNotifierProvider(create: (_) => HistoryProvider()),
      ],
      child: ValueListenableBuilder<ThemeMode>(
        valueListenable: AppTheme.themeModeNotifier,
        builder: (context, themeMode, child) {
          return MaterialApp(
            navigatorKey: AppToast.navigatorKey,
            title: AppConstants.appName,
            debugShowCheckedModeBanner: false,
            theme: AppTheme.lightTheme,
            darkTheme: AppTheme.darkTheme,
            themeMode: themeMode,
            initialRoute: AppRoutes.splash,
            onGenerateRoute: AppRoutes.onGenerateRoute,
          );
        },
      ),
    );
  }
}
