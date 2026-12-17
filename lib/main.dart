import 'package:flutter/material.dart';
import 'package:foodlence/app.dart';
import 'package:foodlence/config/app_theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await AppTheme.loadSavedThemeMode();
  runApp(const FoodLenceApp());
}
