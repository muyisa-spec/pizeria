import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'app.dart';
import 'core/database/app_database.dart';
import 'features/app_state.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final state = AppState(AppDatabase());
  await state.initialize();
  runApp(ChangeNotifierProvider.value(
      value: state, child: const PizzaManagerApp()));
}
