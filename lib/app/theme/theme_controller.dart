import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Read once before the first Flutter frame. No user or location data is saved.
final preferencesProvider = Provider<SharedPreferences?>((ref) => null);
final themeModeProvider = NotifierProvider<ThemeModeController, ThemeMode>(
  ThemeModeController.new,
);

class ThemeModeController extends Notifier<ThemeMode> {
  static const _key = 'lifelink.theme';
  @override
  ThemeMode build() {
    final saved = ref.watch(preferencesProvider)?.getString(_key);
    return switch (saved) {
      'light' => ThemeMode.light,
      'dark' => ThemeMode.dark,
      _ => ThemeMode.system,
    };
  }

  Future<bool> toggle(Brightness visible) async {
    final next = visible == Brightness.dark ? ThemeMode.light : ThemeMode.dark;
    state = next;
    final store = ref.read(preferencesProvider);
    if (store == null) return false;
    try {
      return await store.setString(_key, next.name);
    } catch (_) {
      return false;
    }
  }
}
