import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Preferências do usuário. Cada valor é um notifier: quem depende dele
/// (tema, vídeo, lixeira…) escuta e reage; a gravação é automática.
class AppSettings {
  AppSettings._(SharedPreferences prefs)
    : _prefs = prefs,
      themeMode = ValueNotifier(_readTheme(prefs)),
      autoplayVideos = ValueNotifier(prefs.getBool(_autoplayKey) ?? false),
      showWhatsApp = ValueNotifier(prefs.getBool(_whatsAppKey) ?? false),
      moveToTrash = ValueNotifier(prefs.getBool(_trashKey) ?? true);

  static const _themeKey = 'settings_theme_mode';
  static const _autoplayKey = 'settings_autoplay_videos';
  static const _whatsAppKey = 'settings_show_whatsapp';
  static const _trashKey = 'settings_move_to_trash';

  final SharedPreferences _prefs;

  final ValueNotifier<ThemeMode> themeMode;
  final ValueNotifier<bool> autoplayVideos;
  final ValueNotifier<bool> showWhatsApp;
  final ValueNotifier<bool> moveToTrash;

  static Future<AppSettings> load() async =>
      AppSettings._(await SharedPreferences.getInstance());

  static ThemeMode _readTheme(SharedPreferences prefs) {
    final name = prefs.getString(_themeKey);
    return ThemeMode.values.firstWhere(
      (mode) => mode.name == name,
      orElse: () => ThemeMode.system,
    );
  }

  void setThemeMode(ThemeMode value) {
    themeMode.value = value;
    _prefs.setString(_themeKey, value.name);
  }

  void setAutoplayVideos(bool value) {
    autoplayVideos.value = value;
    _prefs.setBool(_autoplayKey, value);
  }

  void setShowWhatsApp(bool value) {
    showWhatsApp.value = value;
    _prefs.setBool(_whatsAppKey, value);
  }

  void setMoveToTrash(bool value) {
    moveToTrash.value = value;
    _prefs.setBool(_trashKey, value);
  }
}
