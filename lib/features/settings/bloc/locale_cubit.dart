import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// App language override. Device-local preference (same reasoning as
/// ThemeCubit — personal, not studio data). `null` means "follow the device
/// language" (the pre-existing behavior, kept as the default).
class LocaleCubit extends Cubit<Locale?> {
  static const _prefsKey = 'app_locale';

  LocaleCubit() : super(null) {
    _loadSaved();
  }

  Future<void> _loadSaved() async {
    final prefs = await SharedPreferences.getInstance();
    final saved = prefs.getString(_prefsKey);
    if (saved == 'tr' || saved == 'en') {
      emit(Locale(saved!));
    }
  }

  /// Pass null to return to "follow the device language".
  Future<void> setLocale(Locale? locale) async {
    emit(locale);
    final prefs = await SharedPreferences.getInstance();
    if (locale == null) {
      await prefs.remove(_prefsKey);
    } else {
      await prefs.setString(_prefsKey, locale.languageCode);
    }
  }
}
