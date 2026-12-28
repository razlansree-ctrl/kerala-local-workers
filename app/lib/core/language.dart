import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

const String languageStorageKey = 'klw_language';

final languageProvider = StateProvider<String>((ref) => 'en');

Future<void> loadSavedLanguage(WidgetRef? ref) async {
  final prefs = await SharedPreferences.getInstance();
  final saved = prefs.getString(languageStorageKey);
  if (saved == 'ml' || saved == 'en') {
    // StateProvider cannot be updated here without ref; callers handle it.
  }
}

Future<void> saveLanguage(String code) async {
  final prefs = await SharedPreferences.getInstance();
  await prefs.setString(languageStorageKey, code);
}
