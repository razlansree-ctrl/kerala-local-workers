import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'core/language.dart';
import 'core/theme.dart';
import 'screens/auth_gate.dart';

class KeralaLocalWorkersApp extends ConsumerWidget {
  const KeralaLocalWorkersApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final language = ref.watch(languageProvider);
    return MaterialApp(
      title: 'Kerala Local Workers',
      debugShowCheckedModeBanner: false,
      theme: buildKlwTheme(),
      home: AuthGate(languageCode: language),
    );
  }
}
