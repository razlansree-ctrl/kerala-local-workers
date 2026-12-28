import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app.dart';
import 'core/language.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp();
  final prefs = await SharedPreferences.getInstance();
  final savedLanguage = prefs.getString(languageStorageKey) ?? 'en';
  runApp(
    ProviderScope(
      overrides: [languageProvider.overrideWith((ref) => savedLanguage)],
      child: const KeralaLocalWorkersApp(),
    ),
  );
}
