import 'package:flutter/material.dart';
import 'bootstrap/pesenhub_runtime.dart';
import 'theme/app_theme.dart';

void main() {
  runApp(const KivoApp());
}

/// Backward-compatible alias during incremental Kivo migration.
typedef PesenHubApp = KivoApp;

/// KivoApp is the root Flutter application widget for Kivo.KasirPos.
class KivoApp extends StatelessWidget {
  const KivoApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Kivo.KasirPos',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      home: const PesenHubRuntime(),
    );
  }
}
