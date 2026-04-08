import 'package:flutter/material.dart';

import 'core/theme.dart';
import 'ui/app_shell.dart';

void main() {
  runApp(const CieloObsApp());
}

class CieloObsApp extends StatelessWidget {
  const CieloObsApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'CieloObs',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.dark,
      home: const AppShell(),
    );
  }
}
