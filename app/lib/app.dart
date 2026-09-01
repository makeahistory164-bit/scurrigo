import 'package:flutter/material.dart';

import 'features/onboarding/onboarding_screen.dart';
import 'ui/theme.dart';

class ScurrigoApp extends StatelessWidget {
  const ScurrigoApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'SCURRIGO',
      debugShowCheckedModeBanner: false,
      theme: buildScurrigoTheme(Brightness.light),
      darkTheme: buildScurrigoTheme(Brightness.dark),
      home: const OnboardingGate(),
    );
  }
}
