import 'package:flutter/material.dart';

import 'app/app_controller.dart';
import 'app/theme.dart';
import 'ui/shell.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final controller = AppController();
  await controller.load();
  runApp(XenonApp(controller: controller));
}

class XenonApp extends StatelessWidget {
  final AppController controller;
  const XenonApp({super.key, required this.controller});

  @override
  Widget build(BuildContext context) {
    return AppScope(
      controller: controller,
      child: ListenableBuilder(
        listenable: controller,
        builder: (context, _) => MaterialApp(
          title: 'Xenon Unit Converter',
          debugShowCheckedModeBanner: false,
          theme: buildTheme(Brightness.light),
          darkTheme: buildTheme(Brightness.dark),
          themeMode: controller.settings.themeMode,
          home: const AppShell(),
        ),
      ),
    );
  }
}
