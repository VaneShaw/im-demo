import 'package:flutter/material.dart';

import 'app/app.dart';
import 'app/dependencies/app_dependencies.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final dependencies = await AppDependencies.bootstrap();
  runApp(App(dependencies: dependencies));
}
