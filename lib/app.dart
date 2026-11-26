import 'package:flutter/material.dart';
import 'core/theme/app_theme.dart';
import 'features/shell_page.dart';

class PizzaManagerApp extends StatelessWidget {
  const PizzaManagerApp({super.key});
  @override
  Widget build(BuildContext context) => MaterialApp(
        title: 'Pizza Manager',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.light,
        home: const ShellPage(),
      );
}
